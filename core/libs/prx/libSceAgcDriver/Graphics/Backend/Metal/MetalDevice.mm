#include "prx/libSceAgcDriver/Graphics/Backend/Backend.hpp"
#include "prx/libSceAgcDriver/Execution/include/VulkanDevice.hpp"
#include "prx/libSceAgcDriver/Execution/include/DisplayFormat.hpp"
#include "prx/libSceAgcDriver/Execution/include/GuestMemory.hpp"
#include "prx/libSceAgcDriver/Execution/include/Pm4.hpp"
#include "prx/libSceAgcDriver/Graphics/Metal/Device.hpp"
#include "prx/libSceAgcDriver/Graphics/Metal/GuestRegistry.hpp"
#include "prx/libSceAgcDriver/Graphics/Metal/MetalCompiler.hpp"
#include "prx/libSceAgcDriver/Graphics/Metal/PipelineCache.hpp"
#include "prx/libSceAgcDriver/Graphics/Metal/Presenter.hpp"
#include "prx/libSceAgcDriver/Graphics/Metal/RenderStateTranslate.hpp"
#include "prx/libSceAgcDriver/Graphics/Metal/Sync.hpp"
#include "prx/libSceAgcDriver/Graphics/Metal/TextureJobs.hpp"
#include "prx/libSceAgcDriver/Graphics/Metal/Textures.hpp"
#include "prx/libSceAgcDriver/Graphics/include/DepthSurface.hpp"
#include "prx/libSceAgcDriver/Graphics/include/GuestSamplerResource.hpp"
#include "prx/libSceAgcDriver/Graphics/include/GuestTextureResource.hpp"
#include "prx/libSceAgcDriver/Graphics/include/TextureFormat.hpp"
#include "prx/libSceAgcDriver/Graphics/include/TextureTiling.hpp"
#include "prx/libSceAgcDriver/Graphics/include/VertexInput.hpp"
#include "BdaAbi.hpp"
#include "ImageTableAbi.hpp"
#include "MetalAbi.hpp"
#include "RuntimeAbi.hpp"
#include "MslBackend/MslEmitter.hpp"
#import <Foundation/Foundation.h>
#import <Metal/Metal.h>
#include <SDL_metal.h>
#include <dispatch/dispatch.h>
#include <mach/mach.h>
#include <mach/mach_vm.h>
#include <pthread.h>
#include <algorithm>
#include <array>
#include <atomic>
#include <bit>
#include <chrono>
#include <condition_variable>
#include <functional>
#include <memory>
#include <cstdio>
#include <cstdlib>
#include <cstring>
#include <map>
#include <mutex>
#include <thread>
#include <cmath>
#include <optional>
#include <set>
#include <span>
#include <stdexcept>
#include <string>
#include <unordered_map>
#include <vector>

extern "C" void Aps5RunOnMainThread_nid_no_patch(void (*function)(void*), void* context);

namespace AgcDriver {

namespace {

namespace Metal = Graphics::Metal;
using ShaderRecompiler::MetalAbi::BufferSlot;
using ShaderRecompiler::MetalAbi::SlotIndex;

constexpr std::uint64_t ChunkBytes = 1ull << 20u;
constexpr std::uint64_t UploadAlignment = 256;
constexpr std::uint32_t WaitTimeoutMs = 120000;
constexpr std::uint32_t PipelineTimeoutMs = 120000;
constexpr Metal::QueueKind Queue = Metal::QueueKind::Graphics;
constexpr std::uint32_t ArgumentSlots = static_cast<std::uint32_t>(BufferSlot::Count);
constexpr std::size_t PresentSlots = 3;
constexpr std::uint32_t RenderSlots = ShaderRecompiler::MetalAbi::MaxBufferSlots;
constexpr std::uint32_t FirstVertexBuffer = ShaderRecompiler::MetalAbi::FirstVertexBufferSlot;

constexpr const char* ScanoutSource = R"(#include <metal_stdlib>
using namespace metal;
struct ScanoutParams { uint width; uint height; uint pitch; uint blocksPerRow; uint tiled; uint redLow; uint tenBit; };
uint scanout_tile(uint x, uint y) {
    return ((y << 4u) & 0x0070u) ^ ((y << 5u) & 0x0f00u) ^ ((y << 9u) & 0x1000u) ^ ((y << 8u) & 0x4000u) ^ ((x << 2u) & 0x000cu) ^ ((x << 5u) & 0x0380u) ^ ((x << 4u) & 0x0400u) ^ ((x << 6u) & 0x0800u) ^ ((x << 9u) & 0xa000u);
}
kernel void aps5_scanout(device const uint* source [[buffer(0)]], constant ScanoutParams& p [[buffer(1)]], texture2d<float, access::write> target [[texture(0)]], uint2 gid [[thread_position_in_grid]]) {
    if (gid.x >= p.width || gid.y >= p.height) return;
    const uint offset = p.tiled != 0u ? ((gid.y / 128u) * p.blocksPerRow + gid.x / 128u) * 65536u + scanout_tile(gid.x, gid.y) : (gid.y * p.pitch + gid.x) * 4u;
    const uint word = source[offset / 4u];
    float4 color;
    if (p.tenBit != 0u) {
        const float low = float((word >> 2u) & 0xffu);
        const float high = float((word >> 22u) & 0xffu);
        color = float4(p.redLow != 0u ? low : high, float((word >> 12u) & 0xffu), p.redLow != 0u ? high : low, 255.0f);
    } else {
        const float byte0 = float(word & 0xffu);
        const float byte2 = float((word >> 16u) & 0xffu);
        color = float4(p.redLow != 0u ? byte0 : byte2, float((word >> 8u) & 0xffu), p.redLow != 0u ? byte2 : byte0, float(word >> 24u));
    }
    target.write(color / 255.0f, gid);
}
kernel void aps5_scanout_texture(constant uint& swapRedBlue [[buffer(0)]], texture2d<float, access::read> source [[texture(0)]], texture2d<float, access::write> target [[texture(1)]], uint2 gid [[thread_position_in_grid]]) {
    if (gid.x >= target.get_width() || gid.y >= target.get_height()) return;
    const float4 color = source.read(gid);
    target.write(float4(swapRedBlue != 0u ? color.bgr : color.rgb, 1.0f), gid);
}
)";

constexpr const char* IndirectSource = R"(#include <metal_stdlib>
using namespace metal;
struct IndirectRewrite {
    uint count;
    uint strideWords;
    uint recordWords;
    uint vertexWord;
    uint instanceWord;
    uint vertexValue;
    uint instanceValue;
    uint flags;
};
kernel void aps5_indirect_rewrite(device const uint* source [[buffer(0)]], device uint* target [[buffer(1)]], constant IndirectRewrite& p [[buffer(2)]], uint id [[thread_position_in_grid]]) {
    if (id >= p.count) return;
    device const uint* from = source + id * p.strideWords;
    device uint* to = target + id * p.recordWords;
    for (uint word = 0u; word < p.recordWords; ++word) to[word] = from[word];
    if ((p.flags & 1u) != 0u) to[p.vertexWord] = p.vertexValue;
    if ((p.flags & 2u) != 0u) to[p.instanceWord] = p.instanceValue;
}
struct MeshRules {
    uint indexCount;
    uint inputSize;
    uint step;
    uint primitivesPerGroup;
    uint maxGroups;
    uint maxInstances;
    uint maxTotal;
};
kernel void aps5_mesh_arguments(device const uint* record [[buffer(0)]], device uint* arguments [[buffer(1)]], constant MeshRules& r [[buffer(2)]], uint id [[thread_position_in_grid]]) {
    if (id != 0u) return;
    const uint count = record[0];
    const uint instances = record[1];
    const uint first = record[2];
    const uint effective = first < r.indexCount ? min(count, r.indexCount - first) : 0u;
    uint groups = 0u;
    if (effective >= r.inputSize && instances != 0u) {
        groups = (effective - r.inputSize) / r.step / r.primitivesPerGroup + 1u;
        if (groups > r.maxGroups || instances > r.maxInstances || groups > r.maxTotal / instances) groups = 0u;
    }
    arguments[0] = groups;
    arguments[1] = groups != 0u ? instances : 0u;
    arguments[2] = groups != 0u ? 1u : 0u;
    arguments[3] = effective;
    arguments[4] = first;
}
struct RectRules {
    uint count;
    uint strideWords;
    uint indexed;
    uint rectsPerGroup;
    uint indexCount;
    uint indexBytes;
    uint indicesLow;
    uint indicesHigh;
    uint maxGroups;
};
kernel void aps5_rect_arguments(device const uint* records [[buffer(0)]], device uint* arguments [[buffer(1)]], constant RectRules& r [[buffer(2)]], uint id [[thread_position_in_grid]]) {
    if (id >= r.count) return;
    device const uint* record = records + id * r.strideWords;
    device uint* to = arguments + id * 12u;
    const uint count = record[0];
    const uint instances = record[1];
    const uint first = record[2];
    const uint effective = r.indexed == 0u ? count : first < r.indexCount ? min(count, r.indexCount - first) : 0u;
    const uint rects = effective / 3u;
    uint groups = (rects + r.rectsPerGroup - 1u) / r.rectsPerGroup;
    if (instances == 0u || groups > r.maxGroups || instances > r.maxGroups || groups > r.maxGroups / max(instances, 1u)) groups = 0u;
    to[0] = groups;
    to[1] = groups != 0u ? instances : 0u;
    to[2] = groups != 0u ? 1u : 0u;
    to[3] = 0u;
    to[4] = r.indicesLow;
    to[5] = r.indicesHigh;
    to[6] = r.indexed != 0u ? r.indexBytes : 0u;
    to[7] = rects;
    to[8] = r.indexed != 0u ? first : 0u;
    to[9] = r.indexed != 0u ? record[3] : first;
    to[10] = r.indexed != 0u ? record[4] : record[3];
    to[11] = 0u;
}
)";

constexpr std::uint32_t MeshGroupLimit = (1u << 20u) - 1u;

struct ScanoutParams {
    std::uint32_t width;
    std::uint32_t height;
    std::uint32_t pitch;
    std::uint32_t blocksPerRow;
    std::uint32_t tiled;
    std::uint32_t redLow;
    std::uint32_t tenBit;
};

bool GpuScanout(const DisplayBuffer& buffer) {
    static const bool disabled = std::getenv("APS5_METAL_CPU_SCANOUT") != nullptr;
    return !disabled && buffer.dccAddress == 0 && !DisplayHalfFloat(buffer.pixelFormat) && !DisplayPq(buffer.pixelFormat) && DisplayTexelBytes(buffer.pixelFormat) == 4u && buffer.tilingMode <= 1u;
}

std::uint32_t OutputHeightLimit() {
    static const std::uint32_t limit = [] {
        const char* text = std::getenv("APS5_OUTPUT_HEIGHT");
        if (text == nullptr) return 0u;
        const auto value = std::strtoul(text, nullptr, 10);
        return value >= 144ul && value <= 16384ul ? static_cast<std::uint32_t>(value) : 0u;
    }();
    return limit;
}

bool cpuProfileEnabled() {
    static const bool enabled = std::getenv("APS5_METAL_CPU_PROFILE") != nullptr;
    return enabled;
}

bool gpuTimeEnabled() {
    static const bool enabled = std::getenv("APS5_METAL_GPU_TIME") != nullptr;
    return enabled;
}

thread_local bool encodingNow = false;

struct EncodingScope {
    bool previous = encodingNow;
    EncodingScope() { encodingNow = true; }
    ~EncodingScope() { encodingNow = previous; }
    EncodingScope(const EncodingScope&) = delete;
    EncodingScope& operator=(const EncodingScope&) = delete;
};

struct PendingWrite {
    std::uint64_t begin = 0;
    std::uint64_t end = 0;
    std::uint64_t serial = 0;
};

struct UploadChunk {
    Metal::NativeBuffer buffer;
    std::uint64_t used = 0;
    std::uint64_t serial = 0;
    bool inflight = false;
};

struct Upload {
    std::byte* data = nullptr;
    std::uint64_t gpuAddress = 0;
    void* buffer = nullptr;
    std::uint64_t offset = 0;
};

bool PagesAreDataMemory(std::uint64_t base, std::uint64_t bytes) {
    const std::uint64_t end = base + bytes;
    std::uint64_t cursor = base;
    while (cursor < end) {
        mach_vm_address_t region = cursor;
        mach_vm_size_t regionBytes = 0;
        vm_region_basic_info_data_64_t info{};
        mach_msg_type_number_t count = VM_REGION_BASIC_INFO_COUNT_64;
        mach_port_t object = MACH_PORT_NULL;
        if (mach_vm_region(mach_task_self(), &region, &regionBytes, VM_REGION_BASIC_INFO_64, reinterpret_cast<vm_region_info_t>(&info), &count, &object) != KERN_SUCCESS || region > cursor) return false;
        constexpr vm_prot_t Required = VM_PROT_READ | VM_PROT_WRITE;
        if ((info.protection & Required) != Required || (info.protection & VM_PROT_EXECUTE) != 0) return false;
        cursor = region + regionBytes;
    }
    return true;
}

constexpr std::uint32_t MaxTextureArrayLayers = 2048;

struct HostImport {
    Metal::HostSpan span;
    id<MTLBuffer> buffer = nil;
};

struct WriteBack {
    void* host = nullptr;
    const void* staged = nullptr;
    std::size_t bytes = 0;
};

struct LabelStore {
    std::uint64_t address = 0;
    std::vector<std::byte> bytes;
};

struct Completion {
    std::vector<WriteBack> writeBacks;
    std::vector<Metal::NativeBuffer> staged;
    std::vector<LabelStore> labels;
    std::vector<std::function<void()>> actions;
    bool waking = false;
    std::chrono::steady_clock::time_point submitted;
};

struct Waker {
    std::mutex mutex;
    std::condition_variable ready;
    bool pending = false;
    bool stop = false;

    void Notify() {
        {
            std::lock_guard lock(mutex);
            pending = true;
        }
        ready.notify_one();
    }
};

enum class Numeric : std::uint8_t { Float, Uint, Sint };

constexpr std::uint32_t RawPackedFormat = 20;
constexpr std::uint32_t ReleaseMemOpcode = 0x49;

struct ImageKind {
    Numeric numeric = Numeric::Float;
    bool storage = false;
};

using SurfaceKey = std::array<std::uint64_t, 5>;
using ViewKey = std::array<std::uint32_t, 7>;
using SamplerKey = std::array<std::uint32_t, 5>;

struct CachedSurface {
    Metal::TextureHandle texture;
    std::map<ViewKey, Metal::TextureHandle> views;
    Graphics::GuestTextureResource resource{};
    std::uint64_t address = 0;
    std::uint64_t guestAddress = 0;
    std::uint64_t guestBytes = 0;
    std::uint64_t validEpoch = 0;
    std::uint64_t uploadSeq = 0;
    std::uint64_t uploadStamp = 0;
    std::uint64_t uploadBase = 0;
    std::uint64_t uploadBytes = 0;
    bool dirty = false;
    std::uint64_t drawnFrame = 0;
    bool scanned = false;
    bool scaled = false;
    float scaleX = 1.0f;
    float scaleY = 1.0f;
};

struct SurfaceRef {
    CachedSurface* surface = nullptr;
    Metal::TextureCreateInfo info;
    std::uint32_t layers = 1;
};

struct StageSource {
    std::shared_ptr<const std::string> source;
    Metal::CompileKey key;
    std::vector<Metal::FunctionConstant> constants;
    std::optional<ShaderRecompiler::MslGeometryLayout> layout;
    std::uint32_t rects = 0;
    std::uint32_t meshThreads = 0;
    std::uint32_t payloadBytes = 0;
    std::uint32_t meshGroups = 0;
};

struct DepthSurface {
    id<MTLTexture> texture = nil;
    bool initialized = false;
    bool stencilInitialized = false;
    std::uint64_t seenFills = 0;
    std::optional<float> fillDepth;
    std::optional<std::uint8_t> fillStencil;
    std::optional<std::uint32_t> htilePattern;
    std::vector<std::uint32_t> htileWords;
    bool dirty = false;
    bool clearRequested = false;
    bool stencilClearRequested = false;
    bool freshStencil = false;
    bool coherent = false;
    std::uint64_t stamp = 0;
    Graphics::GuestTextureResource resource{};
    std::uint64_t address = 0;
    std::uint64_t guestAddress = 0;
    std::uint64_t guestBytes = 0;
    bool hasStencilPlane = false;
    Graphics::GuestTextureResource stencilResource{};
    std::uint64_t stencilAddress = 0;
    std::uint64_t stencilGuestAddress = 0;
    std::uint64_t stencilGuestBytes = 0;
};

std::atomic<std::uint64_t>& GlobalComputePipelinesCreated() {
    static std::atomic<std::uint64_t> created{0};
    return created;
}

bool DepthFillCovers(std::uint64_t base, std::uint64_t baseBytes, std::uint64_t address, std::size_t bytes) {
    return base != 0 && base >= address && base + baseBytes <= address + bytes;
}

std::uint32_t ExpandedHtileWord(std::uint32_t pattern, bool stencilInHtile) {
    const bool depthCleared = (pattern & 0xfu) == 0u;
    const bool stencilCleared = stencilInHtile && ((pattern >> 8u) & 0x3u) == 0u;
    if (!stencilInHtile) return depthCleared ? 0xfffc000fu : pattern;
    std::uint32_t word = pattern;
    if (depthCleared) word = (word & 0x3f0u) | 0xfffff00fu;
    if (stencilCleared) word |= 0x3f0u;
    return word;
}

std::uint64_t HtileBytes(VkExtent2D extent) {
    return static_cast<std::uint64_t>((extent.width + 1023u) / 1024u) * ((extent.height + 511u) / 512u) * 32768u;
}

void ScanHtile(DepthSurface& surface, const Graphics::DepthTarget& target) {
    if (target.samples != 1u || target.htileAddress == 0u) return;
    std::vector<std::uint32_t> words(HtileBytes(target.extent) / 4u);
    try {
        GuestMemory::Read(target.htileAddress, std::as_writable_bytes(std::span(words)), 4);
    } catch (const std::exception&) {
        return;
    }
    const bool depthCleared = std::all_of(words.begin(), words.end(), [](std::uint32_t word) { return (word & 0xfu) == 0u; });
    const bool stencilCleared = target.htileStencil && std::all_of(words.begin(), words.end(), [](std::uint32_t word) { return ((word >> 8u) & 0x3u) == 0u; });
    if (!depthCleared && !stencilCleared) return;
    surface.htilePattern.reset();
    surface.htileWords = std::move(words);
    if (depthCleared) {
        surface.initialized = false;
        surface.clearRequested = true;
        surface.fillDepth.reset();
    }
    if (stencilCleared) {
        surface.stencilInitialized = false;
        surface.stencilClearRequested = true;
        surface.fillStencil.reset();
    }
}

void ApplyDepthFills(DepthSurface& surface, const Graphics::DepthTarget& target) {
    const bool d16 = target.format == VK_FORMAT_D16_UNORM || target.format == VK_FORMAT_D16_UNORM_S8_UINT;
    for (const auto& fill : Graphics::DepthMetadataFillsSince(surface.seenFills)) {
        surface.seenFills = fill.generation;
        if (target.samples != 1u) continue;
        if (target.htileAddress != 0u && target.htileAddress >= fill.address && target.htileAddress < fill.address + fill.bytes && fill.address + fill.bytes - target.htileAddress >= HtileBytes(target.extent)) {
            const bool depthCleared = (fill.pattern & 0xfu) == 0u;
            const bool stencilCleared = target.htileStencil && ((fill.pattern >> 8u) & 0x3u) == 0u;
            surface.htileWords.clear();
            if (depthCleared || stencilCleared) surface.htilePattern = fill.pattern;
            else surface.htilePattern.reset();
            if (depthCleared) {
                surface.initialized = false;
                surface.clearRequested = true;
                surface.fillDepth.reset();
            }
            if (stencilCleared) {
                surface.stencilInitialized = false;
                surface.stencilClearRequested = true;
                surface.fillStencil.reset();
            }
            continue;
        }
        if (DepthFillCovers(target.address, Graphics::DepthSliceBytes(target.extent, d16 ? 2u : 4u), fill.address, fill.bytes)) {
            std::optional<float> value;
            if (d16) {
                if ((fill.pattern >> 16u) == (fill.pattern & 0xffffu)) value = static_cast<float>(fill.pattern & 0xffffu) / 65535.0f;
            } else if (const auto depth = std::bit_cast<float>(fill.pattern); depth >= 0.0f && depth <= 1.0f) {
                value = depth;
            }
            if (value) {
                surface.initialized = false;
                surface.clearRequested = true;
                surface.fillDepth = value;
            }
        }
        if (DepthFillCovers(target.stencilAddress, Graphics::DepthSliceBytes(target.extent, 1u), fill.address, fill.bytes)) {
            const auto byte = static_cast<std::uint8_t>(fill.pattern & 0xffu);
            if (fill.pattern == byte * 0x01010101u) {
                surface.stencilInitialized = false;
                surface.stencilClearRequested = true;
                surface.fillStencil = byte;
            }
        }
    }
}

using DepthKey = std::array<std::uint64_t, 3>;

struct ColorAttachment {
    id<MTLTexture> texture = nil;
    std::uint32_t level = 0;
    std::uint32_t depthPlane = 0;
};

struct ImageUse {
    CachedSurface* surface = nullptr;
    Graphics::GuestTextureResource resource{};
    std::uint64_t address = 0;
    bool written = false;
    std::uint64_t stamp = 0;
};

struct PipelineEntry {
    std::shared_ptr<const std::string> source;
    std::shared_ptr<Metal::CompileTicket> ticket;
};

struct IdentityHash {
    std::size_t operator()(const ShaderRecompiler::PipelineIdentity& identity) const {
        return static_cast<std::size_t>(identity.low ^ (identity.high * 0x9e3779b97f4a7c15ull));
    }
};

bool Verbose() {
    static const bool verbose = std::getenv("APS5_METAL_VERBOSE") != nullptr;
    return verbose;
}

bool Trace() {
    static const bool trace = std::getenv("APS5_METAL_TRACE") != nullptr;
    return trace;
}

std::set<std::uint32_t> DeclaredConstants(std::string_view source) {
    std::set<std::uint32_t> ids;
    constexpr std::string_view marker = "[[function_constant(";
    for (auto position = source.find(marker); position != std::string_view::npos; position = source.find(marker, position + marker.size())) {
        std::uint32_t value = 0;
        bool digits = false;
        for (auto index = position + marker.size(); index < source.size() && source[index] >= '0' && source[index] <= '9'; ++index) {
            value = value * 10u + static_cast<std::uint32_t>(source[index] - '0');
            digits = true;
        }
        if (digits) ids.insert(value);
    }
    return ids;
}

ImageKind ImageKindOf(std::uint32_t binding) {
    using namespace ShaderRecompiler::RuntimeAbi;
    const auto kind = binding % static_cast<std::uint32_t>(Binding::Count);
    if (kind < FirstImageBinding || kind >= static_cast<std::uint32_t>(Binding::Samplers)) throw std::runtime_error("AGC graphics: Metal image binding " + std::to_string(binding) + " is not an image binding");
    if (kind >= FirstStorageImageBinding) {
        const auto group = (kind - FirstStorageImageBinding) / 7u;
        return {group == 0u ? Numeric::Float : Numeric::Uint, true};
    }
    const auto group = (kind - FirstImageBinding) / 7u;
    return {group == 1u ? Numeric::Uint : group == 2u ? Numeric::Sint : Numeric::Float, false};
}

Metal::PixelFormat SrgbView(Metal::PixelFormat format) {
    using enum Metal::PixelFormat;
    switch (format) {
    case R8Unorm:
    case R8Snorm: return R8UnormSrgb;
    case RG8Unorm:
    case RG8Snorm: return RG8UnormSrgb;
    case RGBA8Unorm:
    case RGBA8Snorm: return RGBA8UnormSrgb;
    case BGRA8Unorm: return BGRA8UnormSrgb;
    case BC1RGBA: return BC1RGBASrgb;
    case BC2RGBA: return BC2RGBASrgb;
    case BC3RGBA: return BC3RGBASrgb;
    case BC7RGBAUnorm: return BC7RGBAUnormSrgb;
    default: return Invalid;
    }
}

Metal::PixelFormat NumericView(Metal::PixelFormat format, Numeric numeric) {
    using enum Metal::PixelFormat;
    static constexpr std::array<std::array<Metal::PixelFormat, 6>, 11> families{{
        {R8Unorm, R8UnormSrgb, R8Snorm, R8Uint, R8Sint, Invalid},
        {RG8Unorm, RG8UnormSrgb, RG8Snorm, RG8Uint, RG8Sint, Invalid},
        {RGBA8Unorm, RGBA8UnormSrgb, RGBA8Snorm, RGBA8Uint, RGBA8Sint, Invalid},
        {R16Unorm, Invalid, R16Snorm, R16Uint, R16Sint, R16Float},
        {RG16Unorm, Invalid, RG16Snorm, RG16Uint, RG16Sint, RG16Float},
        {RGBA16Unorm, Invalid, RGBA16Snorm, RGBA16Uint, RGBA16Sint, RGBA16Float},
        {Invalid, Invalid, Invalid, R32Uint, R32Sint, R32Float},
        {Invalid, Invalid, Invalid, RG32Uint, RG32Sint, RG32Float},
        {Invalid, Invalid, Invalid, RGBA32Uint, RGBA32Sint, RGBA32Float},
        {RGB10A2Unorm, Invalid, Invalid, RGB10A2Uint, Invalid, Invalid},
        {Invalid, Invalid, Invalid, Invalid, Invalid, Invalid},
    }};
    if ((format == RG11B10Float || format == RGB9E5Float) && numeric != Numeric::Float) return numeric == Numeric::Uint ? R32Uint : R32Sint;
    for (const auto& family : families) {
        const auto found = std::find(family.begin(), family.end(), format);
        if (found == family.end() || format == Invalid) continue;
        const auto column = static_cast<std::size_t>(found - family.begin());
        const bool integer = column == 3u || column == 4u;
        Metal::PixelFormat wanted = Invalid;
        if (numeric == Numeric::Uint) wanted = family[3];
        else if (numeric == Numeric::Sint) wanted = family[4];
        else if (integer) wanted = family[5] != Invalid ? family[5] : family[0];
        else return format;
        return wanted != Invalid ? wanted : format;
    }
    return format;
}

bool IntegerFormat(Metal::PixelFormat format) {
    using enum Metal::PixelFormat;
    switch (format) {
    case R8Uint: case R8Sint: case RG8Uint: case RG8Sint: case RGBA8Uint: case RGBA8Sint:
    case R16Uint: case R16Sint: case RG16Uint: case RG16Sint: case RGBA16Uint: case RGBA16Sint:
    case R32Uint: case R32Sint: case RG32Uint: case RG32Sint: case RGBA32Uint: case RGBA32Sint:
    case RGB10A2Uint: return true;
    default: return false;
    }
}

struct SamplerUse {
    std::uint32_t integer = 0;
    std::uint32_t other = 0;
    std::uint32_t singleLevel = 0;
    std::uint32_t mipmapped = 0;
};

SamplerUse SamplerUseOf(const ShaderRecompiler::DescriptorBinding& binding) {
    if (binding.role != ShaderRecompiler::DescriptorRole::GuestImages || binding.imageSamplers.size() < binding.count || ImageKindOf(binding.binding).storage) return {};
    const bool integerView = ImageKindOf(binding.binding).numeric != Numeric::Float;
    SamplerUse use;
    for (std::uint32_t element = 0; element < binding.count; ++element) {
        const std::span<const std::uint32_t> words(binding.guestDescriptor.data() + static_cast<std::size_t>(element) * 8u, 8u);
        bool integer = integerView;
        const bool empty = std::all_of(words.begin(), words.end(), [](std::uint32_t word) { return word == 0u; }) || Graphics::IsNullTextureResource(words);
        if (!integer && !empty) {
            const auto* format = Metal::FindFormat(Graphics::DecodeTextureResource(words).format);
            integer = format != nullptr && IntegerFormat(format->pixelFormat);
        }
        if (!integer && empty) continue;
        (integer ? use.integer : use.other) |= binding.imageSamplers[element];
        if (!empty) (Graphics::DescriptorSingleLevel(words) ? use.singleLevel : use.mipmapped) |= binding.imageSamplers[element];
    }
    return use;
}

Metal::TextureKind ViewKindOf(ShaderRecompiler::DescriptorImageShape shape) {
    switch (shape) {
    case ShaderRecompiler::DescriptorImageShape::Image1D:
    case ShaderRecompiler::DescriptorImageShape::Image2D: return Metal::TextureKind::Tex2D;
    case ShaderRecompiler::DescriptorImageShape::Image1DArray:
    case ShaderRecompiler::DescriptorImageShape::Image2DArray:
    case ShaderRecompiler::DescriptorImageShape::ImageCube: return Metal::TextureKind::Tex2DArray;
    case ShaderRecompiler::DescriptorImageShape::Image3D: return Metal::TextureKind::Tex3D;
    case ShaderRecompiler::DescriptorImageShape::Image2DMultisample: return Metal::TextureKind::Tex2DMsaa;
    }
    throw std::runtime_error("AGC graphics: unknown descriptor image shape");
}

MTLSamplerMinMagFilter NativeFilter(VkFilter filter) {
    return filter == VK_FILTER_LINEAR ? MTLSamplerMinMagFilterLinear : MTLSamplerMinMagFilterNearest;
}

MTLSamplerAddressMode NativeAddress(VkSamplerAddressMode mode, bool unnormalized) {
    if (unnormalized) return mode == VK_SAMPLER_ADDRESS_MODE_CLAMP_TO_BORDER ? MTLSamplerAddressModeClampToZero : MTLSamplerAddressModeClampToEdge;
    switch (mode) {
    case VK_SAMPLER_ADDRESS_MODE_REPEAT: return MTLSamplerAddressModeRepeat;
    case VK_SAMPLER_ADDRESS_MODE_MIRRORED_REPEAT: return MTLSamplerAddressModeMirrorRepeat;
    case VK_SAMPLER_ADDRESS_MODE_CLAMP_TO_BORDER: return MTLSamplerAddressModeClampToBorderColor;
    case VK_SAMPLER_ADDRESS_MODE_MIRROR_CLAMP_TO_EDGE: return MTLSamplerAddressModeMirrorClampToEdge;
    default: return MTLSamplerAddressModeClampToEdge;
    }
}

MTLSamplerBorderColor NativeBorder(VkBorderColor color) {
    switch (color) {
    case VK_BORDER_COLOR_FLOAT_OPAQUE_BLACK:
    case VK_BORDER_COLOR_INT_OPAQUE_BLACK: return MTLSamplerBorderColorOpaqueBlack;
    case VK_BORDER_COLOR_FLOAT_OPAQUE_WHITE:
    case VK_BORDER_COLOR_INT_OPAQUE_WHITE: return MTLSamplerBorderColorOpaqueWhite;
    default: return MTLSamplerBorderColorTransparentBlack;
    }
}

MTLVertexFormat NativeVertexFormat(VkFormat format) {
    switch (format) {
    case VK_FORMAT_R8_UNORM: return MTLVertexFormatUCharNormalized;
    case VK_FORMAT_R8G8_UNORM: return MTLVertexFormatUChar2Normalized;
    case VK_FORMAT_R8G8B8_UNORM: return MTLVertexFormatUChar3Normalized;
    case VK_FORMAT_R8G8B8A8_UNORM: return MTLVertexFormatUChar4Normalized;
    case VK_FORMAT_R8_SNORM: return MTLVertexFormatCharNormalized;
    case VK_FORMAT_R8G8_SNORM: return MTLVertexFormatChar2Normalized;
    case VK_FORMAT_R8G8B8_SNORM: return MTLVertexFormatChar3Normalized;
    case VK_FORMAT_R8G8B8A8_SNORM: return MTLVertexFormatChar4Normalized;
    case VK_FORMAT_R8_UINT: return MTLVertexFormatUChar;
    case VK_FORMAT_R8G8_UINT: return MTLVertexFormatUChar2;
    case VK_FORMAT_R8G8B8_UINT: return MTLVertexFormatUChar3;
    case VK_FORMAT_R8G8B8A8_UINT: return MTLVertexFormatUChar4;
    case VK_FORMAT_R8_SINT: return MTLVertexFormatChar;
    case VK_FORMAT_R8G8_SINT: return MTLVertexFormatChar2;
    case VK_FORMAT_R8G8B8_SINT: return MTLVertexFormatChar3;
    case VK_FORMAT_R8G8B8A8_SINT: return MTLVertexFormatChar4;
    case VK_FORMAT_R16_UNORM: return MTLVertexFormatUShortNormalized;
    case VK_FORMAT_R16G16_UNORM: return MTLVertexFormatUShort2Normalized;
    case VK_FORMAT_R16G16B16_UNORM: return MTLVertexFormatUShort3Normalized;
    case VK_FORMAT_R16G16B16A16_UNORM: return MTLVertexFormatUShort4Normalized;
    case VK_FORMAT_R16_SNORM: return MTLVertexFormatShortNormalized;
    case VK_FORMAT_R16G16_SNORM: return MTLVertexFormatShort2Normalized;
    case VK_FORMAT_R16G16B16_SNORM: return MTLVertexFormatShort3Normalized;
    case VK_FORMAT_R16G16B16A16_SNORM: return MTLVertexFormatShort4Normalized;
    case VK_FORMAT_R16_UINT: return MTLVertexFormatUShort;
    case VK_FORMAT_R16G16_UINT: return MTLVertexFormatUShort2;
    case VK_FORMAT_R16G16B16_UINT: return MTLVertexFormatUShort3;
    case VK_FORMAT_R16G16B16A16_UINT: return MTLVertexFormatUShort4;
    case VK_FORMAT_R16_SINT: return MTLVertexFormatShort;
    case VK_FORMAT_R16G16_SINT: return MTLVertexFormatShort2;
    case VK_FORMAT_R16G16B16_SINT: return MTLVertexFormatShort3;
    case VK_FORMAT_R16G16B16A16_SINT: return MTLVertexFormatShort4;
    case VK_FORMAT_R16_SFLOAT: return MTLVertexFormatHalf;
    case VK_FORMAT_R16G16_SFLOAT: return MTLVertexFormatHalf2;
    case VK_FORMAT_R16G16B16_SFLOAT: return MTLVertexFormatHalf3;
    case VK_FORMAT_R16G16B16A16_SFLOAT: return MTLVertexFormatHalf4;
    case VK_FORMAT_R32_UINT: return MTLVertexFormatUInt;
    case VK_FORMAT_R32G32_UINT: return MTLVertexFormatUInt2;
    case VK_FORMAT_R32G32B32_UINT: return MTLVertexFormatUInt3;
    case VK_FORMAT_R32G32B32A32_UINT: return MTLVertexFormatUInt4;
    case VK_FORMAT_R32_SINT: return MTLVertexFormatInt;
    case VK_FORMAT_R32G32_SINT: return MTLVertexFormatInt2;
    case VK_FORMAT_R32G32B32_SINT: return MTLVertexFormatInt3;
    case VK_FORMAT_R32G32B32A32_SINT: return MTLVertexFormatInt4;
    case VK_FORMAT_R32_SFLOAT: return MTLVertexFormatFloat;
    case VK_FORMAT_R32G32_SFLOAT: return MTLVertexFormatFloat2;
    case VK_FORMAT_R32G32B32_SFLOAT: return MTLVertexFormatFloat3;
    case VK_FORMAT_R32G32B32A32_SFLOAT: return MTLVertexFormatFloat4;
    case VK_FORMAT_B10G11R11_UFLOAT_PACK32: return MTLVertexFormatFloatRG11B10;
    case VK_FORMAT_A2B10G10R10_UNORM_PACK32: return MTLVertexFormatUInt1010102Normalized;
    case VK_FORMAT_A2B10G10R10_SNORM_PACK32: return MTLVertexFormatInt1010102Normalized;
    default: return MTLVertexFormatInvalid;
    }
}

bool HasFlatInputs(std::span<const Graphics::CompiledShader> shaders) {
    for (const auto& shader : shaders) {
        if (shader.stage != ShaderRecompiler::ShaderStage::Fragment) continue;
        for (const auto& parameter : shader.program->fragmentParameters) {
            if (parameter.flat || parameter.flatP10 || parameter.flatP20 || parameter.vertexOrder || parameter.perVertex) return true;
        }
    }
    return false;
}

bool RewritesLastProvokingVertex(const Graphics::State& graphics, std::span<const Graphics::CompiledShader> shaders) {
    if (graphics.provokingVertexMode != VK_PROVOKING_VERTEX_MODE_LAST_VERTEX_EXT || graphics.rectList || graphics.quadList || graphics.stages.path != Graphics::ShaderPath::Vertex || graphics.stages.mesh || graphics.stages.tessellation) return false;
    switch (graphics.topology) {
    case VK_PRIMITIVE_TOPOLOGY_LINE_LIST:
    case VK_PRIMITIVE_TOPOLOGY_LINE_STRIP:
    case VK_PRIMITIVE_TOPOLOGY_TRIANGLE_LIST:
    case VK_PRIMITIVE_TOPOLOGY_TRIANGLE_STRIP:
    case VK_PRIMITIVE_TOPOLOGY_TRIANGLE_FAN: break;
    default: return false;
    }
    return HasFlatInputs(shaders);
}

Graphics::State RectListDrawState(const Graphics::State& graphics) {
    auto adjusted = graphics;
    adjusted.rectList = false;
    adjusted.topology = VK_PRIMITIVE_TOPOLOGY_TRIANGLE_LIST;
    return adjusted;
}

Graphics::State TessellationDrawState(const Graphics::State& graphics) {
    auto adjusted = graphics;
    adjusted.stages.path = Graphics::ShaderPath::Vertex;
    adjusted.rectList = false;
    adjusted.primitiveRestart = false;
    adjusted.topology = VK_PRIMITIVE_TOPOLOGY_TRIANGLE_LIST;
    return adjusted;
}

Graphics::State MeshDrawState(const Graphics::State& graphics) {
    auto adjusted = graphics;
    adjusted.stages.path = Graphics::ShaderPath::Vertex;
    adjusted.rectList = false;
    const auto size = graphics.stages.mesh->outputPrimitiveSize;
    adjusted.topology = size == 1u ? VK_PRIMITIVE_TOPOLOGY_POINT_LIST : size == 2u ? VK_PRIMITIVE_TOPOLOGY_LINE_LIST : VK_PRIMITIVE_TOPOLOGY_TRIANGLE_LIST;
    return adjusted;
}

struct LastProvokingDraw {
    Graphics::State state;
    Pm4::DrawParameters draw;
    std::vector<std::uint32_t> list;
};

std::vector<std::uint32_t> SourceIndices(const Graphics::State& graphics, const Pm4::DrawParameters& draw, std::optional<std::uint32_t>& restart) {
    std::vector<std::uint32_t> source(draw.indexCount);
    if (draw.indexed) {
        const auto bytes = static_cast<std::size_t>(draw.indexCount) * draw.indexSize;
        GuestMemory::CheckRange(reinterpret_cast<const void*>(draw.indexAddress), bytes, draw.indexSize);
        GuestMemory::FlushGpuWrites(draw.indexAddress, bytes);
        std::vector<std::byte> raw(bytes);
        GuestMemory::Read(draw.indexAddress, raw, draw.indexSize);
        for (std::size_t i = 0; i < source.size(); ++i) {
            if (draw.indexSize == 2u) {
                std::uint16_t index = 0;
                std::memcpy(&index, raw.data() + i * 2u, 2u);
                source[i] = index;
            } else {
                std::memcpy(&source[i], raw.data() + i * 4u, 4u);
            }
        }
        if (graphics.primitiveRestart) restart = draw.indexSize == 2u ? 0xffffu : 0xffffffffu;
    } else {
        for (std::uint32_t i = 0; i < draw.indexCount; ++i) source[i] = i;
    }
    return source;
}

LastProvokingDraw ListDraw(const Graphics::State& graphics, const Pm4::DrawParameters& draw, std::vector<std::uint32_t> list, VkPrimitiveTopology topology) {
    LastProvokingDraw result{graphics, draw, std::move(list)};
    result.state.provokingVertexMode = VK_PROVOKING_VERTEX_MODE_FIRST_VERTEX_EXT;
    result.state.topology = topology;
    result.state.primitiveRestart = false;
    result.draw.indexed = true;
    result.draw.indexAddress = 0;
    result.draw.indexSize = 4;
    result.draw.indexCount = static_cast<std::uint32_t>(result.list.size());
    result.draw.flags = 0;
    return result;
}

LastProvokingDraw RewriteLastProvokingVertex(const Graphics::State& graphics, const Pm4::DrawParameters& draw) {
    std::optional<std::uint32_t> restart;
    const auto source = SourceIndices(graphics, draw, restart);
    const bool line = graphics.topology == VK_PRIMITIVE_TOPOLOGY_LINE_LIST || graphics.topology == VK_PRIMITIVE_TOPOLOGY_LINE_STRIP;
    return ListDraw(graphics, draw, Graphics::LastVertexFirstList(graphics.topology, source, restart), line ? VK_PRIMITIVE_TOPOLOGY_LINE_LIST : VK_PRIMITIVE_TOPOLOGY_TRIANGLE_LIST);
}

bool NeedsFanList(const Graphics::State& graphics) {
    return graphics.topology == VK_PRIMITIVE_TOPOLOGY_TRIANGLE_FAN && !graphics.rectList && !graphics.quadList && graphics.stages.path == Graphics::ShaderPath::Vertex && !graphics.stages.mesh && !graphics.stages.tessellation;
}

LastProvokingDraw RewriteFan(const Graphics::State& graphics, const Pm4::DrawParameters& draw) {
    std::optional<std::uint32_t> restart;
    const auto source = SourceIndices(graphics, draw, restart);
    std::vector<std::uint32_t> list;
    std::size_t begin = 0;
    const auto emit = [&](std::size_t first, std::size_t last) {
        for (std::size_t i = first + 1; i + 1 < last; ++i) list.insert(list.end(), {source[i], source[i + 1], source[first]});
    };
    for (std::size_t i = 0; i < source.size(); ++i) {
        if (!restart || source[i] != *restart) continue;
        emit(begin, i);
        begin = i + 1;
    }
    emit(begin, source.size());
    return ListDraw(graphics, draw, std::move(list), VK_PRIMITIVE_TOPOLOGY_TRIANGLE_LIST);
}

std::optional<std::string> MultisampleRejection(const Graphics::State& graphics) {
    const std::uint32_t samples = std::max(graphics.samples, 1u);
    bool multisampled = samples > 1u;
    for (const auto& color : graphics.colors) {
        if (color.samples != samples) return std::string("a color target's sample count differs from the draw's on Metal");
        multisampled = multisampled || color.samples > 1u;
    }
    if (graphics.depth && graphics.depth->samples != samples) return std::string("the depth target's sample count differs from the draw's on Metal");
    if (!multisampled) return std::nullopt;
    if (samples != 2u && samples != 4u && samples != 8u) return std::string("the draw's sample count is not 2, 4 or 8");
    if (graphics.sampleLocationGrid) return std::string("per-pixel sample location grids are not wired on Metal (render passes take one position set)");
    return std::nullopt;
}

// Guest custom sample positions (low nibble signed x, high nibble signed y, 1/16 pixel), one set for the whole pass.
std::vector<MTLSamplePosition> GuestSamplePositions(const Graphics::State& graphics) {
    std::vector<MTLSamplePosition> positions;
    if (!graphics.customSampleLocations || graphics.sampleLocationGrid || graphics.samples < 2u) return positions;
    for (std::uint32_t sample = 0; sample < graphics.samples; ++sample) {
        const auto bits = graphics.sampleLocations[sample];
        const int x = static_cast<int>(bits & 7u) - static_cast<int>(bits & 8u);
        const int y = static_cast<int>((bits >> 4u) & 7u) - static_cast<int>((bits >> 4u) & 8u);
        positions.push_back(MTLSamplePositionMake(0.5f + static_cast<float>(x) / 16.0f, 0.5f + static_cast<float>(y) / 16.0f));
    }
    return positions;
}

std::optional<std::string> DrawRejection(const Graphics::State& graphics, std::span<const Graphics::CompiledShader> shaders) {
    const bool meshPath = graphics.stages.mesh.has_value() && !graphics.stages.tessellation;
    const bool tessellationPath = graphics.stages.tessellation.has_value();
    for (const auto& shader : shaders) {
        if (shader.stage == ShaderRecompiler::ShaderStage::Mesh && meshPath) continue;
        if (tessellationPath && (shader.stage == ShaderRecompiler::ShaderStage::TessellationControl || shader.stage == ShaderRecompiler::ShaderStage::TessellationEvaluation)) continue;
        const bool fetches = shader.stage == ShaderRecompiler::ShaderStage::Vertex || (tessellationPath && shader.stage == ShaderRecompiler::ShaderStage::Local);
        if (!fetches && shader.stage != ShaderRecompiler::ShaderStage::Fragment) return std::string("Metal draws support only vertex, mesh, tessellation and pixel stages");
        if (!fetches) continue;
        for (const auto& attribute : shader.program->vertexAttributes) {
            const auto format = Graphics::DecodeVertexFormat(attribute).format;
            if (NativeVertexFormat(format) == MTLVertexFormatInvalid) return "vertex format " + std::to_string(static_cast<int>(format)) + " has no Metal vertex format";
        }
    }
    std::optional<Graphics::State> adjusted;
    if (meshPath) {
        adjusted = MeshDrawState(graphics);
    } else if (tessellationPath) {
        adjusted = TessellationDrawState(graphics);
    } else if (graphics.rectList) {
        adjusted = RectListDrawState(graphics);
    } else if (RewritesLastProvokingVertex(graphics, shaders)) {
        adjusted = graphics;
        adjusted->provokingVertexMode = VK_PROVOKING_VERTEX_MODE_FIRST_VERTEX_EXT;
    } else if (NeedsFanList(graphics)) {
        adjusted = graphics;
        adjusted->topology = VK_PRIMITIVE_TOPOLOGY_TRIANGLE_LIST;
    }
    const auto translated = Metal::TranslateState(adjusted ? *adjusted : graphics, HasFlatInputs(shaders));
    if (translated.rejection != nullptr) return std::string(translated.rejection) + " (topology " + std::to_string(static_cast<int>(graphics.topology)) + ")";
    return MultisampleRejection(graphics);
}

std::uint32_t MslExperiment() {
    static const std::uint32_t mask = [] {
        const char* text = std::getenv("APS5_MSL_EXPERIMENT");
        if (text == nullptr) return 0u;
        const std::string list = text;
        std::uint32_t result = 0;
        if (list.find("nodiscard") != std::string::npos) result |= ShaderRecompiler::MslExperimentNoDiscard;
        if (list.find("nopow") != std::string::npos) result |= ShaderRecompiler::MslExperimentNoPow;
        if (list.find("nouniform") != std::string::npos) result |= ShaderRecompiler::MslExperimentNoUniformLoad;
        if (list.find("constout") != std::string::npos) result |= ShaderRecompiler::MslExperimentConstantOutput;
        if (list.find("nosample") != std::string::npos) result |= ShaderRecompiler::MslExperimentNoSample;
        if (list.find("nopack") != std::string::npos) result |= ShaderRecompiler::MslExperimentNoPack;
        std::fprintf(stderr, "[metal] msl experiment %s (mask %u): shader output is wrong on purpose\n", text, result);
        return result;
    }();
    return mask;
}

ShaderRecompiler::MslTarget BuildMslTarget(id<MTLDevice> device, bool presenting) {
    ShaderRecompiler::MslTarget target;
    target.metalVersion = 320;
    target.simdgroupSize = 32;
    target.bdaAbiVersion = ShaderRecompiler::BdaAbi::Version;
    const MTLSize threads = device.maxThreadsPerThreadgroup;
    target.maxThreadgroupSize = {static_cast<std::uint32_t>(threads.width), static_cast<std::uint32_t>(threads.height), static_cast<std::uint32_t>(threads.depth)};
    target.maxThreadsPerThreadgroup = static_cast<std::uint32_t>(std::max({threads.width, threads.height, threads.depth}));
    target.maxThreadgroupMemoryBytes = static_cast<std::uint32_t>(device.maxThreadgroupMemoryLength);
    static const bool noMesh = std::getenv("APS5_METAL_NO_MESH") != nullptr;
    if (!noMesh && [device supportsFamily:MTLGPUFamilyApple7]) {
        target.mesh = ShaderRecompiler::MeshTargetLimits{{1024u, 1u, 1u}, 1024u, std::min<std::uint32_t>(target.maxThreadgroupMemoryBytes, 32768u), 256u, 512u, 128u, 32768u, 32u, 32u};
        target.tessellation = ShaderRecompiler::TessellationTargetLimits{32u, 128u, 128u, 120u, 4096u, 128u, 128u};
    }
    static const bool exactFloat = std::getenv("APS5_EXACT_FLOAT") != nullptr;
    static const bool relaxedFloat = std::getenv("APS5_RELAXED_FLOAT") != nullptr;
    target.relaxedFloat = !exactFloat && (relaxedFloat || presenting);
    target.experiment = MslExperiment();
    return target;
}

}

struct VulkanDevice::State {
    std::unique_ptr<Metal::Device> device;
    std::unique_ptr<Metal::Sync> sync;
    std::unique_ptr<Metal::MetalCompiler> compiler;
    std::unique_ptr<Metal::GuestRegistrySync> registry;
    id<MTLDevice> native = nil;
    id<MTL4ArgumentTable> table = nil;
    id<MTL4ArgumentTable> vertexTable = nil;
    id<MTL4ArgumentTable> fragmentTable = nil;
    ShaderRecompiler::MslTarget msl;
    ShaderRecompiler::SpirvTarget target{};
    std::array<std::uint32_t, 3> groupLimit{};
    bool compileOnly = false;

    std::recursive_mutex mutex;
    Metal::Recording open;
    id<MTL4ComputeCommandEncoder> encoder = nil;
    id<MTL4RenderCommandEncoder> render = nil;
    std::vector<std::uint64_t> passKey;
    std::uint32_t passWidth = 0;
    std::uint32_t passHeight = 0;
    void* boundPipeline = nullptr;
    void* boundDepthStencil = nullptr;
    Metal::DynamicState boundDynamic;
    bool dynamicValid = false;
    std::uint64_t epoch = 1;
    struct GpuWrite {
        std::uint64_t begin;
        std::uint64_t end;
        std::uint64_t seq;
    };
    static constexpr std::size_t GpuWriteLimit = 1u << 14u;
    std::vector<GpuWrite> gpuWrites;
    std::uint64_t gpuWriteSeq = 0;
    std::uint64_t gpuWriteFloor = 0;

    void recordGpuWrite(std::uint64_t address, std::uint64_t bytes) {
        const auto end = address + bytes;
        ++gpuWriteSeq;
        if (!gpuWrites.empty() && gpuWrites.back().begin == address && gpuWrites.back().end == end) {
            gpuWrites.back().seq = gpuWriteSeq;
            return;
        }
        if (gpuWrites.size() >= GpuWriteLimit) {
            const auto drop = gpuWrites.size() / 2u;
            gpuWriteFloor = gpuWrites[drop - 1u].seq;
            gpuWrites.erase(gpuWrites.begin(), gpuWrites.begin() + static_cast<std::ptrdiff_t>(drop));
        }
        gpuWrites.push_back({address, end, gpuWriteSeq});
    }

    bool gpuWrittenSince(std::uint64_t address, std::uint64_t bytes, std::uint64_t seq) const {
        if (seq < gpuWriteFloor) return true;
        const auto end = address + bytes;
        return std::any_of(gpuWrites.rbegin(), gpuWrites.rend(), [&](const GpuWrite& write) { return write.seq > seq && write.begin < end && address < write.end; });
    }
    std::uint32_t encodedDispatches = 0;
    std::uint64_t recordedSinceSubmit = 0;
    std::uint32_t cbDraws = 0;
    static std::chrono::microseconds openLabelDeadline() {
        static const std::chrono::microseconds value = [] {
            const char* text = std::getenv("APS5_METAL_LABEL_MAX_US");
            return std::chrono::microseconds(text != nullptr ? std::strtol(text, nullptr, 10) : 1000);
        }();
        return value;
    }
    static std::chrono::microseconds openLabelQuiet() {
        static const std::chrono::microseconds value = [] {
            const char* text = std::getenv("APS5_METAL_LABEL_QUIET_US");
            return std::chrono::microseconds(text != nullptr ? std::strtol(text, nullptr, 10) : 150);
        }();
        return value;
    }
    std::chrono::steady_clock::time_point openLabelsActive;
    std::vector<LabelStore> openLabels;
    std::chrono::steady_clock::time_point openLabelsSince;
    std::condition_variable_any labelTimerWake;
    std::thread labelTimer;
    bool labelTimerStop = false;

    void runLabelTimer() {
        std::unique_lock lock(mutex);
        while (!labelTimerStop) {
            if (openLabels.empty() || !open) {
                labelTimerWake.wait(lock);
                continue;
            }
            const auto due = std::min(openLabelsSince + openLabelDeadline(), openLabelsActive + openLabelQuiet());
            if (std::chrono::steady_clock::now() < due) {
                labelTimerWake.wait_until(lock, due);
                continue;
            }
            try {
                flush(false);
            } catch (const std::exception& error) {
                std::fprintf(stderr, "[gpu] label timer flush failed: %s\n", error.what());
                openLabelsSince = std::chrono::steady_clock::now();
            }
        }
    }

    void armLabelTimer() {
        if (!labelTimer.joinable()) labelTimer = std::thread([this] { runLabelTimer(); });
        labelTimerWake.notify_one();
    }
    std::uint32_t cbPasses = 0;
    std::uint32_t cbDispatches = 0;
    std::uint32_t cbWritebacks = 0;
    std::uint32_t cbScanouts = 0;
    std::uint32_t cbUploads = 0;
    std::uint64_t cbMovedBytes = 0;
    std::string cbLastDraw;
    // Driver-thread time per draw phase (APS5_METAL_CPU_PROFILE): lock wait, pipeline lookup, stage binding, surface lookup, uploads and pass open, encoding, bookkeeping.
    static constexpr std::size_t DrawPhases = 7;
    std::array<std::uint64_t, DrawPhases> drawPhaseNs{};
    std::uint64_t drawPhaseDraws = 0;
    // Inside bindStage (same switch): prelude, buffers, images, samplers, tables, epilogue, then surfaceFor, resolve and viewOf inside imageView.
    static constexpr std::size_t BindPhases = 10;
    std::array<std::uint64_t, BindPhases> bindPhaseNs{};
    std::chrono::steady_clock::time_point bindPhaseAt;
    void bindLap(std::size_t phase) {
        if (!cpuProfileEnabled()) return;
        const auto now = std::chrono::steady_clock::now();
        bindPhaseNs[phase] += static_cast<std::uint64_t>(std::chrono::duration_cast<std::chrono::nanoseconds>(now - bindPhaseAt).count());
        bindPhaseAt = now;
    }
    std::uint64_t lastSerial = 0;
    const char* resolvedBy = "";
    std::vector<PendingWrite> pendingWrites;
    std::atomic<std::size_t> pendingCount{0};
    std::atomic<std::uint32_t> hookUsers{0};
    std::atomic<std::uint64_t> hookSubmits{0};
    std::atomic<std::uint64_t> hookWaits{0};
    std::uint64_t reportSubmits = 0;
    std::uint64_t reportWaits = 0;
    std::array<std::uint64_t, 3> reportLabels{};
    std::uint64_t snapshotBytes = 0;
    std::uint64_t reportSnapshotBytes = 0;

    std::vector<std::unique_ptr<UploadChunk>> chunks;
    UploadChunk* chunk = nullptr;
    std::vector<UploadChunk*> sealing;

    std::vector<HostImport> imports;
    std::vector<Metal::NativeBuffer> staged;
    std::vector<WriteBack> writeBacks;
    bool gdsStageOpen = false;
    bool gdsInFlight = false;
    Metal::NativeBuffer gdsStage;
    bool ldsStageOpen = false;
    Metal::NativeBuffer ldsStage;
    std::map<std::uint64_t, Completion> completions;
    std::shared_ptr<Waker> waker;
    std::thread completer;
    std::atomic<std::uint64_t> labelsOnCompletion{0};
    std::atomic<std::uint64_t> labelsOnCpu{0};
    std::atomic<std::uint64_t> actionsOnCompletion{0};

    Metal::NativeBuffer fault;

    std::unique_ptr<Metal::TextureManager> textures;
    std::map<SurfaceKey, CachedSurface> surfaces;
    std::uint32_t forcingSamplers = 0;
    std::map<SamplerKey, id<MTLSamplerState>> samplers;
    std::array<id<MTLTexture>, 4> nullTextures{};
    std::vector<CachedSurface*> dirtySurfaces;
    std::map<std::uint64_t, std::array<std::uint32_t, 2>> scanoutSizes;
    std::map<std::uint64_t, bool> scaleRefused;
    std::vector<DepthSurface*> dirtyDepths;
    std::vector<std::pair<const float*, std::size_t>> depthProbes;
    std::map<DepthKey, DepthSurface> depthSurfaces;
    std::set<std::uint64_t> stencilPlanes;
    std::unique_ptr<Metal::PipelineCache> renderPipelines;
    std::unordered_map<ShaderRecompiler::PipelineIdentity, StageSource, IdentityHash> stageSources;
    std::unordered_map<ShaderRecompiler::PipelineIdentity, StageSource, IdentityHash> wrappedSources;
    std::unordered_map<ShaderRecompiler::PipelineIdentity, std::string, IdentityHash> wrappedFailures;
    std::unordered_map<Metal::CompileKey, std::shared_ptr<Metal::RenderPipeline>, Metal::CompileKeyHash> drawPipelines;

    void* window = nullptr;
    std::unique_ptr<Metal::Presenter> presenter;
    std::array<id<MTLTexture>, PresentSlots> presentTextures{};
    std::array<std::uint64_t, PresentSlots> presentSerials{};
    std::size_t presentSlot = 0;
    std::optional<std::size_t> pendingPresent;
    std::uint32_t presentWidth = 0;
    std::uint32_t presentHeight = 0;
    std::uint64_t presentAfter = 0;
    id<MTLComputePipelineState> scanoutPipeline = nil;
    id<MTLComputePipelineState> scanoutTexturePipeline = nil;
    id<MTL4ArgumentTable> scanoutTable = nil;
    id<MTLComputePipelineState> indirectRewritePipeline = nil;
    id<MTLComputePipelineState> meshArgumentsPipeline = nil;
    id<MTLComputePipelineState> rectArgumentsPipeline = nil;
    id<MTL4ArgumentTable> indirectTable = nil;
    std::chrono::steady_clock::time_point reportAt{};
    std::uint64_t reportFrames = 0;
    std::uint64_t scanoutFrames = 1;
    std::uint64_t directDeclined = 0;
    std::array<double, 5> presentMs{};
    std::uint64_t writebackSurfaces = 0;
    std::uint64_t flushes = 0;
    std::uint64_t completedFlushes = 0;
    double completionMsTotal = 0.0;
    double completionMsMax = 0.0;
    std::uint64_t reportDraws = 0;
    std::uint64_t reportDispatches = 0;
    Metal::PresenterStats reportStats{};

    std::mutex pipelineMutex;
    std::unordered_map<ShaderRecompiler::PipelineIdentity, PipelineEntry, IdentityHash> pipelines;
    std::atomic<std::uint64_t> pipelinesCreated{0};
    std::atomic<std::uint64_t> dispatches{0};
    std::atomic<std::uint64_t> draws{0};

    ~State() {
        if (labelTimer.joinable()) {
            {
                std::lock_guard lock(mutex);
                labelTimerStop = true;
            }
            labelTimerWake.notify_one();
            labelTimer.join();
        }
        if (waker != nullptr) {
            {
                std::lock_guard lock(waker->mutex);
                waker->stop = true;
            }
            waker->ready.notify_one();
            if (completer.joinable()) completer.join();
        }
        if (device == nullptr) return;
        {
            std::lock_guard lock(targetsMutex());
            std::erase(targets(), this);
        }
        while (hookUsers.load(std::memory_order_acquire) != 0) std::this_thread::yield();
        try {
            flush();
            drain(lastSerial);
        } catch (...) {
        }
        pendingTotal().fetch_sub(pendingWrites.size(), std::memory_order_acq_rel);
        pendingWrites.clear();
        drawPipelines.clear();
        renderPipelines.reset();
        for (auto& [key, depth] : depthSurfaces) {
            id<MTLTexture> retired = depth.texture;
            depth.texture = nil;
            device->RetireAllocation((__bridge void*)retired, {});
        }
        depthSurfaces.clear();
        stencilPlanes.clear();
        for (auto& [key, surface] : surfaces) {
            for (auto& [view, handle] : surface.views) textures->Release(handle);
            textures->Release(surface.texture);
        }
        surfaces.clear();
        textures.reset();
        presenter.reset();
        for (auto& texture : presentTextures) {
            if (texture == nil) continue;
            id<MTLTexture> retired = texture;
            texture = nil;
            device->RetireAllocation((__bridge void*)retired, {});
        }
        for (auto& texture : nullTextures) {
            if (texture == nil) continue;
            id<MTLTexture> retired = texture;
            texture = nil;
            device->RetireAllocation((__bridge void*)retired, {});
        }
        for (auto& item : chunks) device->ReleaseBuffer(item->buffer);
        if (fault) device->ReleaseBuffer(fault);
        for (auto& import : imports) {
            id<MTLBuffer> buffer = import.buffer;
            import.buffer = nil;
            device->RetireAllocation((__bridge void*)buffer, {});
        }
        device->Collect();
    }

    UploadChunk* acquireChunk() {
        const auto completed = device->CompletedSerial(Queue);
        for (auto& item : chunks) {
            if (!item->inflight || item->serial > completed) continue;
            item->inflight = false;
            item->used = 0;
            return item.get();
        }
        auto created = std::make_unique<UploadChunk>();
        created->buffer = device->NewSharedBuffer(ChunkBytes, "AnyPS5 dispatch uploads");
        if (!created->buffer) throw std::runtime_error("AGC graphics: Metal upload chunk could not be allocated");
        chunks.push_back(std::move(created));
        return chunks.back().get();
    }

    Upload upload(std::uint64_t bytes) {
        const auto size = std::max<std::uint64_t>((bytes + UploadAlignment - 1) & ~(UploadAlignment - 1), UploadAlignment);
        if (size > ChunkBytes) {
            auto buffer = device->NewSharedBuffer(size, "AnyPS5 dispatch upload");
            if (!buffer) throw std::runtime_error("AGC graphics: Metal upload could not be allocated");
            staged.push_back(buffer);
            return {static_cast<std::byte*>(buffer.contents), buffer.gpuAddress, buffer.handle, 0};
        }
        if (chunk == nullptr || chunk->used + size > ChunkBytes) {
            if (chunk != nullptr) sealing.push_back(chunk);
            chunk = acquireChunk();
        }
        const auto offset = chunk->used;
        chunk->used += size;
        return {static_cast<std::byte*>(chunk->buffer.contents) + offset, chunk->buffer.gpuAddress + offset, chunk->buffer.handle, offset};
    }

    std::uint64_t uploadBytes(const void* data, std::size_t bytes, std::size_t minimum = 16) {
        const auto allocation = upload(std::max(bytes, minimum));
        if (bytes != 0) std::memcpy(allocation.data, data, bytes);
        if (bytes < minimum) std::memset(allocation.data + bytes, 0, minimum - bytes);
        return allocation.gpuAddress;
    }

    const HostImport* findImport(std::uint64_t address, std::uint64_t bytes) const {
        for (const auto& import : imports) {
            if (import.span.Contains(address, bytes)) return &import;
        }
        return nullptr;
    }

    void importOverlapping(const std::pair<std::uint64_t, std::uint64_t>* ranges, std::size_t count) {
        constexpr std::size_t Limit = 16;
        if (count < 2u || count > Limit) return;
        std::array<Metal::HostSpan, Limit> spans;
        for (std::size_t index = 0; index < count; ++index) spans[index] = Metal::HostPagesCovering(ranges[index].first, ranges[index].second, device->Limits().hostPageBytes);
        bool overlap = false;
        for (std::size_t left = 0; left < count && !overlap; ++left) {
            for (std::size_t right = left + 1u; right < count; ++right) {
                if (spans[left].bytes != 0 && spans[right].bytes != 0 && spans[left].base < spans[right].End() && spans[right].base < spans[left].End()) {
                    overlap = true;
                    break;
                }
            }
        }
        if (!overlap) return;
        std::sort(spans.begin(), spans.begin() + count, [](const auto& left, const auto& right) { return left.base < right.base; });
        for (std::size_t first = 0; first < count;) {
            if (spans[first].bytes == 0) {
                ++first;
                continue;
            }
            auto end = spans[first].End();
            std::size_t next = first + 1u;
            for (; next < count && spans[next].base < end; ++next) end = std::max<std::uint64_t>(end, spans[next].End());
            if (next - first > 1u) {
                if (const auto* found = importHost(spans[first].base, end - spans[first].base); found != nullptr && found != imports.data()) {
                    const auto position = static_cast<std::ptrdiff_t>(found - imports.data());
                    std::rotate(imports.begin(), imports.begin() + position, imports.begin() + position + 1);
                }
            }
            first = next;
        }
    }

    const HostImport* importHost(std::uint64_t address, std::uint64_t bytes) {
        if (const auto* found = findImport(address, bytes)) return found;
        const auto span = Metal::HostPagesCovering(address, bytes, device->Limits().hostPageBytes);
        if (span.bytes == 0 || span.bytes > device->Limits().maxBufferBytes || !PagesAreDataMemory(span.base, span.bytes)) return nullptr;
        id<MTLBuffer> buffer = [native newBufferWithBytesNoCopy:reinterpret_cast<void*>(span.base) length:span.bytes options:MTLResourceStorageModeShared | MTLResourceHazardTrackingModeUntracked deallocator:nil];
        if (buffer == nil) return nullptr;
        buffer.label = @"AnyPS5 host import";
        device->AddResidentAllocation((__bridge void*)buffer);
        imports.push_back({span, buffer});
        return &imports.back();
    }

    // Per path (snapshot, window, import, staged) call count and time, for APS5_METAL_CPU_PROFILE; the settle step is counted separately.
    std::array<std::uint64_t, 4> resolveNs{};
    std::array<std::uint64_t, 4> resolveCalls{};
    std::uint64_t settleNs = 0;

    std::uint64_t resolve(std::uint64_t address, std::uint64_t bytes, bool writable, std::span<const Graphics::GuestMemorySnapshot> snapshots, const CachedSurface* self = nullptr, bool settle = true) {
        if (!cpuProfileEnabled()) return resolveRange(address, bytes, writable, snapshots, self, settle);
        const auto begin = std::chrono::steady_clock::now();
        resolvedBy = "";
        const auto result = resolveRange(address, bytes, writable, snapshots, self, settle);
        const auto ns = static_cast<std::uint64_t>(std::chrono::duration_cast<std::chrono::nanoseconds>(std::chrono::steady_clock::now() - begin).count());
        const std::string_view path = resolvedBy;
        const std::size_t index = path == "snapshot" ? 0u : path == "window" ? 1u : path == "import" ? 2u : 3u;
        if (!path.empty()) {
            resolveNs[index] += ns;
            ++resolveCalls[index];
        }
        return result;
    }

    std::uint64_t resolveRange(std::uint64_t address, std::uint64_t bytes, bool writable, std::span<const Graphics::GuestMemorySnapshot> snapshots, const CachedSurface* self, bool settle) {
        if (address == 0 || bytes == 0) return 0;
        if (settle) {
            const auto settleAt = cpuProfileEnabled() ? std::chrono::steady_clock::now() : std::chrono::steady_clock::time_point{};
            writebackOverlapping(address, bytes, self);
            if (cpuProfileEnabled()) settleNs += static_cast<std::uint64_t>(std::chrono::duration_cast<std::chrono::nanoseconds>(std::chrono::steady_clock::now() - settleAt).count());
        }
        if (!writable) {
            for (const auto& snapshot : snapshots) {
                if (address >= snapshot.address && bytes <= snapshot.bytes.size() && address - snapshot.address <= snapshot.bytes.size() - bytes) {
                    resolvedBy = "snapshot";
                    snapshotBytes += bytes;
                    return uploadBytes(snapshot.bytes.data() + (address - snapshot.address), bytes, bytes);
                }
            }
        }
        const auto windows = device->Guest().Snapshot();
        if (windows != nullptr) {
            if (const auto resolved = Metal::Resolve(*windows, address, bytes); resolved && (!writable || (resolved.window->writable && !resolved.window->copied))) {
                resolvedBy = "window";
                if (writable) {
                    noteWrite(address, bytes);
                    recordGpuWrite(address, bytes);
                }
                return resolved.deviceAddress;
            }
        }
        if (const auto* import = importHost(address, bytes)) {
            resolvedBy = "import";
            if (writable) {
                noteWrite(address, bytes);
                recordGpuWrite(address, bytes);
            }
            return import->buffer.gpuAddress + (address - import->span.base);
        }
        resolvedBy = writable ? "staged, written back" : "staged";
        if (writable) {
            noteWrite(address, bytes);
            recordGpuWrite(address, bytes);
        }
        auto buffer = device->NewSharedBuffer(bytes, "AnyPS5 staged guest range");
        if (!buffer) throw std::runtime_error("AGC graphics: Metal staging buffer could not be allocated");
        std::memcpy(buffer.contents, reinterpret_cast<const void*>(address), bytes);
        staged.push_back(buffer);
        if (writable) writeBacks.push_back({reinterpret_cast<void*>(address), buffer.contents, static_cast<std::size_t>(bytes)});
        return buffer.gpuAddress;
    }

    // The table only depends on the window snapshot and the host imports, and the upload stays valid until the
    // command buffer completes, so every stage of the same submit shares one copy.
    struct BdaCache {
        std::shared_ptr<const Metal::WindowSnapshot> windows;
        std::size_t imports = 0;
        std::uint64_t epoch = 0;
        std::uint64_t address = 0;
    } bdaCache;

    std::uint64_t bdaTable(std::span<const Graphics::GuestMemorySnapshot>) {
        std::vector<ShaderRecompiler::BdaAbi::Range> ranges;
        const auto windows = device->Guest().Snapshot();
        if (bdaCache.address != 0 && bdaCache.windows == windows && bdaCache.imports == imports.size() && bdaCache.epoch == epoch) return bdaCache.address;
        if (windows != nullptr) ranges = windows->table;
        for (const auto& import : imports) {
            ranges.push_back({import.span.base, import.span.End(), import.buffer.gpuAddress, ShaderRecompiler::BdaAbi::Read | ShaderRecompiler::BdaAbi::Write, 0});
        }
        std::sort(ranges.begin(), ranges.end(), [](const auto& left, const auto& right) { return left.begin < right.begin; });
        const auto bytes = Metal::BdaTableBytes(ranges.size());
        const auto allocation = upload(bytes);
        Metal::WriteBdaTable(std::span<std::byte>(allocation.data, bytes), ranges);
        bdaCache = {windows, imports.size(), epoch, allocation.gpuAddress};
        return allocation.gpuAddress;
    }

    void begin() {
        if (open) return;
        open = sync->Begin(Queue, "AnyPS5 commands");
    }

    void endRender() {
        if (render == nil) return;
        [render endEncoding];
        render = nil;
        passKey.clear();
    }

    void endCompute() {
        if (encoder == nil) return;
        [encoder endEncoding];
        encoder = nil;
    }

    id<MTL4ComputeCommandEncoder> computeEncoder() {
        begin();
        endRender();
        if (encoder != nil) return encoder;
        id<MTL4CommandBuffer> commands = (__bridge id<MTL4CommandBuffer>)open.commands;
        encoder = [commands computeCommandEncoder];
        if (encoder == nil) throw std::runtime_error("AGC graphics: Metal compute encoder could not be created");
        [encoder barrierAfterQueueStages:MTLStageDispatch | MTLStageBlit | MTLStageVertex | MTLStageFragment | MTLStageMesh beforeStages:MTLStageDispatch | MTLStageBlit visibilityOptions:MTL4VisibilityOptionDevice];
        encodedDispatches = 0;
        return encoder;
    }

    void encodeWritebacks(const std::vector<CachedSurface*>& surfaces) {
        auto compute = computeEncoder();
        [compute barrierAfterEncoderStages:MTLStageDispatch | MTLStageBlit beforeEncoderStages:MTLStageDispatch visibilityOptions:MTL4VisibilityOptionDevice];
        writebackSurfaces += surfaces.size();
        cbWritebacks += static_cast<std::uint32_t>(surfaces.size());
        for (auto* surface : surfaces) {
            textures->EncodeWriteback((__bridge void*)compute, surface->texture, surface->resource, surface->address);
            cbMovedBytes += surface->guestBytes;
            surface->dirty = false;
        }
        [compute barrierAfterEncoderStages:MTLStageDispatch beforeEncoderStages:MTLStageDispatch | MTLStageBlit visibilityOptions:MTL4VisibilityOptionDevice];
    }

    void writebackDirty(bool scannedToo = true) {
        if (dirtySurfaces.empty()) return;
        if (scannedToo) {
            encodeWritebacks(dirtySurfaces);
            dirtySurfaces.clear();
            return;
        }
        std::vector<CachedSurface*> settle;
        for (auto* surface : dirtySurfaces) {
            if (!surface->scanned) settle.push_back(surface);
        }
        if (settle.empty()) return;
        encodeWritebacks(settle);
        std::erase_if(dirtySurfaces, [](const CachedSurface* surface) { return !surface->dirty; });
    }

    void encodeDepthExports(const std::vector<DepthSurface*>& surfaces) {
        if (Trace()) std::fprintf(stderr, "[metal] depth export of %zu surfaces\n", surfaces.size());
        auto compute = computeEncoder();
        for (auto* surface : surfaces) {
            const auto width = static_cast<std::uint32_t>(surface->texture.width);
            const auto height = static_cast<std::uint32_t>(surface->texture.height);
            const bool combined = surface->texture.pixelFormat != MTLPixelFormatDepth32Float;
            const auto pitch = width * 4u;
            const auto bytes = static_cast<std::uint64_t>(pitch) * height;
            const auto scratch = upload(bytes);
            [compute copyFromTexture:surface->texture sourceSlice:0 sourceLevel:0 sourceOrigin:MTLOriginMake(0, 0, 0) sourceSize:MTLSizeMake(width, height, 1) toBuffer:(__bridge id<MTLBuffer>)scratch.buffer destinationOffset:scratch.offset destinationBytesPerRow:pitch destinationBytesPerImage:bytes options:combined ? MTLBlitOptionDepthFromDepthStencil : MTLBlitOptionNone];
            Upload stencilScratch;
            if (surface->hasStencilPlane) {
                stencilScratch = upload(static_cast<std::uint64_t>(width) * height);
                [compute copyFromTexture:surface->texture sourceSlice:0 sourceLevel:0 sourceOrigin:MTLOriginMake(0, 0, 0) sourceSize:MTLSizeMake(width, height, 1) toBuffer:(__bridge id<MTLBuffer>)stencilScratch.buffer destinationOffset:stencilScratch.offset destinationBytesPerRow:width destinationBytesPerImage:static_cast<std::uint64_t>(width) * height options:MTLBlitOptionStencilFromDepthStencil];
            }
            [compute barrierAfterEncoderStages:MTLStageBlit beforeEncoderStages:MTLStageDispatch visibilityOptions:MTL4VisibilityOptionDevice];
            if (Trace()) depthProbes.emplace_back(reinterpret_cast<const float*>(scratch.data), static_cast<std::size_t>(bytes / 4u));
            if (Trace()) std::fprintf(stderr, "[metal] depth export: texture %p guest %016llx device %016llx, %ux%u, tile %u, format %u, bytes %llu, stencil %d\n", (__bridge void*)surface->texture, static_cast<unsigned long long>(surface->guestAddress), static_cast<unsigned long long>(surface->address), width, height, static_cast<unsigned>(surface->resource.tileMode), surface->resource.format, static_cast<unsigned long long>(surface->guestBytes), surface->hasStencilPlane ? 1 : 0);
            textureManager().EncodeLinearToTiled((__bridge void*)compute, surface->resource, surface->address, scratch.gpuAddress, pitch);
            if (surface->hasStencilPlane) textureManager().EncodeLinearToTiled((__bridge void*)compute, surface->stencilResource, surface->stencilAddress, stencilScratch.gpuAddress, width);
            [compute barrierAfterEncoderStages:MTLStageDispatch beforeEncoderStages:MTLStageDispatch | MTLStageBlit visibilityOptions:MTL4VisibilityOptionDevice];
            cbMovedBytes += surface->guestBytes + surface->stencilGuestBytes;
            surface->dirty = false;
            surface->coherent = true;
            surface->stamp = GuestMemory::TrackerGeneration();
        }
        writebackSurfaces += surfaces.size();
        cbWritebacks += static_cast<std::uint32_t>(surfaces.size());
        ++epoch;
    }

    void writebackDepths() {
        if (dirtyDepths.empty()) return;
        encodeDepthExports(dirtyDepths);
        dirtyDepths.clear();
    }

    bool writebackOverlapping(std::uint64_t address, std::uint64_t bytes, const CachedSurface* self) {
        if ((dirtySurfaces.empty() && dirtyDepths.empty()) || bytes == 0) return false;
        bool any = false;
        std::vector<CachedSurface*> hit;
        for (auto* surface : dirtySurfaces) {
            if (surface != self && surface->guestAddress < address + bytes && address < surface->guestAddress + surface->guestBytes) hit.push_back(surface);
        }
        if (!hit.empty()) {
            encodeWritebacks(hit);
            std::erase_if(dirtySurfaces, [](const CachedSurface* surface) { return !surface->dirty; });
            any = true;
        }
        std::vector<DepthSurface*> depthHit;
        for (auto* surface : dirtyDepths) {
            if ((surface->guestAddress < address + bytes && address < surface->guestAddress + surface->guestBytes) || (surface->hasStencilPlane && surface->stencilGuestAddress < address + bytes && address < surface->stencilGuestAddress + surface->stencilGuestBytes)) depthHit.push_back(surface);
        }
        if (!depthHit.empty()) {
            encodeDepthExports(depthHit);
            std::erase_if(dirtyDepths, [](const DepthSurface* surface) { return !surface->dirty; });
            any = true;
        }
        return any;
    }

    void flush(bool settleSurfaces = true) {
        if (!open) return;
        @autoreleasepool {
            if (settleSurfaces) writebackDirty(false);
            endRender();
            endCompute();
            sync->EncodeLabels(open);
            if (gpuTimeEnabled()) {
                char tag[160];
                std::snprintf(tag, sizeof(tag), "draws %u, passes %u, dispatches %u, writebacks %u, uploads %u, scanouts %u, %llu MB moved", cbDraws, cbPasses, cbDispatches, cbWritebacks, cbUploads, cbScanouts, static_cast<unsigned long long>(cbMovedBytes >> 20u));
                device->TagNextSubmit(std::string(tag) + ", " + cbLastDraw);
                cbLastDraw.clear();
            }
            cbDraws = cbPasses = cbDispatches = cbWritebacks = cbScanouts = cbUploads = 0;
            cbMovedBytes = 0;
            const auto serial = sync->Submit(&open, 1);
            open = {};
            if (chunk != nullptr) sealing.push_back(chunk);
            chunk = nullptr;
            for (auto* item : sealing) {
                item->inflight = true;
                item->serial = serial;
            }
            sealing.clear();
            auto& completion = completions[serial];
            completion.submitted = std::chrono::steady_clock::now();
            ++flushes;
            completion.writeBacks = std::move(writeBacks);
            if (!openLabels.empty()) {
                completion.labels = std::move(openLabels);
                openLabels.clear();
                armCompletion(serial, completion);
            }
            openLabelsSince = {};
            gdsStageOpen = false;
            ldsStageOpen = false;
            completion.staged = std::move(staged);
            writeBacks.clear();
            staged.clear();
            if (textures != nullptr) textures->Seal(Queue, serial);
            lastSerial = serial;
            for (auto& write : pendingWrites) {
                if (write.serial == 0) write.serial = serial;
            }
            for (const auto* surface : dirtySurfaces) {
                noteWrite(surface->guestAddress, surface->guestBytes);
                recordGpuWrite(surface->guestAddress, surface->guestBytes);
            }
            for (const auto* surface : dirtyDepths) {
                noteWrite(surface->guestAddress, surface->guestBytes);
                recordGpuWrite(surface->guestAddress, surface->guestBytes);
                if (surface->hasStencilPlane) {
                    noteWrite(surface->stencilGuestAddress, surface->stencilGuestBytes);
                    recordGpuWrite(surface->stencilGuestAddress, surface->stencilGuestBytes);
                }
            }
            recordedSinceSubmit = 0;
            ++epoch;
        }
    }

    void complete(std::uint64_t through) {
        while (!completions.empty() && completions.begin()->first <= through) {
            auto entry = std::move(completions.begin()->second);
            completions.erase(completions.begin());
            const auto latency = std::chrono::duration<double, std::milli>(std::chrono::steady_clock::now() - entry.submitted).count();
            completionMsTotal += latency;
            completionMsMax = std::max(completionMsMax, latency);
            ++completedFlushes;
            for (const auto& item : entry.writeBacks) std::memcpy(item.host, item.staged, item.bytes);
            for (const auto& buffer : entry.staged) device->ReleaseBuffer(buffer);
            for (const auto& label : entry.labels) storeLabel(label);
            for (auto& action : entry.actions) action();
        }
        const auto before = pendingWrites.size();
        std::erase_if(pendingWrites, [&](const PendingWrite& write) { return write.serial != 0 && write.serial <= through; });
        if (pendingTotal().fetch_sub(before - pendingWrites.size(), std::memory_order_acq_rel) == before - pendingWrites.size()) {
            pendingLow().store(~0ull, std::memory_order_release);
            pendingHigh().store(0, std::memory_order_release);
        }
        pendingCount.store(pendingWrites.size(), std::memory_order_release);
        checkFault();
    }

    static void storeLabel(const LabelStore& label) {
        if (label.bytes.size() == 8 && label.address % 8 == 0) {
            std::uint64_t value;
            std::memcpy(&value, label.bytes.data(), 8);
            std::atomic_ref<std::uint64_t>(*reinterpret_cast<std::uint64_t*>(label.address)).store(value, std::memory_order_release);
            return;
        }
        for (std::size_t done = 0; done < label.bytes.size(); done += 4) {
            std::uint32_t value;
            std::memcpy(&value, label.bytes.data() + done, 4);
            std::atomic_ref<std::uint32_t>(*reinterpret_cast<std::uint32_t*>(label.address + done)).store(value, std::memory_order_relaxed);
        }
        std::atomic_thread_fence(std::memory_order_release);
    }

    void armCompletion(std::uint64_t serial, Completion& completion) {
        if (completion.waking) return;
        completion.waking = true;
        if (waker == nullptr) {
            waker = std::make_shared<Waker>();
            completer = std::thread([this, signal = waker] { runCompleter(*signal); });
        }
        sync->OnComplete(Queue, serial, [signal = waker] { signal->Notify(); });
    }

    Completion* afterRecorded() {
        reap();
        if (open) flush(false);
        if (completions.empty()) return nullptr;
        auto& [serial, completion] = *completions.rbegin();
        armCompletion(serial, completion);
        return &completion;
    }

    bool openWriteOverlaps(std::uint64_t address, std::uint64_t bytes) const {
        const auto end = address + bytes;
        return std::any_of(pendingWrites.begin(), pendingWrites.end(), [&](const auto& write) { return write.serial == 0 && write.begin < end && address < write.end; });
    }

    void runCompleter(Waker& signal) {
        for (;;) {
            {
                std::unique_lock lock(signal.mutex);
                signal.ready.wait(lock, [&] { return signal.pending || signal.stop; });
                if (signal.stop) return;
                signal.pending = false;
            }
            try {
                std::lock_guard lock(mutex);
                reap();
            } catch (const std::exception& error) {
                std::fprintf(stderr, "[metal] completion failed: %s\n", error.what());
            }
        }
    }

    void noteWrite(std::uint64_t address, std::uint64_t bytes, std::uint64_t serial = 0) {
        const auto end = address + bytes;
        if (!pendingWrites.empty() && pendingWrites.back().serial == serial && pendingWrites.back().begin <= address && pendingWrites.back().end >= end) return;
        pendingWrites.push_back({address, end, serial});
        for (auto low = pendingLow().load(std::memory_order_acquire); address < low && !pendingLow().compare_exchange_weak(low, address, std::memory_order_acq_rel);) {}
        for (auto high = pendingHigh().load(std::memory_order_acquire); end > high && !pendingHigh().compare_exchange_weak(high, end, std::memory_order_acq_rel);) {}
        pendingTotal().fetch_add(1, std::memory_order_acq_rel);
        pendingCount.store(pendingWrites.size(), std::memory_order_release);
    }

    static std::mutex& targetsMutex() {
        static std::mutex lock;
        return lock;
    }

    static std::vector<State*>& targets() {
        static std::vector<State*> list;
        return list;
    }

    static std::atomic<std::size_t>& pendingTotal() {
        static std::atomic<std::size_t> total{0};
        return total;
    }

    static std::atomic<std::uint64_t>& pendingLow() {
        static std::atomic<std::uint64_t> low{~0ull};
        return low;
    }

    static std::atomic<std::uint64_t>& pendingHigh() {
        static std::atomic<std::uint64_t> high{0};
        return high;
    }

    static void flushHook(std::uint64_t address, std::size_t bytes) {
        if (pendingTotal().load(std::memory_order_acquire) == 0) return;
        if (address + bytes <= pendingLow().load(std::memory_order_acquire) || address >= pendingHigh().load(std::memory_order_acquire)) return;
        static thread_local std::vector<State*> active;
        active.clear();
        {
            std::lock_guard lock(targetsMutex());
            for (auto* target : targets()) {
                if (target->pendingCount.load(std::memory_order_acquire) == 0) continue;
                target->hookUsers.fetch_add(1, std::memory_order_acq_rel);
                active.push_back(target);
            }
        }
        const auto targetsHeld = active;
        std::exception_ptr failure;
        for (auto* target : targetsHeld) {
            try {
                if (!failure) target->flushFor(address, bytes);
            } catch (...) {
                failure = std::current_exception();
            }
            target->hookUsers.fetch_sub(1, std::memory_order_acq_rel);
        }
        if (failure) std::rethrow_exception(failure);
    }

    void flushFor(std::uint64_t address, std::size_t bytes) {
        std::lock_guard lock(mutex);
        reap();
        if (!encodingNow && writebackOverlapping(address, bytes, nullptr)) {
            flush();
            ++hookSubmits;
        }
        const auto end = address + bytes;
        bool open = false;
        std::uint64_t wait = 0;
        for (const auto& write : pendingWrites) {
            if (write.end <= address || write.begin >= end) continue;
            if (write.serial == 0) open = true;
            else wait = std::max(wait, write.serial);
        }
        if (open && !encodingNow) {
            flush();
            wait = lastSerial;
            ++hookSubmits;
        }
        if (wait == 0) return;
        if (device->CompletedSerial(Queue) < wait) ++hookWaits;
        drain(wait);
    }

    bool copyWhenIdle(std::uint64_t destination, std::uint64_t source, std::size_t bytes) {
        std::lock_guard lock(mutex);
        reap();
        if (open || encodingNow || !completions.empty() || !pendingWrites.empty() || recordedSinceSubmit != 0) return false;
        GuestMemory::StoreOwnBytes(destination, bytes, [&] { std::memcpy(reinterpret_cast<void*>(destination), reinterpret_cast<const void*>(source), bytes); });
        return true;
    }

    void drain(std::uint64_t serial) {
        if (serial == 0) return;
        if (!device->WaitSerial(Queue, serial, WaitTimeoutMs)) throw std::runtime_error("AGC graphics: Metal queue did not finish in time");
        complete(serial);
    }

    void reap() {
        complete(device->CompletedSerial(Queue));
    }

    void checkFault() {
        if (!fault) return;
        auto* record = static_cast<ShaderRecompiler::BdaAbi::Fault*>(fault.contents);
        if (record->state != ShaderRecompiler::BdaAbi::FaultState::Ready) return;
        const auto address = static_cast<unsigned long long>(record->address);
        if (record->reason == ShaderRecompiler::BdaAbi::FaultReason::UnlinkedCall) std::fprintf(stderr, "[metal] shader stage %u called address 0x%llx at program counter 0x%x, which no linked callee of that call matches\n", record->stage, address, static_cast<unsigned>(record->instruction));
        else if (record->reason == ShaderRecompiler::BdaAbi::FaultReason::WindowLaneSpill) std::fprintf(stderr, "[metal] shader stage %u: a relative write stored %u in lane %llu of vector window slot %llu, which holds a scalar spilled with v_writelane_b32 that a later v_readlane_b32 was replaced with\n", record->stage, record->bytes, address >> 32u, address & 0xffffffffu);
        else std::fprintf(stderr, "[metal] BDA access failed: address=0x%llx instruction=0x%x bytes=%u stage=%u reason=%u\n", address, static_cast<unsigned>(record->instruction), record->bytes, record->stage, static_cast<unsigned>(record->reason));
        std::memset(fault.contents, 0, ShaderRecompiler::BdaAbi::FaultBufferBytes);
    }

    id<MTLComputePipelineState> pipeline(const ShaderRecompiler::RecompileResult& shader, const std::array<std::uint32_t, 3>& base = {}, std::span<const Metal::FunctionConstant> extra = {}) {
        auto identity = shader.Identity();
        if (base != std::array<std::uint32_t, 3>{}) {
            for (const auto component : base) identity.low = (identity.low ^ (component + 0x9e3779b9u)) * 0x9e3779b97f4a7c15ull;
        }
        for (const auto& constant : extra) identity.high = (identity.high ^ (static_cast<std::uint64_t>(constant.index) << 32u | constant.value)) * 0x9e3779b97f4a7c15ull;
        std::shared_ptr<Metal::CompileTicket> ticket;
        {
            std::lock_guard lock(pipelineMutex);
            auto found = pipelines.find(identity);
            if (found == pipelines.end()) {
                auto source = std::make_shared<const std::string>(shader.msl.Source());
                Metal::ComputePipelineRequest request;
                request.library.text = *source;
                request.library.owner = source;
                request.library.name = "AnyPS5 guest compute";
                request.library.fastMath = true;
                const auto hash = shader.msl.ContentHash();
                request.library.key = Metal::CompileKeyBuilder(0x4d534c43ull).Add(hash.low).Add(hash.high).Finish();
                request.function = std::string(ShaderRecompiler::MslEntryPoint);
                const auto declared = DeclaredConstants(*source);
                for (const auto& constant : shader.specialization) {
                    if (!declared.contains(constant.id)) continue;
                    auto value = constant.value;
                    if (ShaderRecompiler::PipelineSpecialization::IsWorkgroupOffset(constant.id)) value = base[constant.id - ShaderRecompiler::PipelineSpecialization::WorkgroupOffsetBase];
                    request.constants.push_back({constant.id, value, false});
                }
                for (const auto& constant : extra) {
                    if (declared.contains(constant.index)) request.constants.push_back(constant);
                }
                request.label = "AnyPS5 guest compute";
                request.priority = Metal::CompilePriority::Urgent;
                if (Trace()) {
                    std::fprintf(stderr, "[metal] compute pipeline %016llx%016llx:\n%.*s\n", static_cast<unsigned long long>(identity.high), static_cast<unsigned long long>(identity.low), static_cast<int>(source->size()), source->data());
                    for (const auto& constant : request.constants) std::fprintf(stderr, "[metal] function constant %u = 0x%x\n", constant.index, constant.value);
                }
                ticket = compiler->Compute(request);
                pipelines.emplace(identity, PipelineEntry{std::move(source), ticket});
                pipelinesCreated.fetch_add(1, std::memory_order_relaxed);
                GlobalComputePipelinesCreated().fetch_add(1, std::memory_order_relaxed);
            } else {
                ticket = found->second.ticket;
            }
        }
        if (!ticket->Ready()) ticket->Wait(PipelineTimeoutMs);
        if (!ticket->Ready()) {
            if (Verbose()) std::fprintf(stderr, "%.*s\n", static_cast<int>(shader.msl.Source().size()), shader.msl.Source().data());
            throw std::runtime_error("AGC graphics: Metal compute pipeline failed to build: " + (ticket->Done() ? ticket->Error() : std::string("timed out")));
        }
        return (__bridge id<MTLComputePipelineState>)ticket->ProductAs<Metal::CompiledPipeline>()->native;
    }

    void attachWindow(const PresentationWindow& target) {
        if (target.createSurface == nullptr) throw std::runtime_error("AGC graphics: the presentation window has no Metal layer provider");
        const auto layer = reinterpret_cast<void*>(target.createSurface(target.context, nullptr));
        if (layer == nullptr) throw std::runtime_error("AGC graphics: the video output could not create a Metal layer for its window");
        std::string failure;
        presenter = Metal::Presenter::Create(*device, layer, Metal::PresenterOptions::FromEnvironment(), &failure);
        if (presenter == nullptr) throw std::runtime_error("AGC graphics: Metal presenter could not be created: " + failure);
        window = target.context;
    }

    void stagePresent(std::uint32_t width, std::uint32_t height, std::span<const std::byte> bgra) {
        if (width == 0 || height == 0 || bgra.size() < static_cast<std::size_t>(width) * height * 4u) throw std::runtime_error("AGC graphics: Metal present source is empty or too small");
        const auto slot = presentTarget(width, height);
        [presentTextures[slot] replaceRegion:MTLRegionMake2D(0, 0, width, height) mipmapLevel:0 withBytes:bgra.data() bytesPerRow:static_cast<NSUInteger>(width) * 4u];
        presentAfter = 0;
        pendingPresent = slot;
    }

    std::size_t presentTarget(std::uint32_t width, std::uint32_t height) {
        const auto slot = presentSlot;
        presentSlot = (presentSlot + 1u) % PresentSlots;
        if (presentSerials[slot] != 0 && !device->WaitSerial(Queue, presentSerials[slot], WaitTimeoutMs)) throw std::runtime_error("AGC graphics: Metal present slot did not retire in time");
        auto& texture = presentTextures[slot];
        if (texture == nil || texture.width != width || texture.height != height) {
            if (texture != nil) {
                id<MTLTexture> retired = texture;
                texture = nil;
                device->RetireAllocation((__bridge void*)retired, {});
            }
            MTLTextureDescriptor* descriptor = [MTLTextureDescriptor texture2DDescriptorWithPixelFormat:MTLPixelFormatBGRA8Unorm width:width height:height mipmapped:NO];
            descriptor.storageMode = MTLStorageModeShared;
            descriptor.hazardTrackingMode = MTLHazardTrackingModeUntracked;
            descriptor.usage = MTLTextureUsageShaderRead | MTLTextureUsageShaderWrite;
            texture = [native newTextureWithDescriptor:descriptor];
            if (texture == nil) throw std::runtime_error("AGC graphics: Metal present texture could not be created");
            texture.label = @"AnyPS5 present source";
            device->AddResidentAllocation((__bridge void*)texture);
        }
        presentWidth = width;
        presentHeight = height;
        return slot;
    }

    id<MTLComputePipelineState> scanout() {
        if (scanoutPipeline != nil) return scanoutPipeline;
        NSError* error = nil;
        id<MTLLibrary> library = [native newLibraryWithSource:[NSString stringWithUTF8String:ScanoutSource] options:nil error:&error];
        id<MTLFunction> function = library != nil ? [library newFunctionWithName:@"aps5_scanout"] : nil;
        if (function == nil) throw std::runtime_error(std::string("AGC graphics: Metal scanout kernel failed to compile: ") + (error.localizedDescription.UTF8String ?: ""));
        scanoutPipeline = [native newComputePipelineStateWithFunction:function error:&error];
        if (scanoutPipeline == nil) throw std::runtime_error(std::string("AGC graphics: Metal scanout pipeline failed to build: ") + (error.localizedDescription.UTF8String ?: ""));
        id<MTLFunction> textureFunction = [library newFunctionWithName:@"aps5_scanout_texture"];
        scanoutTexturePipeline = textureFunction != nil ? [native newComputePipelineStateWithFunction:textureFunction error:&error] : nil;
        if (scanoutTexturePipeline == nil) throw std::runtime_error(std::string("AGC graphics: Metal texture scanout pipeline failed to build: ") + (error.localizedDescription.UTF8String ?: ""));
        MTL4ArgumentTableDescriptor* descriptor = [MTL4ArgumentTableDescriptor new];
        descriptor.maxBufferBindCount = 2;
        descriptor.maxTextureBindCount = 2;
        scanoutTable = [native newArgumentTableWithDescriptor:descriptor error:&error];
        if (scanoutTable == nil) throw std::runtime_error("AGC graphics: Metal scanout argument table could not be created");
        return scanoutPipeline;
    }

    // A frame that was just rendered into a cached surface is scanned out straight from its texture: no 4K writeback to guest memory and no detiling kernel.
    static bool DirectScanoutFormat(MTLPixelFormat format, std::uint32_t& redLow) {
        switch (format) {
        case MTLPixelFormatRGBA8Unorm:
        case MTLPixelFormatRGB10A2Unorm: redLow = 1u; return true;
        case MTLPixelFormatBGRA8Unorm:
        case MTLPixelFormatBGR10A2Unorm: redLow = 0u; return true;
        default: return false;
        }
    }

    bool stageDirectScanout(const DisplayBuffer& buffer) {
        ++scanoutFrames;
        if (buffer.tilingMode > 1u) return false;
        CachedSurface* found = nullptr;
        std::uint32_t textureRedLow = 0;
        for (auto& [key, surface] : surfaces) {
            if (surface.guestAddress != buffer.address || scanoutFrames - surface.drawnFrame > 2u) continue;
            id<MTLTexture> texture = (__bridge id<MTLTexture>)surface.texture.texture;
            std::uint32_t redLow = 0;
            if (texture == nil || (texture.textureType != MTLTextureType2D && texture.textureType != MTLTextureType2DArray) || texture.sampleCount != 1 || (!surface.scaled && (texture.width != buffer.width || texture.height != buffer.height)) || !DirectScanoutFormat(texture.pixelFormat, redLow)) continue;
            if (found != nullptr && found->drawnFrame > surface.drawnFrame) continue;
            found = &surface;
            textureRedLow = redLow;
        }
        if (found == nullptr) {
            if (std::any_of(surfaces.begin(), surfaces.end(), [&](const auto& entry) { return entry.second.scaled && entry.second.guestAddress == buffer.address; })) scaleRefused[buffer.address] = true;
            if (directDeclined++ < 3u || directDeclined % 1200u == 0u) {
                std::fprintf(stderr, "[metal] direct scanout declined (#%llu): display buffer %llx %ux%u tiling %u format %llx; surfaces:", static_cast<unsigned long long>(directDeclined), static_cast<unsigned long long>(buffer.address), buffer.width, buffer.height, static_cast<unsigned>(buffer.tilingMode), static_cast<unsigned long long>(buffer.pixelFormat));
                std::size_t listed = 0;
                for (auto& [key, surface] : surfaces) {
                    if (surface.guestAddress == 0 || scanoutFrames - surface.drawnFrame > 2u || listed++ >= 6u) continue;
                    id<MTLTexture> texture = (__bridge id<MTLTexture>)surface.texture.texture;
                    std::fprintf(stderr, " [%llx %lux%lu fmt %lu type %lu samples %lu dirty %d]", static_cast<unsigned long long>(surface.guestAddress), static_cast<unsigned long>(texture.width), static_cast<unsigned long>(texture.height), static_cast<unsigned long>(texture.pixelFormat), static_cast<unsigned long>(texture.textureType), static_cast<unsigned long>(texture.sampleCount), surface.dirty ? 1 : 0);
                }
                std::fprintf(stderr, "\n");
            }
            return false;
        }
        id<MTLTexture> texture = (__bridge id<MTLTexture>)found->texture.texture;
        if (texture.textureType == MTLTextureType2DArray) {
            Metal::ViewInfo view;
            view.pixelFormat = found->texture.pixelFormat;
            view.kind = Metal::TextureKind::Tex2D;
            view.changeKind = true;
            texture = (__bridge id<MTLTexture>)viewOf(*found, view).texture;
        }
        found->scanned = true;
        const auto outWidth = static_cast<std::uint32_t>(texture.width);
        const auto outHeight = static_cast<std::uint32_t>(texture.height);
        const std::uint32_t swap = textureRedLow != (DisplayRedLow(buffer.pixelFormat) ? 1u : 0u) ? 1u : 0u;
        const auto slot = presentTarget(outWidth, outHeight);
        auto compute = computeEncoder();
        [compute barrierAfterEncoderStages:MTLStageDispatch | MTLStageBlit beforeEncoderStages:MTLStageDispatch visibilityOptions:MTL4VisibilityOptionDevice];
        [scanoutTable setAddress:uploadBytes(&swap, sizeof(swap)) atIndex:0];
        [scanoutTable setTexture:texture.gpuResourceID atIndex:0];
        [scanoutTable setTexture:presentTextures[slot].gpuResourceID atIndex:1];
        [compute setComputePipelineState:scanoutTexturePipeline];
        [compute setArgumentTable:scanoutTable];
        [compute dispatchThreads:MTLSizeMake(outWidth, outHeight, 1) threadsPerThreadgroup:MTLSizeMake(16, 8, 1)];
        ++encodedDispatches;
        ++cbScanouts;
        flush(false);
        reap();
        presentAfter = lastSerial;
        pendingPresent = slot;
        return true;
    }

    void stageScanout(const DisplayBuffer& buffer) {
        const auto bytes = DisplayBufferSize(buffer);
        GuestMemory::CheckRange(reinterpret_cast<const void*>(buffer.address), bytes, buffer.alignment);
        auto state = scanout();
        registry->Refresh();
        begin();
        if (const auto limit = OutputHeightLimit(); limit != 0u && buffer.height > limit && !scaleRefused.contains(buffer.address) && GpuScanout(buffer)) scanoutSizes[buffer.address] = {buffer.width, buffer.height};
        if (stageDirectScanout(buffer)) return;
        writebackDirty();
        const auto source = resolve(buffer.address, bytes, false, {});
        const ScanoutParams params{buffer.width, buffer.height, buffer.pitchInPixel == 0 ? buffer.width : buffer.pitchInPixel, (buffer.width + 127u) / 128u, buffer.tilingMode == 0 ? 1u : 0u, DisplayRedLow(buffer.pixelFormat) ? 1u : 0u, DisplayTenBit(buffer.pixelFormat) ? 1u : 0u};
        const auto slot = presentTarget(buffer.width, buffer.height);
        auto compute = computeEncoder();
        [compute barrierAfterEncoderStages:MTLStageDispatch | MTLStageBlit beforeEncoderStages:MTLStageDispatch visibilityOptions:MTL4VisibilityOptionDevice];
        [scanoutTable setAddress:source atIndex:0];
        [scanoutTable setAddress:uploadBytes(&params, sizeof(params)) atIndex:1];
        [scanoutTable setTexture:presentTextures[slot].gpuResourceID atIndex:0];
        [compute setComputePipelineState:state];
        [compute setArgumentTable:scanoutTable];
        [compute dispatchThreads:MTLSizeMake(buffer.width, buffer.height, 1) threadsPerThreadgroup:MTLSizeMake(16, 8, 1)];
        ++encodedDispatches;
        ++cbScanouts;
        flush();
        reap();
        presentAfter = lastSerial;
        pendingPresent = slot;
    }

    double presentPending() {
        if (!pendingPresent) return 0.0;
        const auto slot = *pendingPresent;
        pendingPresent.reset();
        Metal::PresentSource source;
        source.texture = (__bridge void*)presentTextures[slot];
        source.width = presentWidth;
        source.height = presentHeight;
        const auto scanned = presentAfter;
        presentAfter = 0;
        const auto began = std::chrono::steady_clock::now();
        if (scanned != 0) device->WaitOnQueue(Queue, Queue, scanned);
        const auto result = presenter->Present(source);
        const auto presented = std::chrono::steady_clock::now();
        if (result.serial != 0) presentSerials[slot] = result.serial;
        if (scanned != 0 && !device->WaitSerial(Queue, scanned, WaitTimeoutMs)) throw std::runtime_error("AGC graphics: Metal scanout did not finish in time");
        const auto waited = std::chrono::steady_clock::now();
        presentMs[0] += std::chrono::duration<double, std::milli>(presented - began).count();
        presentMs[1] += std::chrono::duration<double, std::milli>(waited - presented).count();
        presentMs[2] += result.pacedMs;
        presentMs[3] += result.waitMs;
        reportPresents();
        return result.pacedMs + result.waitMs;
    }

    void reportPresents() {
        const auto now = std::chrono::steady_clock::now();
        ++reportFrames;
        const bool first = reportAt == std::chrono::steady_clock::time_point{};
        if (!first && now - reportAt < std::chrono::seconds(10)) return;
        const auto stats = presenter->Stats();
        const auto seconds = first ? 0.0 : std::chrono::duration<double>(now - reportAt).count();
        const auto presented = stats.presented - reportStats.presented;
        const auto drawCount = draws.load(std::memory_order_relaxed);
        const auto dispatchCount = dispatches.load(std::memory_order_relaxed);
        const std::array<std::uint64_t, 3> labels{labelsOnCompletion.load(std::memory_order_relaxed), labelsOnCpu.load(std::memory_order_relaxed), actionsOnCompletion.load(std::memory_order_relaxed)};
        std::fprintf(stderr, "[metal] present: %llu flips in %.1f s (%.1f fps), %llu presented, %llu suspended, %llu without drawable, %llu upscaled; source %ux%u, refresh %.0f Hz, effective %.1f Hz; %llu draws, %llu dispatches; CPU accesses to GPU-written ranges: %llu submits, %llu waits; labels: %llu on completion, %llu on CPU, %llu completion actions; %llu KiB snapshot uploads\n",
                     static_cast<unsigned long long>(reportFrames), seconds, seconds > 0.0 ? static_cast<double>(presented) / seconds : 0.0, static_cast<unsigned long long>(presented),
                     static_cast<unsigned long long>(stats.suspended - reportStats.suspended), static_cast<unsigned long long>(stats.noDrawable - reportStats.noDrawable),
                     static_cast<unsigned long long>(stats.upscaled - reportStats.upscaled), presentWidth, presentHeight, stats.refreshHz, stats.effectiveHz,
                     static_cast<unsigned long long>(drawCount - reportDraws), static_cast<unsigned long long>(dispatchCount - reportDispatches), static_cast<unsigned long long>(hookSubmits - reportSubmits), static_cast<unsigned long long>(hookWaits - reportWaits),
                     static_cast<unsigned long long>(labels[0] - reportLabels[0]), static_cast<unsigned long long>(labels[1] - reportLabels[1]), static_cast<unsigned long long>(labels[2] - reportLabels[2]),
                     static_cast<unsigned long long>((snapshotBytes - reportSnapshotBytes) / 1024));
        if (reportFrames != 0u) std::fprintf(stderr, "[metal] present per flip: %.2f ms Present call (paced %.2f ms, drawable wait %.2f ms), %.2f ms wait for scanout serial\n", presentMs[0] / static_cast<double>(reportFrames), presentMs[2] / static_cast<double>(reportFrames), presentMs[3] / static_cast<double>(reportFrames), presentMs[1] / static_cast<double>(reportFrames));
        std::fprintf(stderr, "[metal] flushes %llu, writeback surfaces %llu, submit-to-completion %.2f ms avg, %.2f ms max over %llu completions\n", static_cast<unsigned long long>(flushes), static_cast<unsigned long long>(writebackSurfaces), completedFlushes != 0u ? completionMsTotal / static_cast<double>(completedFlushes) : 0.0, completionMsMax, static_cast<unsigned long long>(completedFlushes));
        if (std::getenv("APS5_METAL_GPU_TIME") != nullptr) {
            NSProcessInfo* process = [NSProcessInfo processInfo];
            std::fprintf(stderr, "[metal] device state: thermal %ld, low power mode %d, allocated %.0f MB of %.0f MB recommended\n", static_cast<long>(process.thermalState), process.lowPowerModeEnabled ? 1 : 0, static_cast<double>(native.currentAllocatedSize) / 1048576.0, static_cast<double>(native.recommendedMaxWorkingSetSize) / 1048576.0);
        }
        if (drawPhaseDraws != 0u) {
            const auto per = [&](std::size_t phase) { return static_cast<double>(drawPhaseNs[phase]) / static_cast<double>(drawPhaseDraws) / 1000.0; };
            std::fprintf(stderr, "[metal] cpu per draw over %llu draws: lock wait %.2f us, pipeline %.2f us, stage binding %.2f us, surfaces %.2f us, uploads+pass %.2f us, encode %.2f us, bookkeeping %.2f us\n", static_cast<unsigned long long>(drawPhaseDraws), per(0), per(1), per(2), per(3), per(4), per(5), per(6));
            const auto bind = [&](std::size_t phase) { return static_cast<double>(bindPhaseNs[phase]) / static_cast<double>(drawPhaseDraws) / 1000.0; };
            std::fprintf(stderr, "[metal] cpu per draw inside stage binding: prelude %.2f us, image decode+loop %.2f us, plus surfaceFor %.2f us, resolve %.2f us, view %.2f us, buffers %.2f us, samplers %.2f us, tables %.2f us, epilogue+bda %.2f us\n", bind(0), bind(2) + bind(6), bind(7), bind(8), bind(9), bind(1), bind(3), bind(4), bind(5));
            const auto path = [&](std::size_t index) { return static_cast<double>(resolveNs[index]) / static_cast<double>(drawPhaseDraws) / 1000.0; };
            const auto calls = [&](std::size_t index) { return static_cast<double>(resolveCalls[index]) / static_cast<double>(drawPhaseDraws); };
            std::fprintf(stderr, "[metal] resolve per draw: snapshot %.2f us (%.2f calls), window %.2f us (%.2f calls), import %.2f us (%.2f calls), staged %.2f us (%.2f calls), settle %.2f us\n", path(0), calls(0), path(1), calls(1), path(2), calls(2), path(3), calls(3), static_cast<double>(settleNs) / static_cast<double>(drawPhaseDraws) / 1000.0);
            resolveNs = {};
            resolveCalls = {};
            settleNs = 0;
            drawPhaseNs = {};
            bindPhaseNs = {};
            drawPhaseDraws = 0;
        }
        const auto gpu = device->TakeGpuTime();
        if (gpu.enabled) std::fprintf(stderr, "[metal] gpu busy %.1f ms over %llu command buffers in %.1f s (%.1f %% of wall), longest %.2f ms (%s)\n", gpu.busyMs, static_cast<unsigned long long>(gpu.commandBuffers), seconds, seconds > 0.0 ? gpu.busyMs / (seconds * 10.0) : 0.0, gpu.maxMs, gpu.longestTag.c_str());
        flushes = 0;
        writebackSurfaces = 0;
        completedFlushes = 0;
        completionMsTotal = 0.0;
        completionMsMax = 0.0;
        presentMs = {};
        reportSnapshotBytes = snapshotBytes;
        reportLabels = labels;
        reportAt = now;
        reportFrames = 0;
        reportDraws = drawCount;
        reportDispatches = dispatchCount;
        reportSubmits = hookSubmits;
        reportWaits = hookWaits;
        reportStats = stats;
    }

    void settleForPresent() {
        flush();
        if (lastSerial != 0 && device->CompletedSerial(Queue) < lastSerial) drain(lastSerial);
        else reap();
    }

    Metal::TextureManager& textureManager() {
        if (textures != nullptr) return *textures;
        std::string failure;
        textures = Metal::TextureManager::Create(*device, *compiler, &failure);
        if (textures == nullptr) throw std::runtime_error("AGC graphics: Metal texture manager could not be created: " + failure);
        return *textures;
    }

    id<MTLTexture> nullTexture(Metal::TextureKind kind) {
        const std::size_t index = kind == Metal::TextureKind::Tex2DArray ? 1u : kind == Metal::TextureKind::Tex3D ? 2u : kind == Metal::TextureKind::Tex2DMsaa ? 3u : 0u;
        if (nullTextures[index] != nil) return nullTextures[index];
        MTLTextureDescriptor* descriptor = [MTLTextureDescriptor new];
        descriptor.textureType = index == 1u ? MTLTextureType2DArray : index == 2u ? MTLTextureType3D : index == 3u ? MTLTextureType2DMultisample : MTLTextureType2D;
        descriptor.pixelFormat = MTLPixelFormatRGBA8Unorm;
        descriptor.width = 1;
        descriptor.height = 1;
        descriptor.sampleCount = index == 3u ? 4 : 1;
        descriptor.storageMode = index == 3u ? MTLStorageModePrivate : MTLStorageModeShared;
        descriptor.hazardTrackingMode = MTLHazardTrackingModeUntracked;
        descriptor.usage = index == 3u ? MTLTextureUsageShaderRead : MTLTextureUsageShaderRead | MTLTextureUsageShaderWrite | MTLTextureUsagePixelFormatView;
        id<MTLTexture> texture = [native newTextureWithDescriptor:descriptor];
        if (texture == nil) throw std::runtime_error("AGC graphics: Metal null texture could not be created");
        texture.label = @"AnyPS5 null texture";
        if (index != 3u) {
            const std::uint32_t zero = 0;
            [texture replaceRegion:MTLRegionMake2D(0, 0, 1, 1) mipmapLevel:0 slice:0 withBytes:&zero bytesPerRow:4 bytesPerImage:4];
        }
        device->AddResidentAllocation((__bridge void*)texture);
        nullTextures[index] = texture;
        return texture;
    }

    std::uint64_t image(const ShaderRecompiler::DescriptorBinding& binding, std::uint32_t element, std::span<const Graphics::GuestMemorySnapshot> snapshots, std::vector<ImageUse>& uses) {
        if (!binding.imageShape) throw std::runtime_error("AGC graphics: Metal image binding has no image shape");
        const std::span<const std::uint32_t> words(binding.guestDescriptor.data() + static_cast<std::size_t>(element) * 8u, 8u);
        const bool written = element < binding.imageWritten.size() && binding.imageWritten[element];
        const auto kind = ImageKindOf(binding.binding);
        std::optional<std::uint32_t> storageMip;
        if (kind.storage) {
            storageMip = 0u;
            for (auto previous = element; previous > 0u && std::equal(words.begin(), words.end(), binding.guestDescriptor.begin() + static_cast<std::ptrdiff_t>(previous - 1u) * 8); --previous) ++*storageMip;
        }
        if (element < binding.imageUnnormalized.size() && binding.imageUnnormalized[element] && !Graphics::IsNullTextureResource(words)) {
            const auto resource = Graphics::DecodeTextureResource(words);
            const bool exactAtBase = element < binding.imageUnnormalizedBaseLevel.size() && binding.imageUnnormalizedBaseLevel[element];
            const bool singleLevel = resource.lastLevel <= resource.baseLevel && resource.baseLevel == 0u;
            if (Graphics::EffectiveMinLod(resource) != 0.0f || !(singleLevel || exactAtBase)) throw std::runtime_error("AGC graphics: guest texture sampled with unnormalized coordinates has a minimum LOD clamp, and is neither a single-level view at mip 0 nor read only by image_sample_lz through an S# without minimum LOD or bias, which is not implemented (base level " + std::to_string(resource.baseLevel) + ", last level " + std::to_string(resource.lastLevel) + ")");
        }
        const bool forceSrgb = element < binding.imageSamplers.size() && (binding.imageSamplers[element] & forcingSamplers) != 0u;
        return imageView(words, *binding.imageShape, written, kind.numeric, true, snapshots, uses, storageMip, forceSrgb);
    }

    std::uint64_t tableImage(const ShaderRecompiler::DescriptorBinding& binding, std::uint32_t element, std::span<const Graphics::GuestMemorySnapshot> snapshots, std::vector<ImageUse>& uses) {
        const std::span<const std::uint32_t> words(binding.guestDescriptor.data() + static_cast<std::size_t>(element) * 8u, 8u);
        const bool written = element < binding.imageWritten.size() && binding.imageWritten[element];
        return imageView(words, binding.imageShapes.at(element), written, std::nullopt, false, snapshots, uses);
    }

    std::uint64_t imageView(std::span<const std::uint32_t> words, ShaderRecompiler::DescriptorImageShape shape, bool written, std::optional<Numeric> numeric, bool descriptorSwizzle, std::span<const Graphics::GuestMemorySnapshot> snapshots, std::vector<ImageUse>& uses, std::optional<std::uint32_t> storageMip = std::nullopt, bool forceSrgb = false) {
        const auto viewKind = ViewKindOf(shape);
        if (std::all_of(words.begin(), words.end(), [](std::uint32_t word) { return word == 0u; }) || Graphics::IsNullTextureResource(words)) return nullTexture(viewKind).gpuResourceID._impl;
        auto resource = Graphics::ArrayLayerWindow(Graphics::DecodeTextureResource(words), MaxTextureArrayLayers);
        if (const auto* format = Metal::FindFormat(resource.format); numeric && *numeric != Numeric::Float && format != nullptr && format->transform == Metal::TextureTransform::Repack101111) resource.format = RawPackedFormat;
        bindLap(6);
        const auto [found, info, layers] = surfaceFor(resource);
        bindLap(7);
        if ((viewKind == Metal::TextureKind::Tex3D) != (info.kind == Metal::TextureKind::Tex3D) || (viewKind == Metal::TextureKind::Tex2DMsaa) != (info.kind == Metal::TextureKind::Tex2DMsaa)) throw std::runtime_error("AGC graphics: Metal image dimension does not match the shader image type");
        auto& surface = *found;
        const auto bytes = Graphics::DescribeSurface(resource).guestBytes;
        const auto stamp = GuestMemory::TrackerGeneration();
        const auto address = resolve(resource.baseAddress, bytes, written, snapshots, &surface);
        bindLap(8);
        uses.push_back({&surface, resource, address, written, resolvedBy == "snapshot" ? 0u : stamp});
        Metal::ViewInfo view;
        view.kind = viewKind;
        view.changeKind = true;
        view.pixelFormat = numeric ? NumericView(surface.texture.pixelFormat, *numeric) : surface.texture.pixelFormat;
        if (forceSrgb && !Graphics::IsSrgbTextureFormat(resource.format) && !Graphics::IgnoresForcedDegamma(resource.format)) {
            view.pixelFormat = SrgbView(view.pixelFormat);
            if (view.pixelFormat == Metal::PixelFormat::Invalid) throw std::runtime_error("AGC graphics: a texture of guest format " + std::to_string(resource.format) + ", which is not sRGB and has no sRGB view, is sampled through a sampler that forces sRGB decoding, which is not implemented");
        }
        view.baseLevel = std::min(resource.baseLevel, info.mipLevels - 1u);
        view.levelCount = std::min(std::max(resource.lastLevel, view.baseLevel), info.mipLevels - 1u) - view.baseLevel + 1u;
        if (storageMip) {
            view.baseLevel = std::min(view.baseLevel + *storageMip, info.mipLevels - 1u);
            view.levelCount = 1;
        }
        if (viewKind == Metal::TextureKind::Tex3D || viewKind == Metal::TextureKind::Tex2DMsaa) {
            view.baseSlice = 0;
            view.sliceCount = 1;
        } else {
            view.baseSlice = std::min(resource.baseArray, layers - 1u);
            view.sliceCount = viewKind == Metal::TextureKind::Tex2D ? 1u : layers - view.baseSlice;
        }
        if (!written && descriptorSwizzle) view.swizzle = Metal::ViewSwizzle(resource.format, {resource.dstSelX, resource.dstSelY, resource.dstSelZ, resource.dstSelW});
        else if (!written) view.swizzle = Metal::ViewSwizzle(resource.format, {4, 5, 6, 7});
        if (Trace()) std::fprintf(stderr, "[metal] image view: format %u surface pixel %u view pixel %u numeric %d kind %u slices %u\n", static_cast<unsigned>(resource.format), static_cast<unsigned>(surface.texture.pixelFormat), static_cast<unsigned>(view.pixelFormat), numeric ? static_cast<int>(*numeric) : -1, static_cast<unsigned>(view.kind), view.sliceCount);
        const auto viewed = viewOf(surface, view).resourceId;
        bindLap(9);
        return viewed;
    }

    SurfaceRef surfaceFor(const Graphics::GuestTextureResource& resource) {
        const auto layers = resource.depthOrLastArray + 1u;
        auto info = Metal::DescribeTexture(resource);
        if (info.kind != Metal::TextureKind::Tex3D && info.kind != Metal::TextureKind::Tex2DMsaa) {
            info.kind = Metal::TextureKind::Tex2DArray;
            info.arrayLength = layers;
        }
        const auto* format = Metal::FindFormat(resource.format);
        info.shaderWrite = true;
        info.renderTarget = format != nullptr && !format->blockCompressed;
        info.label = "AnyPS5 guest texture";
        std::optional<std::array<std::uint32_t, 2>> scaledSize;
        if (const auto limit = OutputHeightLimit(); limit != 0u && info.renderTarget && info.kind == Metal::TextureKind::Tex2DArray && layers == 1u && info.mipLevels == 1u && info.samples == 1u && !scaleRefused.contains(resource.baseAddress)) {
            const auto known = scanoutSizes.find(resource.baseAddress);
            if (known != scanoutSizes.end() && known->second[0] == info.width && known->second[1] == info.height && info.height > limit) {
                scaledSize = std::array<std::uint32_t, 2>{std::max<std::uint32_t>(1u, static_cast<std::uint32_t>((static_cast<std::uint64_t>(info.width) * limit + info.height / 2u) / info.height)), limit};
            }
        }
        const SurfaceKey key{resource.baseAddress,
                             static_cast<std::uint64_t>(resource.format) | static_cast<std::uint64_t>(info.kind) << 32u | static_cast<std::uint64_t>(resource.tileMode) << 40u | (scaledSize ? 1ull << 62u : 0ull),
                             static_cast<std::uint64_t>(info.width) | static_cast<std::uint64_t>(info.height) << 32u,
                             static_cast<std::uint64_t>(layers) | static_cast<std::uint64_t>(info.mipLevels) << 32u,
                             static_cast<std::uint64_t>(resource.pipeBankXor) | static_cast<std::uint64_t>(info.samples) << 32u};
        auto found = surfaces.find(key);
        if (found == surfaces.end()) {
            std::string failure;
            auto createInfo = info;
            if (scaledSize) {
                createInfo.width = (*scaledSize)[0];
                createInfo.height = (*scaledSize)[1];
            }
            auto created = textureManager().Create(createInfo, &failure);
            if (!created) throw std::runtime_error("AGC graphics: Metal texture could not be created: " + failure);
            found = surfaces.emplace(key, CachedSurface{created, {}}).first;
            if (scaledSize) {
                found->second.scaled = true;
                found->second.scaleX = static_cast<float>((*scaledSize)[0]) / static_cast<float>(info.width);
                found->second.scaleY = static_cast<float>((*scaledSize)[1]) / static_cast<float>(info.height);
                std::fprintf(stderr, "[metal] output scaling: display buffer %llx rendered at %ux%u instead of %ux%u\n", static_cast<unsigned long long>(resource.baseAddress), (*scaledSize)[0], (*scaledSize)[1], info.width, info.height);
            }
        }
        return {&found->second, info, layers};
    }

    Metal::TextureHandle viewOf(CachedSurface& surface, const Metal::ViewInfo& view) {
        const ViewKey viewKey{static_cast<std::uint32_t>(view.kind), static_cast<std::uint32_t>(view.pixelFormat), view.baseLevel, view.levelCount, view.baseSlice, view.sliceCount,
                              static_cast<std::uint32_t>(view.swizzle[0]) | static_cast<std::uint32_t>(view.swizzle[1]) << 8u | static_cast<std::uint32_t>(view.swizzle[2]) << 16u | static_cast<std::uint32_t>(view.swizzle[3]) << 24u};
        auto existing = surface.views.find(viewKey);
        if (existing == surface.views.end()) {
            auto created = textureManager().View(surface.texture, view);
            if (!created) throw std::runtime_error("AGC graphics: Metal texture view could not be created");
            existing = surface.views.emplace(viewKey, created).first;
        }
        return existing->second;
    }

    bool uploadCurrent(const ImageUse& use) const {
        static const bool everyBuffer = std::getenv("APS5_METAL_UPLOAD_EVERY_CB") != nullptr;
        const auto& surface = *use.surface;
        if (everyBuffer || use.written || surface.uploadStamp == 0) return false;
        const auto base = use.resource.baseAddress;
        const auto bytes = Graphics::DescribeSurface(use.resource).guestBytes;
        if (surface.uploadBase != base || surface.uploadBytes != bytes) return false;
        if (!GuestMemory::Watched(base, bytes) || gpuWrittenSince(base, bytes, surface.uploadSeq)) return false;
        return GuestMemory::UnchangedSinceCollected(base, bytes, surface.uploadStamp);
    }

    bool needsUpload(const std::vector<ImageUse>& uses) const {
        bool needed = false;
        for (const auto& use : uses) {
            auto& surface = *use.surface;
            if (surface.dirty || surface.scaled || surface.validEpoch == epoch) continue;
            if (uploadCurrent(use)) {
                surface.validEpoch = epoch;
                continue;
            }
            needed = true;
        }
        return needed;
    }

    void encodeUploads(id<MTL4ComputeCommandEncoder> compute, const std::vector<ImageUse>& uses) {
        for (const auto& use : uses) {
            auto& surface = *use.surface;
            if (surface.dirty || surface.scaled || surface.validEpoch == epoch) continue;
            surface.validEpoch = epoch;
            if (uploadCurrent(use)) continue;
            if (Trace()) std::fprintf(stderr, "[metal] upload: guest %016llx device %016llx, %ux%u, tile %u, format %u\n", static_cast<unsigned long long>(use.resource.baseAddress), static_cast<unsigned long long>(use.address), use.resource.width, use.resource.height, static_cast<unsigned>(use.resource.tileMode), use.resource.format);
            textures->EncodeUpload((__bridge void*)compute, surface.texture, use.resource, use.address, textures->DefaultUploadPath());
            ++cbUploads;
            cbMovedBytes += Graphics::DescribeSurface(use.resource).guestBytes;
            surface.uploadSeq = gpuWriteSeq;
            surface.uploadStamp = use.written ? 0u : use.stamp;
            surface.uploadBase = use.resource.baseAddress;
            surface.uploadBytes = Graphics::DescribeSurface(use.resource).guestBytes;
        }
    }

    std::uint64_t sampler(const ShaderRecompiler::DescriptorBinding& binding, std::uint32_t element, bool point, const std::array<std::uint32_t, 4>* override = nullptr, bool degammaPaired = false) {
        const std::span<const std::uint32_t> words = override != nullptr ? std::span<const std::uint32_t>(*override) : std::span<const std::uint32_t>(binding.guestDescriptor.data() + static_cast<std::size_t>(element) * 4u, 4u);
        const bool unnormalized = element < binding.samplerUnnormalized.size() && binding.samplerUnnormalized[element];
        const bool integerBorder = element < binding.samplerIntegerBorder.size() && binding.samplerIntegerBorder[element];
        const bool compare = element < binding.samplerDepthCompare.size() && binding.samplerDepthCompare[element];
        const SamplerKey key{words[0], words[1], words[2], words[3], (unnormalized ? 1u : 0u) | (integerBorder ? 2u : 0u) | (point ? 4u : 0u) | (compare ? 8u : 0u) | (degammaPaired ? 16u : 0u)};
        if (const auto found = samplers.find(key); found != samplers.end()) return found->second.gpuResourceID._impl;
        const auto decoded = Graphics::DecodeSamplerResource(words, unnormalized, degammaPaired, integerBorder);
        MTLSamplerDescriptor* descriptor = [MTLSamplerDescriptor new];
        descriptor.minFilter = NativeFilter(decoded.minFilter);
        descriptor.magFilter = decoded.unnormalizedCoordinates ? descriptor.minFilter : NativeFilter(decoded.magFilter);
        descriptor.mipFilter = decoded.unnormalizedCoordinates ? MTLSamplerMipFilterNotMipmapped : decoded.mipmapMode == VK_SAMPLER_MIPMAP_MODE_LINEAR ? MTLSamplerMipFilterLinear : MTLSamplerMipFilterNearest;
        descriptor.sAddressMode = NativeAddress(decoded.addressModeU, decoded.unnormalizedCoordinates);
        descriptor.tAddressMode = NativeAddress(decoded.addressModeV, decoded.unnormalizedCoordinates);
        descriptor.rAddressMode = NativeAddress(decoded.addressModeW, decoded.unnormalizedCoordinates);
        descriptor.borderColor = NativeBorder(decoded.borderColor);
        descriptor.normalizedCoordinates = !decoded.unnormalizedCoordinates;
        descriptor.maxAnisotropy = decoded.anisotropyEnable && !decoded.unnormalizedCoordinates ? static_cast<NSUInteger>(std::clamp(decoded.maxAnisotropy, 1.0f, 16.0f)) : 1u;
        if (!decoded.unnormalizedCoordinates) {
            descriptor.lodMinClamp = std::max(decoded.minLod, 0.0f);
            descriptor.lodMaxClamp = std::max(decoded.maxLod, descriptor.lodMinClamp);
        }
        if (descriptor.minFilter == MTLSamplerMinMagFilterNearest && descriptor.magFilter == MTLSamplerMinMagFilterNearest) descriptor.maxAnisotropy = 1;
        if (point) {
            descriptor.minFilter = MTLSamplerMinMagFilterNearest;
            descriptor.magFilter = MTLSamplerMinMagFilterNearest;
            if (descriptor.mipFilter == MTLSamplerMipFilterLinear) descriptor.mipFilter = MTLSamplerMipFilterNearest;
            descriptor.maxAnisotropy = 1;
        }
        if (compare) descriptor.compareFunction = static_cast<MTLCompareFunction>(decoded.compareOp);
        descriptor.supportArgumentBuffers = YES;
        descriptor.label = @"AnyPS5 guest sampler";
        id<MTLSamplerState> state = [native newSamplerStateWithDescriptor:descriptor];
        if (state == nil) throw std::runtime_error("AGC graphics: Metal sampler state could not be created");
        if (Trace()) std::fprintf(stderr, "[metal] sampler state: min %d mag %d mip %d point %d unnormalized %d aniso %d lod %.2f..%.2f\n", static_cast<int>(descriptor.minFilter), static_cast<int>(descriptor.magFilter), static_cast<int>(descriptor.mipFilter), point ? 1 : 0, unnormalized ? 1 : 0, static_cast<int>(descriptor.maxAnisotropy), descriptor.lodMinClamp, descriptor.lodMaxClamp);
        samplers.emplace(key, state);
        return state.gpuResourceID._impl;
    }

    void bindStage(const ShaderRecompiler::RecompileResult& shader, std::span<const Graphics::GuestMemorySnapshot> snapshots, std::array<std::uint64_t, ArgumentSlots>& slots, std::vector<ImageUse>& uses, const Graphics::State::DepthRemap* remap = nullptr, const std::array<std::uint32_t, ShaderRecompiler::MeshDrawPushBytes / 4>* meshDraw = nullptr, const std::array<float, ShaderRecompiler::TessellationLevelPushBytes / 4>* levels = nullptr) {
        if (cpuProfileEnabled()) bindPhaseAt = std::chrono::steady_clock::now();
        if (levels != nullptr) {
            std::vector<std::byte> block(std::max<std::size_t>(shader.pushConstants.size(), ShaderRecompiler::TessellationLevelPushOffsetBytes + ShaderRecompiler::TessellationLevelPushBytes), std::byte{0});
            std::memcpy(block.data(), shader.pushConstants.data(), std::min<std::size_t>(shader.pushConstants.size(), ShaderRecompiler::TessellationLevelPushOffsetBytes));
            std::memcpy(block.data() + ShaderRecompiler::TessellationLevelPushOffsetBytes, levels->data(), ShaderRecompiler::TessellationLevelPushBytes);
            slots[SlotIndex(BufferSlot::PushConstants)] = uploadBytes(block.data(), block.size(), ShaderRecompiler::MetalAbi::PushConstantBytes);
        } else if (meshDraw != nullptr) {
            std::vector<std::byte> block(std::max<std::size_t>(shader.pushConstants.size(), ShaderRecompiler::MeshDrawPushOffsetBytes + ShaderRecompiler::MeshDrawPushBytes), std::byte{0});
            std::memcpy(block.data(), shader.pushConstants.data(), shader.pushConstants.size());
            std::memcpy(block.data() + ShaderRecompiler::MeshDrawPushOffsetBytes, meshDraw->data(), ShaderRecompiler::MeshDrawPushBytes);
            slots[SlotIndex(BufferSlot::PushConstants)] = uploadBytes(block.data(), block.size(), ShaderRecompiler::MetalAbi::PushConstantBytes);
        } else if (remap != nullptr && remap->mode != 0u && shader.readsDepthRemapPush) {
            std::vector<std::byte> block(std::max<std::size_t>(shader.pushConstants.size(), ShaderRecompiler::DepthRemapPushOffsetBytes + ShaderRecompiler::DepthRemapPushBytes), std::byte{0});
            std::memcpy(block.data(), shader.pushConstants.data(), shader.pushConstants.size());
            const std::array<float, ShaderRecompiler::DepthRemapPushBytes / 4> words{remap->scale, remap->offset};
            std::memcpy(block.data() + ShaderRecompiler::DepthRemapPushOffsetBytes, words.data(), sizeof(words));
            slots[SlotIndex(BufferSlot::PushConstants)] = uploadBytes(block.data(), block.size(), ShaderRecompiler::MetalAbi::PushConstantBytes);
        } else {
            slots[SlotIndex(BufferSlot::PushConstants)] = uploadBytes(shader.pushConstants.data(), shader.pushConstants.size(), ShaderRecompiler::MetalAbi::PushConstantBytes);
        }
        slots[SlotIndex(BufferSlot::FaultBuffer)] = fault.gpuAddress;
        std::vector<std::pair<std::uint32_t, std::uint64_t>> imageEntries;
        std::uint32_t pointSamplers = 0;
        std::optional<std::uint32_t> tableElements;
        std::vector<std::uint32_t> map;
        std::uint32_t otherSamplers = 0;
        std::uint32_t integerSamplers = 0;
        std::uint32_t singleLevelSamplers = 0;
        std::uint32_t mipmappedSamplers = 0;
        for (const auto& binding : shader.bindings) {
            const auto use = SamplerUseOf(binding);
            pointSamplers |= use.integer;
            integerSamplers |= use.integer;
            otherSamplers |= use.other;
            singleLevelSamplers |= use.singleLevel;
            mipmappedSamplers |= use.mipmapped;
        }
        pointSamplers &= ~otherSamplers;
        forcingSamplers = 0;
        for (const auto& binding : shader.bindings) {
            if (binding.role != ShaderRecompiler::DescriptorRole::GuestSamplers) continue;
            for (std::uint32_t element = 0; element < std::min(binding.count, 32u); ++element) {
                if (binding.guestDescriptor.size() > static_cast<std::size_t>(element) * 4u && ((binding.guestDescriptor[element * 4u] >> 20u) & 1u) != 0u) forcingSamplers |= 1u << element;
            }
        }
        bindLap(0);
        for (const auto& binding : shader.bindings) {
            switch (binding.role) {
            case ShaderRecompiler::DescriptorRole::ShaderData:
                slots[SlotIndex(BufferSlot::ShaderData)] = uploadBytes(binding.guestDescriptor.data(), binding.guestDescriptor.size() * sizeof(std::uint32_t));
                bindLap(1);
                break;
            case ShaderRecompiler::DescriptorRole::FlattenedSrt:
                slots[SlotIndex(BufferSlot::FlattenedSrt)] = uploadBytes(binding.guestDescriptor.data(), binding.guestDescriptor.size() * sizeof(std::uint32_t));
                bindLap(1);
                break;
            case ShaderRecompiler::DescriptorRole::GuestBuffers: {
                if (binding.guestDescriptor.size() != static_cast<std::size_t>(binding.count) * 4u) throw std::runtime_error("AGC graphics: guest buffer descriptor must contain four DWORDs per element");
                std::vector<ShaderRecompiler::MetalAbi::GuestBufferEntry> entries(std::max<std::uint32_t>(binding.count, 1u), {0, 0, 0});
                std::array<std::pair<std::uint64_t, std::uint64_t>, 16> ranges;
                std::size_t rangeCount = 0;
                for (std::uint32_t element = 0; element < binding.count && binding.count <= ranges.size(); ++element) {
                    const ShaderRecompiler::ShaderBufferResource descriptor{{binding.guestDescriptor[element * 4u], binding.guestDescriptor[element * 4u + 1u], binding.guestDescriptor[element * 4u + 2u], binding.guestDescriptor[element * 4u + 3u]}};
                    const auto bytes = std::min<std::uint64_t>(descriptor.GetSize(), 0xffffffffull);
                    if (descriptor.Base48() != 0 && bytes != 0) ranges[rangeCount++] = {descriptor.Base48(), bytes};
                }
                importOverlapping(ranges.data(), rangeCount);
                for (std::uint32_t element = 0; element < binding.count; ++element) {
                    const ShaderRecompiler::ShaderBufferResource descriptor{{binding.guestDescriptor[element * 4u], binding.guestDescriptor[element * 4u + 1u], binding.guestDescriptor[element * 4u + 2u], binding.guestDescriptor[element * 4u + 3u]}};
                    const auto base = descriptor.Base48();
                    const auto bytes = std::min<std::uint64_t>(descriptor.GetSize(), 0xffffffffull);
                    if (base == 0 || bytes == 0) continue;
                    const bool written = element >= binding.bufferWritten.size() || binding.bufferWritten[element];
                    entries[element] = {resolve(base, bytes, written, snapshots), static_cast<std::uint32_t>(bytes), 0};
                    if (Trace()) std::fprintf(stderr, "[metal] buffer %u.%u: 0x%llx+0x%llx %s through %s\n", binding.binding, element, static_cast<unsigned long long>(base), static_cast<unsigned long long>(bytes), written ? "written" : "read", resolvedBy);
                }
                slots[SlotIndex(BufferSlot::GuestBuffers)] = uploadBytes(entries.data(), entries.size() * sizeof(entries[0]));
                bindLap(1);
                break;
            }
            case ShaderRecompiler::DescriptorRole::GuestImages: {
                if (binding.guestDescriptor.size() != static_cast<std::size_t>(binding.count) * 8u) throw std::runtime_error("AGC graphics: guest image descriptor must contain eight DWORDs per element");
                for (std::uint32_t element = 0; element < binding.count; ++element) {
                    const auto index = ShaderRecompiler::MetalAbi::GuestImageIndex(binding.binding % static_cast<std::uint32_t>(ShaderRecompiler::RuntimeAbi::Binding::Count), element);
                    if (Trace()) std::fprintf(stderr, "[metal] image binding %u element %u -> table index 0x%x\n", binding.binding, element, index);
                    imageEntries.emplace_back(index, image(binding, element, snapshots, uses));
                }
                bindLap(2);
                break;
            }
            case ShaderRecompiler::DescriptorRole::GuestSamplers: {
                if (binding.guestDescriptor.size() != static_cast<std::size_t>(binding.count) * 4u) throw std::runtime_error("AGC graphics: guest sampler descriptor must contain four DWORDs per element");
                std::vector<ShaderRecompiler::MetalAbi::ResourceIdEntry> entries(std::max<std::uint32_t>(binding.count, 1u), {0});
                for (std::uint32_t element = 0; element < binding.count; ++element) {
                    const bool point = element < 32u && ((pointSamplers >> element) & 1u) != 0u;
                    std::optional<std::array<std::uint32_t, 4>> words;
                    if (element < 32u) words = Graphics::SingleLevelSamplerWords(std::span<const std::uint32_t, 4>(binding.guestDescriptor.data() + static_cast<std::size_t>(element) * 4u, 4u), ((singleLevelSamplers >> element) & 1u) != 0u, ((mipmappedSamplers >> element) & 1u) != 0u);
                    entries[element].resourceId = sampler(binding, element, point, words ? &*words : nullptr, true);
                    if (Trace()) std::fprintf(stderr, "[metal] sampler %u.%u: point %u, words %08x %08x %08x %08x, integer mask %x, other mask %x\n", binding.binding, element, point ? 1u : 0u, binding.guestDescriptor[element * 4u], binding.guestDescriptor[element * 4u + 1u], binding.guestDescriptor[element * 4u + 2u], binding.guestDescriptor[element * 4u + 3u], integerSamplers, otherSamplers);
                }
                slots[SlotIndex(BufferSlot::GuestSamplers)] = uploadBytes(entries.data(), entries.size() * sizeof(entries[0]));
                bindLap(3);
                break;
            }
            case ShaderRecompiler::DescriptorRole::ImageTable:
            case ShaderRecompiler::DescriptorRole::ImageStorageTable: {
                if (binding.guestDescriptor.size() != static_cast<std::size_t>(binding.count) * 8u || binding.imageShapes.size() != binding.count) throw std::runtime_error("AGC graphics: image table binding is malformed");
                if (tableElements && *tableElements != binding.count) throw std::runtime_error("AGC graphics: a stage's image tables disagree on their elements");
                tableElements = binding.count;
                std::vector<ShaderRecompiler::MetalAbi::ResourceIdEntry> entries(std::max<std::uint32_t>(binding.count, 1u), {0});
                for (std::uint32_t element = 0; element < binding.count; ++element) entries[element].resourceId = tableImage(binding, element, snapshots, uses);
                const auto role = binding.role == ShaderRecompiler::DescriptorRole::ImageTable ? BufferSlot::ImageTable : BufferSlot::ImageStorageTable;
                slots[SlotIndex(role)] = uploadBytes(entries.data(), entries.size() * sizeof(entries[0]));
                bindLap(4);
                break;
            }
            case ShaderRecompiler::DescriptorRole::SamplerTable: {
                if (binding.guestDescriptor.size() != static_cast<std::size_t>(binding.count) * 4u || binding.samplerDepthCompare.size() != binding.count || binding.count % ShaderRecompiler::ImageTableAbi::SamplerEntryElements != 0u) throw std::runtime_error("AGC graphics: sampler table binding is malformed");
                std::vector<ShaderRecompiler::MetalAbi::ResourceIdEntry> entries(std::max<std::uint32_t>(binding.count, 1u), {0});
                for (std::uint32_t element = 0; element < binding.count; ++element) entries[element].resourceId = sampler(binding, element, false);
                slots[SlotIndex(BufferSlot::SamplerTable)] = uploadBytes(entries.data(), entries.size() * sizeof(entries[0]));
                bindLap(4);
                break;
            }
            case ShaderRecompiler::DescriptorRole::ImageTableMap: {
                namespace TableAbi = ShaderRecompiler::ImageTableAbi;
                if (binding.count != 1 || binding.guestDescriptor.size() < TableAbi::HeaderWords || binding.guestDescriptor[TableAbi::HeaderVersion] != TableAbi::Version) throw std::runtime_error("AGC graphics: image table map binding is malformed");
                map = binding.guestDescriptor;
                map[TableAbi::HeaderElementBase] = 0;
                break;
            }
            case ShaderRecompiler::DescriptorRole::Gds:
                if (binding.count != 1 || !binding.guestDescriptor.empty()) throw std::runtime_error("AGC graphics: invalid GDS descriptor contract");
                if (!gdsStageOpen) {
                    if (gdsInFlight) {
                        drain(lastSerial);
                        gdsInFlight = false;
                    }
                    gdsStage = device->NewSharedBuffer(Pm4::GdsBytes, "AnyPS5 GDS");
                    if (!gdsStage) throw std::runtime_error("AGC graphics: Metal GDS buffer could not be allocated");
                    std::memcpy(gdsStage.contents, reinterpret_cast<const void*>(Pm4::GdsAddress()), Pm4::GdsBytes);
                    staged.push_back(gdsStage);
                    writeBacks.push_back({reinterpret_cast<void*>(Pm4::GdsAddress()), gdsStage.contents, Pm4::GdsBytes});
                    noteWrite(Pm4::GdsAddress(), Pm4::GdsBytes);
                    gdsStageOpen = true;
                    gdsInFlight = true;
                }
                resolvedBy = "staged";
                slots[SlotIndex(BufferSlot::Gds)] = gdsStage.gpuAddress;
                if (Trace()) std::fprintf(stderr, "[metal] gds 0x%llx+0x%zx through %s -> 0x%llx\n", static_cast<unsigned long long>(Pm4::GdsAddress()), Pm4::GdsBytes, resolvedBy, static_cast<unsigned long long>(slots[SlotIndex(BufferSlot::Gds)]));
                bindLap(1);
                break;
            case ShaderRecompiler::DescriptorRole::BdaPagetable:
                break;
            case ShaderRecompiler::DescriptorRole::FaultBuffer:
                break;
            default:
                throw std::runtime_error("AGC graphics: Metal does not bind descriptor role " + std::to_string(static_cast<int>(binding.role)) + " yet");
            }
        }
        if (!map.empty()) {
            if (map[ShaderRecompiler::ImageTableAbi::HeaderElementCount] != tableElements.value_or(0u)) throw std::runtime_error("AGC graphics: image table map disagrees with its image binding");
            slots[SlotIndex(BufferSlot::ImageTableMap)] = uploadBytes(map.data(), map.size() * sizeof(map[0]));
        } else if (tableElements) {
            throw std::runtime_error("AGC graphics: an image table stage has no map");
        }
        if (!imageEntries.empty()) {
            const auto [lowest, highest] = std::minmax_element(imageEntries.begin(), imageEntries.end());
            const auto first = lowest->first;
            std::vector<ShaderRecompiler::MetalAbi::ResourceIdEntry> entries(highest->first - first + 1u, {0});
            for (const auto& [index, resourceId] : imageEntries) entries[index - first].resourceId = resourceId;
            slots[SlotIndex(BufferSlot::GuestImages)] = uploadBytes(entries.data(), entries.size() * sizeof(entries[0])) - static_cast<std::uint64_t>(first) * sizeof(entries[0]);
        }
        if (shader.bdaAbiVersion != 0) slots[SlotIndex(BufferSlot::BdaPagetable)] = bdaTable(snapshots);
        bindLap(5);
    }

    struct DepthSlice {
        DepthSurface* depth;
        std::uint32_t layer;
    };

    std::vector<DepthSlice> layeredDepthSlices(const ImageUse& use) {
        std::vector<DepthSlice> slices;
        const auto& resource = use.resource;
        if (!use.written || use.surface == nullptr || resource.dimension != Graphics::TextureDimension::k2DArray || resource.depthOrLastArray == 0u || resource.width == 0u || resource.height == 0u) return slices;
        id<MTLTexture> storage = (__bridge id<MTLTexture>)use.surface->texture.texture;
        if (storage == nil || storage.pixelFormat != MTLPixelFormatR32Float || storage.textureType != MTLTextureType2DArray) return slices;
        const auto pitch = Graphics::DescribeSurface(resource).GuestLayerOffset(1);
        if (pitch == 0u) return slices;
        const auto extent = static_cast<std::uint64_t>(resource.width) | static_cast<std::uint64_t>(resource.height) << 32u;
        for (std::uint32_t layer = resource.baseArray; layer <= resource.depthOrLastArray && layer < storage.arrayLength; ++layer) {
            const auto address = resource.baseAddress + static_cast<std::uint64_t>(layer) * pitch;
            for (auto& [key, depth] : depthSurfaces) {
                if (key[0] != address || key[1] != extent || !depth.initialized || depth.texture.sampleCount != 1) continue;
                slices.push_back({&depth, layer});
                break;
            }
        }
        return slices;
    }

    void encodeLayeredDepthCopies(id<MTL4ComputeCommandEncoder> compute, id<MTLTexture> storage, const std::vector<DepthSlice>& slices, bool toStorage) {
        if (slices.empty()) return;
        std::vector<Upload> scratch;
        scratch.reserve(slices.size());
        [compute barrierAfterEncoderStages:MTLStageDispatch | MTLStageBlit beforeEncoderStages:MTLStageBlit visibilityOptions:MTL4VisibilityOptionDevice];
        for (const auto& slice : slices) {
            const auto width = static_cast<std::uint32_t>(slice.depth->texture.width);
            const auto height = static_cast<std::uint32_t>(slice.depth->texture.height);
            const auto pitch = width * 4u;
            const auto bytes = static_cast<std::uint64_t>(pitch) * height;
            const bool combined = slice.depth->texture.pixelFormat != MTLPixelFormatDepth32Float;
            scratch.push_back(upload(bytes));
            const auto& buffer = scratch.back();
            if (toStorage) [compute copyFromTexture:slice.depth->texture sourceSlice:0 sourceLevel:0 sourceOrigin:MTLOriginMake(0, 0, 0) sourceSize:MTLSizeMake(width, height, 1) toBuffer:(__bridge id<MTLBuffer>)buffer.buffer destinationOffset:buffer.offset destinationBytesPerRow:pitch destinationBytesPerImage:bytes options:combined ? MTLBlitOptionDepthFromDepthStencil : MTLBlitOptionNone];
            else [compute copyFromTexture:storage sourceSlice:slice.layer sourceLevel:0 sourceOrigin:MTLOriginMake(0, 0, 0) sourceSize:MTLSizeMake(width, height, 1) toBuffer:(__bridge id<MTLBuffer>)buffer.buffer destinationOffset:buffer.offset destinationBytesPerRow:pitch destinationBytesPerImage:bytes options:MTLBlitOptionNone];
        }
        [compute barrierAfterEncoderStages:MTLStageBlit beforeEncoderStages:MTLStageBlit visibilityOptions:MTL4VisibilityOptionDevice];
        for (std::size_t index = 0; index < slices.size(); ++index) {
            const auto& slice = slices[index];
            const auto& buffer = scratch[index];
            const auto width = static_cast<std::uint32_t>(slice.depth->texture.width);
            const auto height = static_cast<std::uint32_t>(slice.depth->texture.height);
            const auto pitch = width * 4u;
            const auto bytes = static_cast<std::uint64_t>(pitch) * height;
            const bool combined = slice.depth->texture.pixelFormat != MTLPixelFormatDepth32Float;
            if (toStorage) [compute copyFromBuffer:(__bridge id<MTLBuffer>)buffer.buffer sourceOffset:buffer.offset sourceBytesPerRow:pitch sourceBytesPerImage:bytes sourceSize:MTLSizeMake(width, height, 1) toTexture:storage destinationSlice:slice.layer destinationLevel:0 destinationOrigin:MTLOriginMake(0, 0, 0)];
            else [compute copyFromBuffer:(__bridge id<MTLBuffer>)buffer.buffer sourceOffset:buffer.offset sourceBytesPerRow:pitch sourceBytesPerImage:bytes sourceSize:MTLSizeMake(width, height, 1) toTexture:slice.depth->texture destinationSlice:0 destinationLevel:0 destinationOrigin:MTLOriginMake(0, 0, 0) options:combined ? MTLBlitOptionDepthFromDepthStencil : MTLBlitOptionNone];
        }
        [compute barrierAfterEncoderStages:MTLStageBlit beforeEncoderStages:MTLStageDispatch | MTLStageBlit visibilityOptions:MTL4VisibilityOptionDevice];
        if (Trace()) std::fprintf(stderr, "[metal] layered depth storage: %zu slices %s\n", slices.size(), toStorage ? "copied into the storage view" : "copied back into the depth surfaces");
        if (toStorage) return;
        for (const auto& slice : slices) {
            auto& depth = *slice.depth;
            if (depth.address == 0u || depth.guestBytes == 0u || depth.dirty) continue;
            depth.dirty = true;
            dirtyDepths.push_back(&depth);
        }
    }

    void dispatch(const ShaderRecompiler::RecompileResult& shader, std::uint32_t x, std::uint32_t y, std::uint32_t z, std::span<const Graphics::GuestMemorySnapshot> snapshots) {
        if (shader.backend != ShaderRecompiler::ShaderBackendKind::Msl) throw std::runtime_error("AGC graphics: the Metal backend dispatches only MSL results");
        if (shader.msl.empty()) throw std::runtime_error("AGC graphics: the MSL result has no source");
        if (x == 0 || y == 0 || z == 0) return;
        const std::uint64_t ldsBytes = static_cast<std::uint64_t>(shader.workgroupMemoryDwords) * sizeof(std::uint32_t) * x * y * z;
        const auto threads = shader.hostThreadgroup;
        if (threads[0] == 0 || threads[1] == 0 || threads[2] == 0) throw std::runtime_error("AGC graphics: the MSL result has no threadgroup size");
        const bool split = x > groupLimit[0] || y > groupLimit[1] || z > groupLimit[2];
        if (split && shader.workgroupMemoryDwords != 0) throw std::runtime_error("AGC graphics: Metal dispatch exceeds the threadgroup count limit and a split aliases the device-memory LDS slots");
        if (shader.workgroupMemoryDwords != 0 && (ldsBytes / sizeof(std::uint32_t) / shader.workgroupMemoryDwords != static_cast<std::uint64_t>(x) * y * z || ldsBytes > device->Limits().maxBufferBytes)) throw std::runtime_error("AGC graphics: Metal dispatch needs more device-memory LDS than one buffer holds");
        id<MTLComputePipelineState> state = pipeline(shader);
        std::map<std::array<std::uint32_t, 3>, id<MTLComputePipelineState>> chunkPipelines;
        if (split) {
            for (std::uint32_t zBase = 0; zBase < z; zBase += groupLimit[2]) {
                for (std::uint32_t yBase = 0; yBase < y; yBase += groupLimit[1]) {
                    for (std::uint32_t xBase = 0; xBase < x; xBase += groupLimit[0]) chunkPipelines.emplace(std::array<std::uint32_t, 3>{xBase, yBase, zBase}, pipeline(shader, {xBase, yBase, zBase}));
                }
            }
        }
        @autoreleasepool {
            std::lock_guard lock(mutex);
            const EncodingScope encoding;
            registry->Refresh();
            writebackDirty();
            begin();
            std::array<std::uint64_t, ArgumentSlots> slots{};
            std::vector<ImageUse> uses;
            bindStage(shader, snapshots, slots, uses);
            for (const auto& use : uses) {
                if (!use.written) continue;
                for (const auto& [key, depth] : depthSurfaces) {
                    if (key[0] != use.resource.baseAddress) continue;
                    if (depth.texture.sampleCount > 1) throw std::runtime_error("AGC graphics: storage image access to a multisampled depth surface is not implemented on Metal");
                    const auto views = std::count_if(uses.begin(), uses.end(), [&](const ImageUse& other) { return other.written && other.surface != use.surface && other.resource.baseAddress == use.resource.baseAddress; });
                    if (views != 0) throw std::runtime_error("AGC graphics: storage image writes to depth surface 0x" + std::to_string(key[0]) + " through a view that another view of the plane replaced are not implemented on Metal");
                }
            }
            writebackDirty();
            std::uint64_t ldsAddress = 0;
            if (shader.workgroupMemoryDwords != 0) {
                if (!ldsStageOpen || ldsStage.bytes < ldsBytes) {
                    ldsStage = device->NewPrivateBuffer(ldsBytes, "AnyPS5 workgroup memory");
                    if (!ldsStage) throw std::runtime_error("AGC graphics: Metal workgroup memory buffer could not be allocated");
                    ldsStageOpen = true;
                    staged.push_back(ldsStage);
                }
                ldsAddress = ldsStage.gpuAddress;
            }
            auto compute = computeEncoder();
            if (encodedDispatches != 0) [compute barrierAfterEncoderStages:MTLStageDispatch | MTLStageBlit beforeEncoderStages:MTLStageDispatch | MTLStageBlit visibilityOptions:MTL4VisibilityOptionDevice];
            if (needsUpload(uses)) {
                encodeUploads(compute, uses);
                [compute barrierAfterEncoderStages:MTLStageDispatch | MTLStageBlit beforeEncoderStages:MTLStageDispatch visibilityOptions:MTL4VisibilityOptionDevice];
            }
            std::vector<std::pair<const ImageUse*, std::vector<DepthSlice>>> layered;
            for (const auto& use : uses) {
                auto slices = layeredDepthSlices(use);
                if (slices.empty() || std::any_of(layered.begin(), layered.end(), [&](const auto& entry) { return entry.first->surface == use.surface; })) continue;
                layered.emplace_back(&use, std::move(slices));
            }
            for (const auto& [use, slices] : layered) encodeLayeredDepthCopies(compute, (__bridge id<MTLTexture>)use->surface->texture.texture, slices, true);
            for (std::uint32_t slot = 0; slot < ArgumentSlots; ++slot) {
                if (slots[slot] != 0) [table setAddress:slots[slot] atIndex:slot];
            }
            if (ldsAddress != 0) [table setAddress:ldsAddress atIndex:ShaderRecompiler::MetalAbi::WorkgroupMemorySlot];
            [compute setArgumentTable:table];
            if (!split) {
                [compute setComputePipelineState:state];
                [compute dispatchThreadgroups:MTLSizeMake(x, y, z) threadsPerThreadgroup:MTLSizeMake(threads[0], threads[1], threads[2])];
            } else {
                bool firstChunk = true;
                for (std::uint32_t zBase = 0; zBase < z; zBase += groupLimit[2]) {
                    for (std::uint32_t yBase = 0; yBase < y; yBase += groupLimit[1]) {
                        for (std::uint32_t xBase = 0; xBase < x; xBase += groupLimit[0]) {
                            if (!firstChunk) [compute barrierAfterEncoderStages:MTLStageDispatch beforeEncoderStages:MTLStageDispatch visibilityOptions:MTL4VisibilityOptionDevice];
                            firstChunk = false;
                            [compute setComputePipelineState:chunkPipelines.at({xBase, yBase, zBase})];
                            [compute dispatchThreadgroups:MTLSizeMake(std::min(groupLimit[0], x - xBase), std::min(groupLimit[1], y - yBase), std::min(groupLimit[2], z - zBase)) threadsPerThreadgroup:MTLSizeMake(threads[0], threads[1], threads[2])];
                        }
                    }
                }
            }
            if (Trace()) std::fprintf(stderr, "[metal] dispatch %016llx%016llx: %ux%ux%u groups of %ux%ux%u, %zu snapshots\n", static_cast<unsigned long long>(shader.Identity().high), static_cast<unsigned long long>(shader.Identity().low), x, y, z, threads[0], threads[1], threads[2], snapshots.size());
            if (std::any_of(uses.begin(), uses.end(), [](const ImageUse& use) { return use.written; })) {
                [compute barrierAfterEncoderStages:MTLStageDispatch beforeEncoderStages:MTLStageDispatch visibilityOptions:MTL4VisibilityOptionDevice];
                std::vector<const CachedSurface*> stored;
                for (const auto& use : uses) {
                    if (!use.written || std::find(stored.begin(), stored.end(), use.surface) != stored.end()) continue;
                    stored.push_back(use.surface);
                    if (use.surface->scaled) {
                        if (!scaleRefused[use.resource.baseAddress]) std::fprintf(stderr, "[metal] output scaling disabled for %llx: a compute shader writes the display buffer\n", static_cast<unsigned long long>(use.resource.baseAddress));
                        scaleRefused[use.resource.baseAddress] = true;
                        continue;
                    }
                    std::vector<std::uint32_t> covered;
                    for (const auto& [layeredUse, slices] : layered) {
                        if (layeredUse->surface == use.surface) for (const auto& slice : slices) covered.push_back(slice.layer);
                    }
                    textures->EncodeWriteback((__bridge void*)compute, use.surface->texture, use.resource, use.address, covered);
                }
                for (const auto& [use, slices] : layered) encodeLayeredDepthCopies(compute, (__bridge id<MTLTexture>)use->surface->texture.texture, slices, false);
            }
            ++epoch;
            ++encodedDispatches;
            ++cbDispatches;
            ++recordedSinceSubmit;
            dispatches.fetch_add(1, std::memory_order_relaxed);
        }
    }

    Metal::PipelineCache& pipelineCache() {
        if (renderPipelines != nullptr) return *renderPipelines;
        std::string failure;
        renderPipelines = Metal::PipelineCache::Create(*device, *compiler, &failure);
        if (renderPipelines == nullptr) throw std::runtime_error("AGC graphics: Metal pipeline cache could not be created: " + failure);
        return *renderPipelines;
    }

    const StageSource& stageSource(const ShaderRecompiler::RecompileResult& shader) {
        if (shader.backend != ShaderRecompiler::ShaderBackendKind::Msl || shader.msl.empty()) throw std::runtime_error("AGC graphics: Metal draws need MSL stage results");
        const auto identity = shader.Identity();
        if (const auto found = stageSources.find(identity); found != stageSources.end()) return found->second;
        StageSource entry;
        entry.source = std::make_shared<const std::string>(shader.msl.Source());
        static const bool dump = std::getenv("APS5_METAL_DUMP_MSL") != nullptr;
        if (dump) std::fprintf(stderr, "[metal] msl stage %016llx\n%s\n", static_cast<unsigned long long>(shader.msl.ContentHash().low), entry.source->c_str());
        const auto hash = shader.msl.ContentHash();
        entry.key = Metal::CompileKeyBuilder(0x4d534c47ull).Add(hash.low).Add(hash.high).Finish();
        entry.layout = ShaderRecompiler::ParseMslGeometryLayout(*entry.source);
        const auto declared = DeclaredConstants(*entry.source);
        for (const auto& constant : shader.specialization) {
            if (declared.contains(constant.id)) entry.constants.push_back({constant.id, constant.value, false});
        }
        return stageSources.emplace(identity, std::move(entry)).first->second;
    }

    const StageSource& wrappedSource(const ShaderRecompiler::RecompileResult& shader, bool tessellation) {
        const auto identity = shader.Identity();
        if (const auto found = wrappedSources.find(identity); found != wrappedSources.end()) return found->second;
        if (const auto failed = wrappedFailures.find(identity); failed != wrappedFailures.end()) throw Graphics::UnrenderableDraw("AGC graphics: " + failed->second);
        const auto& stage = stageSource(shader);
        StageSource entry;
        try {
            if (tessellation) {
                auto mesh = ShaderRecompiler::BuildMslTessellationMesh(*stage.source);
                entry.source = std::make_shared<const std::string>(std::move(mesh.source));
                entry.meshThreads = mesh.meshThreads;
                entry.payloadBytes = mesh.payloadBytes;
                entry.meshGroups = mesh.maxGroupsPerPatch;
            } else {
                auto rect = ShaderRecompiler::BuildMslRectList(*stage.source);
                entry.source = std::make_shared<const std::string>(std::move(rect.source));
                entry.rects = rect.rectsPerGroup;
                entry.meshThreads = rect.rectsPerGroup * 3u;
            }
        } catch (const std::exception& error) {
            wrappedFailures.emplace(identity, error.what());
            throw Graphics::UnrenderableDraw(std::string("AGC graphics: ") + error.what());
        }
        static const bool dump = std::getenv("APS5_METAL_DUMP_MSL") != nullptr;
        if (dump) std::fprintf(stderr, "[metal] msl %s %016llx\n%s\n", tessellation ? "tessellation mesh" : "rect list", static_cast<unsigned long long>(shader.msl.ContentHash().low), entry.source->c_str());
        entry.key = Metal::CompileKeyBuilder(tessellation ? 0x54455353ull : 0x52454354ull).Add(stage.key.low).Add(stage.key.high).Finish();
        entry.constants = stage.constants;
        entry.layout = stage.layout;
        return wrappedSources.emplace(identity, std::move(entry)).first->second;
    }

    std::uint64_t rectArguments(const Pm4::DrawParameters& params, std::uint64_t records, std::uint32_t stride, std::uint64_t indices, std::uint32_t rects) {
        const auto& args = *params.indirect;
        const std::array<std::uint32_t, 9> rules{args.count, stride / 4u, params.indexed ? 1u : 0u, rects, params.indexCount, params.indexSize, static_cast<std::uint32_t>(indices), static_cast<std::uint32_t>(indices >> 32u), MeshGroupLimit};
        const auto target = uploadBytes(nullptr, 0, static_cast<std::size_t>(args.count) * 48u);
        indirectKernels();
        dispatchIndirectKernel(rectArgumentsPipeline, records, target, rules.data(), sizeof(rules), args.count);
        return target;
    }

    static Metal::LibrarySource librarySource(const StageSource& stage, const char* name) {
        Metal::LibrarySource library;
        library.key = stage.key;
        library.owner = stage.source;
        library.text = *stage.source;
        library.name = name;
        library.fastMath = true;
        return library;
    }

    void awaitRenderPipeline(const Metal::RenderPipelineRequest& request) {
        const auto key = Metal::PipelineCache::RenderKey(request);
        auto found = drawPipelines.find(key);
        if (found == drawPipelines.end()) {
            found = drawPipelines.emplace(key, pipelineCache().Render(request)).first;
            pipelinesCreated.fetch_add(1, std::memory_order_relaxed);
        }
        const auto handle = found->second;
        if (handle->Native() != nullptr) return;
        pipelineCache().Promote(*handle, Metal::CompilePriority::Urgent);
        flush(false);
        mutex.unlock();
        try {
            handle->Wait(PipelineTimeoutMs);
        } catch (...) {
            mutex.lock();
            throw;
        }
        mutex.lock();
        begin();
    }

    void* renderPipeline(const Metal::RenderPipelineRequest& request) {
        const auto key = Metal::PipelineCache::RenderKey(request);
        auto found = drawPipelines.find(key);
        if (found == drawPipelines.end()) {
            found = drawPipelines.emplace(key, pipelineCache().Render(request)).first;
            pipelinesCreated.fetch_add(1, std::memory_order_relaxed);
        }
        const auto& handle = *found->second;
        if (auto* native = handle.Native()) return native;
        pipelineCache().Promote(handle, Metal::CompilePriority::Urgent);
        handle.Wait(PipelineTimeoutMs);
        if (auto* native = handle.Native()) return native;
        if (Verbose()) {
            std::fprintf(stderr, "%.*s\n", static_cast<int>(request.vertexLibrary.text.size()), request.vertexLibrary.text.data());
            if (!request.fragmentFunction.empty()) std::fprintf(stderr, "%.*s\n", static_cast<int>(request.fragmentLibrary.text.size()), request.fragmentLibrary.text.data());
        }
        throw Graphics::UnrenderableDraw("AGC graphics: Metal render pipeline failed to build: " + (handle.Failed() ? handle.Error() : std::string("timed out")));
    }

    struct DepthPlane {
        Graphics::GuestTextureResource resource;
        std::uint64_t bytes = 0;
        bool stencil = false;
        Graphics::GuestTextureResource stencilResource;
        std::uint64_t stencilBytes = 0;
    };

    std::optional<DepthPlane> depthPlane(const DepthSurface& depth, const Graphics::DepthTarget& target) {
        const auto pixelFormat = depth.texture.pixelFormat;
        if ((pixelFormat != MTLPixelFormatDepth32Float && pixelFormat != MTLPixelFormatDepth32Float_Stencil8) || target.address == 0 || target.samples != 1u) return std::nullopt;
        try {
            auto words = Graphics::DepthCopySourceWords(target);
            const auto resource = Graphics::DecodeTextureResource(words);
            const auto* format = Metal::FindFormat(resource.format);
            if (format == nullptr || !format->uploadable || format->guestElementBytes != 4u) return std::nullopt;
            DepthPlane plane{resource, Graphics::DescribeSurface(resource).guestBytes, false, {}, 0};
            if (pixelFormat == MTLPixelFormatDepth32Float_Stencil8 && target.stencilAddress != 0u) {
                const auto base = (target.stencilAddress | target.pipeBankXor) >> 8u;
                words[0] = static_cast<std::uint32_t>(base);
                words[1] = (words[1] & ~(0xffu | (0x1ffu << 20u))) | static_cast<std::uint32_t>((base >> 32u) & 255u) | (1u << 20u);
                const auto stencilResource = Graphics::DecodeTextureResource(words);
                const auto* stencilFormat = Metal::FindFormat(stencilResource.format);
                if (stencilFormat != nullptr && stencilFormat->uploadable && stencilFormat->guestElementBytes == 1u) {
                    plane.stencil = true;
                    plane.stencilResource = stencilResource;
                    plane.stencilBytes = Graphics::DescribeSurface(stencilResource).guestBytes;
                }
            }
            return plane;
        } catch (const std::exception& error) {
            if (Trace() || Verbose()) std::fprintf(stderr, "[metal] depth plane skipped: %s\n", error.what());
            return std::nullopt;
        }
    }

    void markDepthDirty(DepthSurface& depth, const Graphics::DepthTarget& target) {
        const auto plane = depthPlane(depth, target);
        if (!plane) return;
        const auto address = resolve(target.address, plane->bytes, true, {}, nullptr, false);
        if (Trace()) std::fprintf(stderr, "[metal] depth mark: %llu bytes resolved to %016llx, stencil %d\n", static_cast<unsigned long long>(plane->bytes), static_cast<unsigned long long>(address), plane->stencil ? 1 : 0);
        if (address == 0) return;
        std::uint64_t stencilAddress = 0;
        if (plane->stencil) stencilAddress = resolve(target.stencilAddress, plane->stencilBytes, true, {}, nullptr, false);
        depth.resource = plane->resource;
        depth.address = address;
        depth.guestAddress = target.address;
        depth.guestBytes = plane->bytes;
        depth.hasStencilPlane = plane->stencil && stencilAddress != 0;
        if (depth.hasStencilPlane) {
            depth.stencilResource = plane->stencilResource;
            depth.stencilAddress = stencilAddress;
            depth.stencilGuestAddress = target.stencilAddress;
            depth.stencilGuestBytes = plane->stencilBytes;
        } else {
            depth.stencilGuestBytes = 0;
        }
        depth.dirty = true;
        dirtyDepths.push_back(&depth);
    }

    bool guestChangedSince(std::uint64_t address, std::uint64_t bytes, std::uint64_t stamp) {
        return !GuestMemory::UnchangedSinceCollected(address, bytes, stamp);
    }

    void importDepth(DepthSurface& depth, const Graphics::DepthTarget& target) {
        if (depth.dirty) return;
        const auto plane = depthPlane(depth, target);
        if (!plane) return;
        bool depthImport = true;
        bool stencilChanged = false;
        if (!depth.initialized && (depth.clearRequested || target.htileAddress != 0u)) {
            depthImport = false;
        } else if (GuestMemory::Watched(target.address, plane->bytes)) {
            const bool depthChanged = depth.stamp != 0 && guestChangedSince(target.address, plane->bytes, depth.stamp);
            stencilChanged = plane->stencil && depth.stamp != 0 && GuestMemory::Watched(target.stencilAddress, plane->stencilBytes) && guestChangedSince(target.stencilAddress, plane->stencilBytes, depth.stamp);
            depthImport = depthChanged || stencilChanged;
        } else if (!depth.initialized || !depth.coherent) {
            depthImport = false;
        } else {
            stencilChanged = plane->stencil;
        }
        const bool stencilImport = plane->stencil && !depth.stencilClearRequested && !depth.fillStencil && (stencilChanged || (!depth.stencilInitialized && !(depth.freshStencil && target.htileAddress != 0u)));
        if (!depthImport && !stencilImport) return;
        const auto width = static_cast<std::uint32_t>(depth.texture.width);
        const auto height = static_cast<std::uint32_t>(depth.texture.height);
        const bool combined = depth.texture.pixelFormat != MTLPixelFormatDepth32Float;
        const auto pitch = width * 4u;
        const auto bytes = static_cast<std::uint64_t>(pitch) * height;
        const auto source = depthImport ? resolve(target.address, plane->bytes, false, {}) : 0ull;
        const auto stencilSource = stencilImport ? resolve(target.stencilAddress, plane->stencilBytes, false, {}) : 0ull;
        if (source == 0 && stencilSource == 0) return;
        Upload scratch;
        if (source != 0) scratch = upload(bytes);
        Upload stencilScratch;
        if (stencilSource != 0) stencilScratch = upload(static_cast<std::uint64_t>(width) * height);
        auto compute = computeEncoder();
        [compute barrierAfterEncoderStages:MTLStageDispatch | MTLStageBlit beforeEncoderStages:MTLStageDispatch visibilityOptions:MTL4VisibilityOptionDevice];
        if (source != 0) textureManager().EncodeTiledToLinear((__bridge void*)compute, plane->resource, source, scratch.gpuAddress, pitch);
        if (stencilSource != 0) textureManager().EncodeTiledToLinear((__bridge void*)compute, plane->stencilResource, stencilSource, stencilScratch.gpuAddress, width);
        [compute barrierAfterEncoderStages:MTLStageDispatch beforeEncoderStages:MTLStageBlit visibilityOptions:MTL4VisibilityOptionDevice];
        if (source != 0) [compute copyFromBuffer:(__bridge id<MTLBuffer>)scratch.buffer sourceOffset:scratch.offset sourceBytesPerRow:pitch sourceBytesPerImage:bytes sourceSize:MTLSizeMake(width, height, 1) toTexture:depth.texture destinationSlice:0 destinationLevel:0 destinationOrigin:MTLOriginMake(0, 0, 0) options:combined ? MTLBlitOptionDepthFromDepthStencil : MTLBlitOptionNone];
        if (stencilSource != 0) [compute copyFromBuffer:(__bridge id<MTLBuffer>)stencilScratch.buffer sourceOffset:stencilScratch.offset sourceBytesPerRow:width sourceBytesPerImage:static_cast<std::uint64_t>(width) * height sourceSize:MTLSizeMake(width, height, 1) toTexture:depth.texture destinationSlice:0 destinationLevel:0 destinationOrigin:MTLOriginMake(0, 0, 0) options:MTLBlitOptionStencilFromDepthStencil];
        [compute barrierAfterEncoderStages:MTLStageBlit beforeEncoderStages:MTLStageDispatch | MTLStageBlit visibilityOptions:MTL4VisibilityOptionDevice];
        if (Trace()) std::fprintf(stderr, "[metal] depth import: guest %016llx, %ux%u, depth %d stencil %d\n", static_cast<unsigned long long>(target.address), width, height, source != 0 ? 1 : 0, stencilSource != 0 ? 1 : 0);
        if (source != 0) {
            depth.initialized = true;
            depth.clearRequested = false;
            depth.coherent = true;
            depth.stamp = GuestMemory::TrackerGeneration();
            cbMovedBytes += plane->bytes;
        }
        if (stencilSource != 0) {
            depth.stencilInitialized = true;
            cbMovedBytes += plane->stencilBytes;
        }
    }

    DepthSurface& depthSurface(const Graphics::DepthTarget& target, Metal::PixelFormat format) {
        const DepthKey key{target.address, static_cast<std::uint64_t>(target.extent.width) | static_cast<std::uint64_t>(target.extent.height) << 32u, static_cast<std::uint64_t>(format) | static_cast<std::uint64_t>(std::max(target.samples, 1u)) << 32u};
        if (const auto found = depthSurfaces.find(key); found != depthSurfaces.end()) {
            ApplyDepthFills(found->second, target);
            return found->second;
        }
        MTLTextureDescriptor* descriptor = [MTLTextureDescriptor texture2DDescriptorWithPixelFormat:static_cast<MTLPixelFormat>(format) width:target.extent.width height:target.extent.height mipmapped:NO];
        if (target.samples > 1u) {
            descriptor.textureType = MTLTextureType2DMultisample;
            descriptor.sampleCount = target.samples;
        }
        descriptor.storageMode = MTLStorageModePrivate;
        descriptor.hazardTrackingMode = MTLHazardTrackingModeUntracked;
        descriptor.usage = MTLTextureUsageRenderTarget;
        id<MTLTexture> texture = [native newTextureWithDescriptor:descriptor];
        if (texture == nil) throw std::runtime_error("AGC graphics: Metal depth target could not be created");
        texture.label = @"AnyPS5 depth target";
        device->AddResidentAllocation((__bridge void*)texture);
        auto inherited = Graphics::DepthMetadataFillGeneration();
        if (target.stencilAddress != 0u) {
            for (const auto& [otherKey, other] : depthSurfaces) {
                if (other.hasStencilPlane && other.stencilGuestAddress == target.stencilAddress) inherited = std::min(inherited, other.seenFills);
            }
        }
        auto& created = depthSurfaces.emplace(key, DepthSurface{texture, false, false, inherited, {}, {}, {}, {}}).first->second;
        created.stamp = GuestMemory::TrackerGeneration();
        created.freshStencil = target.stencilAddress != 0u && stencilPlanes.insert(target.stencilAddress).second;
        ApplyDepthFills(created, target);
        return created;
    }

    void openPass(const std::array<ColorAttachment, Metal::MaxColorAttachments>& colors, DepthSurface* depth, const Graphics::DepthTarget* target, bool stencil, std::uint32_t width, std::uint32_t height, std::vector<std::uint64_t> key, const std::vector<MTLSamplePosition>& samplePositions = {}, std::uint32_t rasterSamples = 1u) {
        begin();
        endRender();
        endCompute();
        ++cbPasses;
        MTL4RenderPassDescriptor* descriptor = [MTL4RenderPassDescriptor new];
        for (std::uint32_t index = 0; index < Metal::MaxColorAttachments; ++index) {
            if (colors[index].texture == nil) continue;
            MTLRenderPassColorAttachmentDescriptor* attachment = descriptor.colorAttachments[index];
            attachment.texture = colors[index].texture;
            attachment.level = colors[index].level;
            attachment.depthPlane = colors[index].depthPlane;
            attachment.loadAction = MTLLoadActionLoad;
            attachment.storeAction = MTLStoreActionStore;
        }
        if (depth != nullptr) {
            const auto load = depth->initialized ? MTLLoadActionLoad : MTLLoadActionClear;
            const auto stencilLoad = depth->stencilInitialized ? MTLLoadActionLoad : MTLLoadActionClear;
            MTLRenderPassDepthAttachmentDescriptor* attachment = descriptor.depthAttachment;
            attachment.texture = depth->texture;
            attachment.loadAction = load;
            attachment.storeAction = MTLStoreActionStore;
            attachment.clearDepth = depth->fillDepth.value_or(target->clearDepth);
            if (std::getenv("APS5_METAL_DEPTH_CLEAR_PROBE") != nullptr) attachment.clearDepth = 0.5;
            if (stencil) {
                MTLRenderPassStencilAttachmentDescriptor* stencilAttachment = descriptor.stencilAttachment;
                stencilAttachment.texture = depth->texture;
                stencilAttachment.loadAction = stencilLoad;
                stencilAttachment.storeAction = MTLStoreActionStore;
                stencilAttachment.clearStencil = depth->fillStencil.value_or(target->clearStencil);
            }
            if (target->htileAddress != 0u && (depth->htilePattern || !depth->htileWords.empty())) {
                std::vector<std::uint32_t> words = std::move(depth->htileWords);
                if (words.empty()) words.assign(HtileBytes(target->extent) / 4u, *depth->htilePattern);
                for (auto& word : words) word = ExpandedHtileWord(word, target->htileStencil);
                GuestMemory::Write(target->htileAddress, std::as_bytes(std::span(words)), 4);
            }
            depth->htileWords.clear();
            depth->htilePattern.reset();
            if (load == MTLLoadActionClear) {
                depth->coherent = false;
                depth->stamp = GuestMemory::TrackerGeneration();
            }
            depth->initialized = true;
            depth->clearRequested = false;
            if (stencil) {
                depth->stencilInitialized = true;
                depth->stencilClearRequested = false;
            }
            depth->fillDepth.reset();
            depth->fillStencil.reset();
        }
        descriptor.renderTargetWidth = width;
        descriptor.renderTargetHeight = height;
        if (!samplePositions.empty()) [descriptor setSamplePositions:samplePositions.data() count:samplePositions.size()];
        if (depth == nullptr && std::all_of(colors.begin(), colors.end(), [](const ColorAttachment& color) { return color.texture == nil; })) descriptor.defaultRasterSampleCount = rasterSamples;
        id<MTL4CommandBuffer> commands = (__bridge id<MTL4CommandBuffer>)open.commands;
        render = [commands renderCommandEncoderWithDescriptor:descriptor];
        if (render == nil) throw std::runtime_error("AGC graphics: Metal render encoder could not be created");
        [render barrierAfterQueueStages:MTLStageVertex | MTLStageFragment | MTLStageMesh | MTLStageDispatch | MTLStageBlit beforeStages:MTLStageVertex | MTLStageFragment | MTLStageObject | MTLStageMesh visibilityOptions:MTL4VisibilityOptionDevice];
        [render setArgumentTable:vertexTable atStages:MTLRenderStageVertex | MTLRenderStageObject | MTLRenderStageMesh];
        [render setArgumentTable:fragmentTable atStages:MTLRenderStageFragment];
        boundPipeline = nullptr;
        boundDepthStencil = nullptr;
        dynamicValid = false;
        passKey = std::move(key);
        passWidth = width;
        passHeight = height;
    }

    void applyDynamic(const Metal::DynamicState& dynamic) {
        const auto changed = dynamicValid ? Metal::DiffDynamic(boundDynamic, dynamic) : Metal::DynamicAll;
        if (changed == 0) return;
        if ((changed & Metal::DynamicViewport) != 0) {
            const auto& v = dynamic.viewport;
            [render setViewport:MTLViewport{v.originX, v.originY, v.width, v.height, v.znear, v.zfar}];
        }
        if ((changed & Metal::DynamicScissor) != 0) {
            const auto& r = dynamic.scissor;
            [render setScissorRect:MTLScissorRect{r.x, r.y, r.width, r.height}];
        }
        if ((changed & Metal::DynamicDepthBias) != 0) [render setDepthBias:dynamic.depthBias.constant slopeScale:dynamic.depthBias.slope clamp:dynamic.depthBias.clamp];
        if ((changed & Metal::DynamicBlendColor) != 0) [render setBlendColorRed:dynamic.blendColor[0] green:dynamic.blendColor[1] blue:dynamic.blendColor[2] alpha:dynamic.blendColor[3]];
        if ((changed & Metal::DynamicStencilReference) != 0) [render setStencilFrontReferenceValue:dynamic.stencilFrontReference backReferenceValue:dynamic.stencilBackReference];
        if ((changed & Metal::DynamicCull) != 0) [render setCullMode:static_cast<MTLCullMode>(dynamic.cull)];
        if ((changed & Metal::DynamicWinding) != 0) [render setFrontFacingWinding:static_cast<MTLWinding>(dynamic.winding)];
        if ((changed & Metal::DynamicDepthClip) != 0) [render setDepthClipMode:static_cast<MTLDepthClipMode>(dynamic.depthClip)];
        if ((changed & Metal::DynamicFill) != 0) [render setTriangleFillMode:static_cast<MTLTriangleFillMode>(dynamic.fill)];
        boundDynamic = dynamic;
        dynamicValid = true;
    }

    void indirectKernels() {
        if (indirectRewritePipeline != nil) return;
        NSError* error = nil;
        id<MTLLibrary> library = [native newLibraryWithSource:[NSString stringWithUTF8String:IndirectSource] options:nil error:&error];
        id<MTLFunction> rewrite = library != nil ? [library newFunctionWithName:@"aps5_indirect_rewrite"] : nil;
        id<MTLFunction> mesh = library != nil ? [library newFunctionWithName:@"aps5_mesh_arguments"] : nil;
        id<MTLFunction> rect = library != nil ? [library newFunctionWithName:@"aps5_rect_arguments"] : nil;
        if (rewrite == nil || mesh == nil || rect == nil) throw std::runtime_error(std::string("AGC graphics: Metal indirect draw kernels failed to compile: ") + (error.localizedDescription.UTF8String ?: ""));
        meshArgumentsPipeline = [native newComputePipelineStateWithFunction:mesh error:&error];
        rectArgumentsPipeline = meshArgumentsPipeline != nil ? [native newComputePipelineStateWithFunction:rect error:&error] : nil;
        id<MTLComputePipelineState> rewritePipeline = rectArgumentsPipeline != nil ? [native newComputePipelineStateWithFunction:rewrite error:&error] : nil;
        if (rewritePipeline == nil) throw std::runtime_error(std::string("AGC graphics: Metal indirect draw pipelines failed to build: ") + (error.localizedDescription.UTF8String ?: ""));
        MTL4ArgumentTableDescriptor* descriptor = [MTL4ArgumentTableDescriptor new];
        descriptor.maxBufferBindCount = 3;
        indirectTable = [native newArgumentTableWithDescriptor:descriptor error:&error];
        if (indirectTable == nil) throw std::runtime_error("AGC graphics: Metal indirect argument table could not be created");
        indirectRewritePipeline = rewritePipeline;
    }

    void dispatchIndirectKernel(id<MTLComputePipelineState> pipeline, std::uint64_t source, std::uint64_t target, const void* params, std::size_t paramBytes, std::uint32_t threads) {
        auto compute = computeEncoder();
        [compute barrierAfterEncoderStages:MTLStageDispatch | MTLStageBlit beforeEncoderStages:MTLStageDispatch visibilityOptions:MTL4VisibilityOptionDevice];
        [indirectTable setAddress:source atIndex:0];
        [indirectTable setAddress:target atIndex:1];
        [indirectTable setAddress:uploadBytes(params, paramBytes) atIndex:2];
        [compute setComputePipelineState:pipeline];
        [compute setArgumentTable:indirectTable];
        [compute dispatchThreads:MTLSizeMake(threads, 1, 1) threadsPerThreadgroup:MTLSizeMake(std::min<std::uint32_t>(threads, 64u), 1, 1)];
        ++encodedDispatches;
    }

    std::uint64_t indirectArguments(const Pm4::DrawParameters::IndirectDraw& args, std::span<const Graphics::GuestMemorySnapshot> snapshots, std::uint32_t& stride) {
        using Rule = Pm4::DrawParameters::IndirectDraw::Rule;
        if (args.stride % 4u != 0u || args.stride < args.recordBytes) throw Graphics::UnrenderableDraw("AGC graphics: Metal indirect draw records are not dword-aligned (stride " + std::to_string(args.stride) + ")");
        const auto source = resolve(args.arguments, args.RangeBytes(), false, snapshots);
        if (source == 0 || source % 4u != 0u) throw Graphics::UnrenderableDraw("AGC graphics: Metal indirect draw records are not four-byte aligned");
        stride = args.stride;
        const bool vertexConstant = args.vertexRule == Rule::Constant;
        const bool instanceConstant = args.instanceRule == Rule::Constant;
        if (!vertexConstant && !instanceConstant) return source;
        const struct {
            std::uint32_t count, strideWords, recordWords, vertexWord, instanceWord, vertexValue, instanceValue, flags;
        } params{args.count, args.stride / 4u, args.recordBytes / 4u, args.VertexDwordOffset() / 4u, args.InstanceDwordOffset() / 4u, args.vertexConstant, args.instanceConstant, (vertexConstant ? 1u : 0u) | (instanceConstant ? 2u : 0u)};
        const auto target = uploadBytes(nullptr, 0, static_cast<std::size_t>(args.count) * args.recordBytes);
        indirectKernels();
        dispatchIndirectKernel(indirectRewritePipeline, source, target, &params, sizeof(params), args.count);
        stride = args.recordBytes;
        return target;
    }

    std::uint64_t meshArguments(const Graphics::State& graphics, const Pm4::DrawParameters& params, std::span<const Graphics::GuestMemorySnapshot> snapshots, bool& restart) {
        const auto& mesh = *graphics.stages.mesh;
        std::vector<std::uint32_t> words(ShaderRecompiler::MeshArgumentBytes / 4u, 0u);
        words[ShaderRecompiler::MeshArgumentIndexCountDword] = params.indirect ? 0u : params.indexCount;
        restart = false;
        if (graphics.primitiveRestart && mesh.inputPrimitive == 6u && params.indexed && params.indexCount != 0u) {
            const auto bytes = static_cast<std::size_t>(params.indexCount) * params.indexSize;
            if (!GuestMemory::Accessible(reinterpret_cast<const void*>(params.indexAddress), bytes)) throw Graphics::UnrenderableDraw("AGC graphics: a Metal mesh strip with primitive restart reads an index buffer outside guest memory");
            const auto table = Graphics::MeshRestartTable(std::span(reinterpret_cast<const std::byte*>(params.indexAddress), bytes), params.indexSize);
            words.push_back(static_cast<std::uint32_t>(table.size()));
            words.insert(words.end(), table.begin(), table.end());
            restart = true;
        }
        const auto address = uploadBytes(words.data(), words.size() * sizeof(std::uint32_t));
        if (!params.indirect) return address;
        const auto& args = *params.indirect;
        const auto record = resolve(args.arguments, args.recordBytes, false, snapshots);
        if (record == 0 || record % 4u != 0u) throw Graphics::UnrenderableDraw("AGC graphics: Metal indirect mesh draw record is not four-byte aligned");
        const auto inputSize = mesh.inputPrimitive == 1 ? 1u : mesh.inputPrimitive == 2 ? 2u : 3u;
        const std::array<std::uint32_t, 7> rules{params.indexCount, inputSize, mesh.inputPrimitive == 5 || mesh.inputPrimitive == 6 ? 1u : inputSize, mesh.primitivesPerGroup, MeshGroupLimit, MeshGroupLimit, MeshGroupLimit};
        indirectKernels();
        dispatchIndirectKernel(meshArgumentsPipeline, record, address, rules.data(), sizeof(rules), 1u);
        return address;
    }

    std::uint64_t tessellate(const ShaderRecompiler::RecompileResult& local, const ShaderRecompiler::RecompileResult& hull, id<MTLComputePipelineState> localKernel, id<MTLComputePipelineState> hullKernel, const Graphics::State& graphics, const Pm4::DrawParameters& params, std::uint32_t patches, std::uint64_t fetchTable, std::span<const Graphics::GuestMemorySnapshot> snapshots) {
        const auto& layout = stageSource(hull).layout;
        if (!layout || layout->kind != ShaderRecompiler::MslGeometryKind::Hull) throw std::runtime_error("AGC graphics: the Metal hull stage has no hull layout");
        const auto& tess = *graphics.stages.tessellation;
        const std::uint64_t patchInstances = static_cast<std::uint64_t>(patches) * params.instanceCount;
        ShaderRecompiler::MetalAbi::GeometryParameters geometry{};
        geometry.localRing = upload(patchInstances * tess.inputControlPoints * layout->LocalWords() * 4u).gpuAddress;
        geometry.controlRing = upload(patchInstances * tess.outputControlPoints * std::max(layout->ControlWords(), 1u) * 4u).gpuAddress;
        geometry.patchRing = upload(patchInstances * std::max(layout->PatchWords(), 1u) * 4u).gpuAddress;
        geometry.factors = upload(patchInstances * ShaderRecompiler::MetalAbi::TessellationFactorHalves(tess.domain) * 2u).gpuAddress;
        geometry.indices = params.indexed ? resolve(params.indexAddress, static_cast<std::uint64_t>(params.indexCount) * params.indexSize, false, snapshots, nullptr, false) : 0ull;
        geometry.localWords = layout->LocalWords();
        geometry.controlWords = layout->ControlWords();
        geometry.patchWords = layout->PatchWords();
        geometry.patchCount = patches;
        geometry.instanceCount = params.instanceCount;
        geometry.baseInstance = params.firstInstance;
        geometry.firstIndex = params.indexed ? 0u : params.firstVertex;
        geometry.baseVertex = params.indexed ? static_cast<std::int32_t>(params.firstVertex) : 0;
        geometry.indexBytes = params.indexed ? params.indexSize : 0u;
        const auto geometryAddress = uploadBytes(&geometry, sizeof(geometry));
        std::array<std::uint64_t, ArgumentSlots> localSlots{};
        std::array<std::uint64_t, ArgumentSlots> hullSlots{};
        std::vector<ImageUse> uses;
        bindStage(local, snapshots, localSlots, uses);
        const std::array<float, ShaderRecompiler::TessellationLevelPushBytes / 4> levels{graphics.stages.minTessellationLevel, graphics.stages.maxTessellationLevel};
        bindStage(hull, snapshots, hullSlots, uses, nullptr, nullptr, &levels);
        if (std::any_of(uses.begin(), uses.end(), [](const ImageUse& use) { return use.written; })) throw Graphics::UnrenderableDraw("AGC graphics: Metal tessellation kernels that write images are not drawn");
        auto compute = computeEncoder();
        [compute barrierAfterEncoderStages:MTLStageDispatch | MTLStageBlit beforeEncoderStages:MTLStageDispatch | MTLStageBlit visibilityOptions:MTL4VisibilityOptionDevice];
        if (needsUpload(uses)) {
            encodeUploads(compute, uses);
            [compute barrierAfterEncoderStages:MTLStageDispatch | MTLStageBlit beforeEncoderStages:MTLStageDispatch visibilityOptions:MTL4VisibilityOptionDevice];
        }
        const auto run = [&](const std::array<std::uint64_t, ArgumentSlots>& slots, id<MTLComputePipelineState> state, MTLSize grid, MTLSize group) {
            for (std::uint32_t slot = 0; slot < ArgumentSlots; ++slot) {
                if (slots[slot] != 0) [table setAddress:slots[slot] atIndex:slot];
            }
            [table setAddress:geometryAddress atIndex:ShaderRecompiler::MetalAbi::GeometrySlot];
            if (fetchTable != 0) [table setAddress:fetchTable atIndex:ShaderRecompiler::MetalAbi::VertexFetchSlot];
            [compute setArgumentTable:table];
            [compute setComputePipelineState:state];
            [compute dispatchThreads:grid threadsPerThreadgroup:group];
        };
        run(localSlots, localKernel, MTLSizeMake(patchInstances * tess.inputControlPoints, 1, 1), MTLSizeMake(std::min<NSUInteger>(64u, localKernel.maxTotalThreadsPerThreadgroup), 1, 1));
        [compute barrierAfterEncoderStages:MTLStageDispatch beforeEncoderStages:MTLStageDispatch visibilityOptions:MTL4VisibilityOptionDevice];
        run(hullSlots, hullKernel, MTLSizeMake(tess.outputControlPoints, patchInstances, 1), MTLSizeMake(tess.outputControlPoints, 1, 1));
        encodedDispatches += 2u;
        cbDispatches += 2u;
        return geometryAddress;
    }

    void draw(const Graphics::State& submitted, const Pm4::DrawParameters& submittedParams, std::span<const Graphics::CompiledShader> shaders, std::span<const Graphics::GuestMemorySnapshot> snapshots) {
        if (submitted.depthBias && submitted.depthBiasPerFace && (submitted.topology == VK_PRIMITIVE_TOPOLOGY_TRIANGLE_LIST || submitted.topology == VK_PRIMITIVE_TOPOLOGY_TRIANGLE_STRIP || submitted.topology == VK_PRIMITIVE_TOPOLOGY_TRIANGLE_FAN)) {
            if (submitted.cullMode != VK_CULL_MODE_NONE) throw std::runtime_error("AGC graphics: per-face depth bias needs both faces rasterized");
            auto front = submitted;
            front.depthBiasPerFace = false;
            front.cullMode = VK_CULL_MODE_BACK_BIT;
            auto back = submitted;
            back.depthBiasPerFace = false;
            back.cullMode = VK_CULL_MODE_FRONT_BIT;
            back.depthBiasConstant = submitted.backDepthBiasConstant;
            back.depthBiasSlope = submitted.backDepthBiasSlope;
            draw(front, submittedParams, shaders, snapshots);
            draw(back, submittedParams, shaders, snapshots);
            return;
        }
        const auto* indirect = submittedParams.indirect ? &*submittedParams.indirect : nullptr;
        if (indirect != nullptr ? indirect->count == 0 : submittedParams.indexCount == 0 || submittedParams.instanceCount == 0) return;
        if (indirect != nullptr && (indirect->countIndirect || (submittedParams.indexed && !indirect->indexLimitKnown))) throw Graphics::UnrenderableDraw("AGC graphics: Metal reads indirect draw records with a known count and index range only");
        if (Graphics::PartialSampleMask(submitted) && Graphics::UniformSampleMask(submitted) && Graphics::HostSampleMask(submitted) == 0u) return;
        if (submittedParams.indexed && submittedParams.indexSize != 2u && submittedParams.indexSize != 4u) throw std::runtime_error("AGC graphics: only uint16 and uint32 index buffers are supported");
        std::optional<LastProvokingDraw> provoking;
        if (indirect != nullptr && (RewritesLastProvokingVertex(submitted, shaders) || NeedsFanList(submitted))) {
            throw Graphics::UnrenderableDraw("AGC graphics: a Metal indirect draw needs its index list rewritten on the CPU (fan or last provoking vertex)");
        } else if (RewritesLastProvokingVertex(submitted, shaders)) {
            provoking = RewriteLastProvokingVertex(submitted, submittedParams);
            if (provoking->list.empty()) return;
        } else if (NeedsFanList(submitted)) {
            provoking = RewriteFan(submitted, submittedParams);
            if (provoking->list.empty()) return;
        }
        const Graphics::State& graphics = provoking ? provoking->state : submitted;
        const Pm4::DrawParameters& params = provoking ? provoking->draw : submittedParams;
        const Graphics::CompiledShader* vertex = nullptr;
        const Graphics::CompiledShader* mesh = nullptr;
        const Graphics::CompiledShader* fragment = nullptr;
        const Graphics::CompiledShader* local = nullptr;
        const Graphics::CompiledShader* hull = nullptr;
        const Graphics::CompiledShader* domain = nullptr;
        const bool meshPath = graphics.stages.mesh.has_value() && !graphics.stages.tessellation;
        const bool tessellationPath = graphics.stages.tessellation.has_value();
        for (const auto& shader : shaders) {
            if (shader.stage == ShaderRecompiler::ShaderStage::Vertex) vertex = &shader;
            else if (shader.stage == ShaderRecompiler::ShaderStage::Mesh && meshPath) mesh = &shader;
            else if (shader.stage == ShaderRecompiler::ShaderStage::Fragment) fragment = &shader;
            else if (shader.stage == ShaderRecompiler::ShaderStage::Local && tessellationPath) local = &shader;
            else if (shader.stage == ShaderRecompiler::ShaderStage::TessellationControl && tessellationPath) hull = &shader;
            else if (shader.stage == ShaderRecompiler::ShaderStage::TessellationEvaluation && tessellationPath) domain = &shader;
            else throw std::runtime_error("AGC graphics: Metal draws support only vertex, mesh, tessellation and pixel stages");
        }
        if (tessellationPath) {
            if (local == nullptr || hull == nullptr || domain == nullptr || vertex != nullptr) throw std::runtime_error("AGC graphics: Metal tessellated draw needs one local, one hull and one domain stage and no vertex stage");
        } else if (meshPath ? mesh == nullptr || vertex != nullptr : vertex == nullptr) {
            throw std::runtime_error(meshPath ? "AGC graphics: Metal mesh draw has no single mesh stage" : "AGC graphics: Metal draw has no vertex stage");
        }
        const auto* front = mesh != nullptr ? mesh : domain != nullptr ? domain : vertex;
        std::uint32_t meshGroups = 0;
        if (mesh != nullptr) {
            const auto& config = *graphics.stages.mesh;
            const auto inputSize = config.inputPrimitive == 1 ? 1u : config.inputPrimitive == 2 ? 2u : 3u;
            if (config.primitivesPerGroup == 0u) throw std::runtime_error("AGC graphics: mesh pipeline groups no primitive (zero primitives per group)");
            if (((graphics.stages.registerValue >> 19u) & 3u) != 0u && params.indexed) throw Graphics::UnrenderableDraw("AGC graphics: indexed fast-launch draws are unsupported");
            if (indirect == nullptr) {
                if (params.indexCount < inputSize) return;
                const auto step = config.inputPrimitive == 5 || config.inputPrimitive == 6 ? 1u : inputSize;
                meshGroups = ((params.indexCount - inputSize) / step) / config.primitivesPerGroup + 1u;
                if (meshGroups > MeshGroupLimit || params.instanceCount > MeshGroupLimit || static_cast<std::uint64_t>(meshGroups) * params.instanceCount > MeshGroupLimit) throw Graphics::UnrenderableDraw("AGC graphics: Metal mesh draw exceeds the threadgroup count limit");
            }
        }
        const bool rectPath = mesh == nullptr && !tessellationPath && graphics.rectList;
        if (rectPath && !msl.mesh) throw Graphics::UnrenderableDraw("AGC graphics: Metal rect lists need mesh shaders (Apple7 or later without APS5_METAL_NO_MESH)");
        if (tessellationPath && !msl.mesh) throw Graphics::UnrenderableDraw("AGC graphics: Metal tessellation needs mesh shaders (Apple7 or later without APS5_METAL_NO_MESH)");
        if (tessellationPath && indirect != nullptr) throw Graphics::UnrenderableDraw("AGC graphics: Metal reads the patch count of a tessellated draw on the CPU, so indirect tessellated draws are not drawn");
        id<MTLComputePipelineState> localKernel = nil;
        id<MTLComputePipelineState> hullKernel = nil;
        std::uint32_t patches = 0;
        if (tessellationPath) {
            const auto& tess = *graphics.stages.tessellation;
            if (tess.inputControlPoints == 0u || tess.outputControlPoints == 0u) throw std::runtime_error("AGC graphics: Metal tessellated draw has no control points");
            patches = params.indexCount / tess.inputControlPoints;
            if (patches == 0u) return;
            if (patches > MeshGroupLimit || params.instanceCount > MeshGroupLimit || static_cast<std::uint64_t>(patches) * params.instanceCount > MeshGroupLimit) throw Graphics::UnrenderableDraw("AGC graphics: Metal tessellated draw exceeds the threadgroup count limit");
            if (local->program->workgroupMemoryDwords != 0u || hull->program->workgroupMemoryDwords != 0u) throw Graphics::UnrenderableDraw("AGC graphics: Metal tessellation kernels cannot use device-memory LDS");
            std::vector<Metal::FunctionConstant> formats;
            for (const auto& attribute : local->program->vertexAttributes) formats.push_back({ShaderRecompiler::MetalAbi::LocalFetchFormatConstant + attribute.location, static_cast<std::uint32_t>(NativeVertexFormat(Graphics::DecodeVertexFormat(attribute).format)), false});
            localKernel = pipeline(*local->program, {}, formats);
            hullKernel = pipeline(*hull->program);
        }
        const auto translated = Metal::TranslateState(mesh != nullptr ? MeshDrawState(graphics) : tessellationPath ? TessellationDrawState(graphics) : rectPath ? RectListDrawState(graphics) : graphics, HasFlatInputs(shaders));
        if (translated.rejection != nullptr) throw Graphics::UnrenderableDraw(std::string("AGC graphics: ") + translated.rejection + " (topology " + std::to_string(static_cast<int>(graphics.topology)) + ")");
        if (translated.cullsEverything) return;
        if (translated.pipeline.sampleCount > 1) {
            if (const auto rejection = MultisampleRejection(graphics)) throw Graphics::UnrenderableDraw("AGC graphics: " + *rejection);
            if (![native supportsTextureSampleCount:translated.pipeline.sampleCount]) throw Graphics::UnrenderableDraw("AGC graphics: this Metal device cannot render " + std::to_string(translated.pipeline.sampleCount) + " samples per pixel");
        }
        const bool profiling = cpuProfileEnabled();
        auto phaseAt = profiling ? std::chrono::steady_clock::now() : std::chrono::steady_clock::time_point{};
        std::array<std::uint64_t, DrawPhases> phases{};
        const auto lap = [&](std::size_t phase) {
            if (!profiling) return;
            const auto now = std::chrono::steady_clock::now();
            phases[phase] += static_cast<std::uint64_t>(std::chrono::duration_cast<std::chrono::nanoseconds>(now - phaseAt).count());
            phaseAt = now;
        };
        @autoreleasepool {
            std::lock_guard lock(mutex);
            if (!openLabels.empty()) {
                const auto now = std::chrono::steady_clock::now();
                if (now - openLabelsSince >= openLabelDeadline()) flush(false);
                else openLabelsActive = now;
            }
            lap(0);
            const EncodingScope encoding;
            registry->Refresh();
            begin();
            std::uint64_t indirectAddress = 0;
            std::uint32_t indirectStride = 0;
            std::uint64_t meshArgumentAddress = 0;
            bool meshRestart = false;
            if (mesh != nullptr) meshArgumentAddress = meshArguments(graphics, params, snapshots, meshRestart);
            else if (indirect != nullptr) indirectAddress = indirectArguments(*indirect, snapshots, indirectStride);
            const auto& vertexSource = rectPath || tessellationPath ? wrappedSource(*front->program, tessellationPath) : stageSource(*front->program);
            const auto rectIndices = rectPath && params.indexed ? resolve(params.indexAddress, static_cast<std::uint64_t>(params.indexCount) * params.indexSize, false, snapshots, nullptr, false) : 0ull;
            std::uint64_t rectRecords = 0;
            std::uint32_t rectGroups = 0;
            if (rectPath && indirect != nullptr) {
                rectRecords = rectArguments(params, indirectAddress, indirectStride, rectIndices, vertexSource.rects);
            } else if (rectPath) {
                const auto rects = params.indexCount / 3u;
                if (rects == 0u) return;
                rectGroups = (rects + vertexSource.rects - 1u) / vertexSource.rects;
                if (rectGroups > MeshGroupLimit || params.instanceCount > MeshGroupLimit || static_cast<std::uint64_t>(rectGroups) * params.instanceCount > MeshGroupLimit) throw Graphics::UnrenderableDraw("AGC graphics: Metal rect-list draw exceeds the threadgroup count limit");
            }
            Metal::RenderPipelineRequest request;
            request.state = translated.pipeline;
            request.vertexLibrary = librarySource(vertexSource, mesh != nullptr ? "AnyPS5 guest mesh" : tessellationPath ? "AnyPS5 guest tessellation" : rectPath ? "AnyPS5 guest rect list" : "AnyPS5 guest vertex");
            request.vertexFunction = std::string(ShaderRecompiler::MslEntryPoint);
            request.vertexConstants = vertexSource.constants;
            if (mesh != nullptr) {
                if (!vertexSource.layout || vertexSource.layout->kind != ShaderRecompiler::MslGeometryKind::Mesh || vertexSource.layout->meshThreads == 0u) throw std::runtime_error("AGC graphics: the Metal mesh stage has no mesh layout");
                request.mesh = true;
                request.meshThreads = vertexSource.layout->meshThreads;
            } else if (rectPath || tessellationPath) {
                request.mesh = true;
                request.meshThreads = vertexSource.meshThreads;
            }
            if (tessellationPath) {
                request.objectFunction = std::string(ShaderRecompiler::MslTessellationObjectEntryPoint);
                request.objectThreads = 1u;
                request.payloadBytes = vertexSource.payloadBytes;
                request.meshGroupsPerGrid = vertexSource.meshGroups;
            }
            if (fragment != nullptr) {
                const auto& fragmentSource = stageSource(*fragment->program);
                request.fragmentLibrary = librarySource(fragmentSource, "AnyPS5 guest pixel");
                request.fragmentFunction = std::string(ShaderRecompiler::MslEntryPoint);
                request.fragmentConstants = fragmentSource.constants;
            }
            request.label = "AnyPS5 guest draw";
            request.priority = Metal::CompilePriority::Urgent;
            struct VertexFetch {
                std::uint64_t address;
                std::uint64_t extent;
                std::uint32_t packed;
                bool fetched;
                std::uint32_t location;
                std::uint32_t stride;
                std::uint32_t records;
            };
            std::vector<VertexFetch> vertexFetches;
            const auto* fetching = tessellationPath ? local : mesh != nullptr ? nullptr : vertex;
            const bool fetchTablePath = rectPath || tessellationPath;
            for (const auto& attribute : fetching == nullptr ? std::span<const ShaderRecompiler::VertexAttribute>{} : std::span(fetching->program->vertexAttributes)) {
                const auto decoded = Graphics::DecodeVertexFormat(attribute);
                const auto format = NativeVertexFormat(decoded.format);
                if (format == MTLVertexFormatInvalid) throw std::runtime_error("AGC graphics: vertex format " + std::to_string(static_cast<int>(decoded.format)) + " has no Metal vertex format");
                const auto buffer = FirstVertexBuffer + static_cast<std::uint32_t>(vertexFetches.size());
                if (buffer >= RenderSlots) throw std::runtime_error("AGC graphics: Metal draw has more vertex streams than buffer slots");
                const auto packed = (decoded.bytes + 3u) & ~3u;
                if (rectPath) {
                    request.vertexConstants.push_back({ShaderRecompiler::MetalAbi::LocalFetchFormatConstant + attribute.location, static_cast<std::uint32_t>(format), false});
                } else if (!tessellationPath) {
                    request.vertexAttributes.push_back({attribute.location, static_cast<std::uint32_t>(format), buffer, 0});
                }
                if (Graphics::NullVertexDescriptor(attribute) || Graphics::VertexFetchOutOfRange(attribute) || attribute.resource.fields[2] == 0u) {
                    if (!fetchTablePath) request.vertexBuffers.push_back({buffer, packed, Metal::VertexStep::Constant});
                    vertexFetches.push_back({0u, 0u, packed, false, attribute.location, 0u, 0x7fffffffu});
                    continue;
                }
                const auto& fields = attribute.resource.fields;
                const auto stride = (fields[1] >> 16u) & 0x3fffu;
                const auto address = fields[0] | (static_cast<std::uint64_t>(fields[1] & 0xffffu) << 32u);
                if (stride % 4u != 0u) throw std::runtime_error("AGC graphics: Metal vertex stride " + std::to_string(stride) + " is not a multiple of four");
                const auto step = stride == 0u ? Metal::VertexStep::Constant : attribute.fetchIndex == 0u ? Metal::VertexStep::Vertex : Metal::VertexStep::Instance;
                if (!fetchTablePath) request.vertexBuffers.push_back({buffer, stride == 0u ? packed : stride, step});
                const auto records = step == Metal::VertexStep::Constant ? 0x7fffffffu : std::min<std::uint32_t>(attribute.resource.fields[2], 0x7fffffffu) | (step == Metal::VertexStep::Instance ? ShaderRecompiler::MetalAbi::PerInstanceFetch : 0u);
                vertexFetches.push_back({address, Graphics::VertexBufferExtent(attribute), packed, true, attribute.location, stride, records});
            }
            awaitRenderPipeline(request);
            std::vector<std::uint64_t> vertexBuffers;
            for (const auto& fetch : vertexFetches) {
                if (!fetch.fetched) {
                    vertexBuffers.push_back(uploadBytes(nullptr, 0, std::max<std::size_t>(fetch.packed, 16u)));
                    continue;
                }
                const auto resolved = resolve(fetch.address, fetch.extent, false, snapshots);
                if (resolved % 4u != 0u) throw std::runtime_error("AGC graphics: Metal vertex buffer address is not four-byte aligned");
                vertexBuffers.push_back(resolved);
            }
            std::uint64_t fetchTable = 0;
            if (fetchTablePath) {
                std::vector<ShaderRecompiler::MetalAbi::VertexFetchEntry> entries;
                for (std::size_t index = 0; index < vertexFetches.size(); ++index) {
                    const auto& fetch = vertexFetches[index];
                    if (entries.size() <= fetch.location) entries.resize(fetch.location + 1u, ShaderRecompiler::MetalAbi::VertexFetchEntry{0u, 0u, 0u});
                    entries[fetch.location] = {vertexBuffers[index], fetch.stride, fetch.records};
                }
                fetchTable = uploadBytes(entries.data(), entries.size() * sizeof(entries[0]));
                vertexBuffers.clear();
            }
            void* pipelineState = renderPipeline(request);
            lap(1);

            std::array<std::uint64_t, ArgumentSlots> vertexSlots{};
            std::array<std::uint64_t, ArgumentSlots> fragmentSlots{};
            std::vector<ImageUse> uses;
            if (mesh != nullptr) {
                const auto firstVertex = indirect != nullptr ? indirect->vertexConstant : params.firstVertex;
                const auto firstInstance = indirect != nullptr ? indirect->instanceConstant : params.firstInstance;
                const std::array<std::uint32_t, ShaderRecompiler::MeshDrawPushBytes / 4> words{params.indexCount, firstVertex, firstInstance, params.indexed ? params.indexSize | (meshRestart ? ShaderRecompiler::MeshIndexRestartTable : 0u) : 0u, static_cast<std::uint32_t>(meshArgumentAddress), static_cast<std::uint32_t>(meshArgumentAddress >> 32u)};
                bindStage(*mesh->program, snapshots, vertexSlots, uses, nullptr, &words);
            } else {
                bindStage(*front->program, snapshots, vertexSlots, uses, &graphics.depthRemap);
            }
            if (fragment != nullptr) bindStage(*fragment->program, snapshots, fragmentSlots, uses);
            std::uint64_t geometryAddress = 0;
            if (tessellationPath) geometryAddress = tessellate(*local->program, *hull->program, localKernel, hullKernel, graphics, params, patches, fetchTable, snapshots);
            lap(2);

            std::array<ColorAttachment, Metal::MaxColorAttachments> colors{};
            std::vector<std::pair<CachedSurface*, Graphics::GuestTextureResource>> targets;
            std::vector<std::uint64_t> key;
            std::uint32_t width = graphics.renderExtent.width;
            std::uint32_t height = graphics.renderExtent.height;
            for (const auto& color : graphics.colors) {
                if (color.exportIndex >= request.state.colorCount) continue;
                const auto format = request.state.colors[color.exportIndex].format;
                if (format == Metal::PixelFormat::Invalid) continue;
                auto resource = Graphics::SurfaceForTarget(color);
                if (color.samples > 1u) {
                    resource.dimension = Graphics::TextureDimension::k2DMsaa;
                    resource.samples = color.samples;
                    resource.allocatedMipCount = 1u;
                }
                const auto [surface, info, layers] = surfaceFor(resource);
                Metal::TextureHandle handle = surface->texture;
                if (handle.pixelFormat != format) {
                    Metal::ViewInfo view;
                    view.pixelFormat = format;
                    view.kind = info.kind;
                    view.levelCount = info.mipLevels;
                    view.sliceCount = info.kind == Metal::TextureKind::Tex3D ? 1u : layers;
                    handle = viewOf(*surface, view);
                }
                id<MTLTexture> texture = (__bridge id<MTLTexture>)handle.texture;
                const auto level = std::min(color.mip, info.mipLevels - 1u);
                const auto plane = info.kind == Metal::TextureKind::Tex3D ? color.depthSlice : 0u;
                colors[color.exportIndex] = {texture, level, plane};
                width = std::min<std::uint32_t>(width, std::max<std::uint32_t>(static_cast<std::uint32_t>(texture.width) >> level, 1u));
                height = std::min<std::uint32_t>(height, std::max<std::uint32_t>(static_cast<std::uint32_t>(texture.height) >> level, 1u));
                targets.emplace_back(surface, resource);
                key.push_back(reinterpret_cast<std::uintptr_t>(handle.texture));
                key.push_back(static_cast<std::uint64_t>(color.exportIndex) | static_cast<std::uint64_t>(level) << 8u | static_cast<std::uint64_t>(plane) << 16u);
            }
            DepthSurface* depth = nullptr;
            const bool stencil = request.state.stencilFormat != Metal::PixelFormat::Invalid;
            if (graphics.depth && request.state.depthFormat != Metal::PixelFormat::Invalid) {
                depth = &depthSurface(*graphics.depth, request.state.depthFormat);
                width = std::min<std::uint32_t>(width, static_cast<std::uint32_t>(depth->texture.width));
                height = std::min<std::uint32_t>(height, static_cast<std::uint32_t>(depth->texture.height));
                key.push_back(reinterpret_cast<std::uintptr_t>((__bridge void*)depth->texture));
            }
            if (width == 0 || height == 0) return;
            key.push_back(static_cast<std::uint64_t>(width) | static_cast<std::uint64_t>(height) << 32u);
            const auto samplePositions = GuestSamplePositions(graphics);
            key.push_back(translated.pipeline.sampleCount);
            for (const auto& position : samplePositions) {
                std::uint64_t packed = 0;
                std::memcpy(&packed, &position, sizeof(packed));
                key.push_back(packed);
            }
            lap(3);

            if (depth != nullptr && graphics.depth && !(render != nil && key == passKey)) ScanHtile(*depth, *graphics.depth);
            const bool reuse = render != nil && key == passKey && (depth == nullptr || (depth->initialized && (!stencil || depth->stencilInitialized)));
            std::vector<ImageUse> loads;
            if (!reuse) {
                loads = uses;
                for (auto& [surface, resource] : targets) {
                    if (surface->dirty || surface->scaled) continue;
                    surface->resource = resource;
                    surface->address = resolve(resource.baseAddress, Graphics::DescribeSurface(resource).guestBytes, true, {}, surface);
                    if (resource.dimension != Graphics::TextureDimension::k2DMsaa) loads.push_back({surface, resource, surface->address, false});
                }
            }
            if (!reuse && depth != nullptr && graphics.depth) importDepth(*depth, *graphics.depth);
            if (!reuse || needsUpload(uses)) {
                const auto& pending = reuse ? uses : loads;
                if (needsUpload(pending)) {
                    auto compute = computeEncoder();
                    [compute barrierAfterEncoderStages:MTLStageDispatch | MTLStageBlit beforeEncoderStages:MTLStageDispatch | MTLStageBlit visibilityOptions:MTL4VisibilityOptionDevice];
                    encodeUploads(compute, pending);
                }
                openPass(colors, depth, graphics.depth ? &*graphics.depth : nullptr, stencil, width, height, std::move(key), samplePositions, translated.pipeline.sampleCount);
            }
            lap(4);

            auto dynamic = translated.dynamic;
            for (const auto& [surface, resource] : targets) {
                if (!surface->scaled) continue;
                auto& v = dynamic.viewport;
                v.originX *= surface->scaleX;
                v.originY *= surface->scaleY;
                v.width *= surface->scaleX;
                v.height *= surface->scaleY;
                auto& r = dynamic.scissor;
                const auto x1 = static_cast<std::uint32_t>(std::ceil(static_cast<double>(r.x + std::min<std::uint64_t>(r.width, 0xffffffffull - r.x)) * surface->scaleX));
                const auto y1 = static_cast<std::uint32_t>(std::ceil(static_cast<double>(r.y + std::min<std::uint64_t>(r.height, 0xffffffffull - r.y)) * surface->scaleY));
                r.x = static_cast<std::uint32_t>(static_cast<double>(r.x) * surface->scaleX);
                r.y = static_cast<std::uint32_t>(static_cast<double>(r.y) * surface->scaleY);
                r.width = x1 > r.x ? x1 - r.x : 0u;
                r.height = y1 > r.y ? y1 - r.y : 0u;
                break;
            }
            if (Trace() && depth != nullptr) std::fprintf(stderr, "[metal] draw depth: viewport %.1f,%.1f %.1fx%.1f znear %f zfar %f clip %d remap mode %u scale %f offset %f test %d write %d compare %d\n", dynamic.viewport.originX, dynamic.viewport.originY, dynamic.viewport.width, dynamic.viewport.height, dynamic.viewport.znear, dynamic.viewport.zfar, static_cast<int>(dynamic.depthClip), static_cast<unsigned>(graphics.depthRemap.mode), graphics.depthRemap.scale, graphics.depthRemap.offset, graphics.depthTest ? 1 : 0, graphics.depthWrite ? 1 : 0, static_cast<int>(graphics.depthCompare));
            dynamic.scissor.x = std::min(dynamic.scissor.x, passWidth);
            dynamic.scissor.y = std::min(dynamic.scissor.y, passHeight);
            dynamic.scissor.width = std::min(dynamic.scissor.width, passWidth - dynamic.scissor.x);
            dynamic.scissor.height = std::min(dynamic.scissor.height, passHeight - dynamic.scissor.y);
            if (dynamic.scissor.width == 0 || dynamic.scissor.height == 0) return;
            if (pipelineState != boundPipeline) {
                [render setRenderPipelineState:(__bridge id<MTLRenderPipelineState>)pipelineState];
                boundPipeline = pipelineState;
            }
            if (depth != nullptr) {
                void* depthStencil = pipelineCache().DepthStencil(translated.depthStencil);
                if (depthStencil != boundDepthStencil) {
                    [render setDepthStencilState:(__bridge id<MTLDepthStencilState>)depthStencil];
                    boundDepthStencil = depthStencil;
                }
            }
            applyDynamic(dynamic);
            for (std::uint32_t slot = 0; slot < ArgumentSlots; ++slot) {
                if (vertexSlots[slot] != 0) [vertexTable setAddress:vertexSlots[slot] atIndex:slot];
                if (fragmentSlots[slot] != 0) [fragmentTable setAddress:fragmentSlots[slot] atIndex:slot];
            }
            for (std::size_t index = 0; index < vertexBuffers.size(); ++index) [vertexTable setAddress:vertexBuffers[index] atIndex:FirstVertexBuffer + index];
            const auto primitive = static_cast<MTLPrimitiveType>(translated.primitive);
            if (rectPath) {
                [vertexTable setAddress:fetchTable atIndex:ShaderRecompiler::MetalAbi::VertexFetchSlot];
                const auto threads = MTLSizeMake(request.meshThreads, 1, 1);
                if (indirect != nullptr) {
                    for (std::uint32_t record = 0; record < indirect->count; ++record) {
                        const auto arguments = rectRecords + static_cast<std::uint64_t>(record) * 48u;
                        [vertexTable setAddress:arguments + 16u atIndex:ShaderRecompiler::MetalAbi::GeometrySlot];
                        [render drawMeshThreadgroupsWithIndirectBuffer:arguments threadsPerObjectThreadgroup:MTLSizeMake(1, 1, 1) threadsPerMeshThreadgroup:threads];
                    }
                } else {
                    const ShaderRecompiler::MetalAbi::RectDrawParameters rect{rectIndices, params.indexed ? params.indexSize : 0u, params.indexCount / 3u, 0u, static_cast<std::int32_t>(params.firstVertex), params.firstInstance, 0u};
                    [vertexTable setAddress:uploadBytes(&rect, sizeof(rect)) atIndex:ShaderRecompiler::MetalAbi::GeometrySlot];
                    [render drawMeshThreadgroups:MTLSizeMake(rectGroups, params.instanceCount, 1) threadsPerObjectThreadgroup:MTLSizeMake(1, 1, 1) threadsPerMeshThreadgroup:threads];
                }
            } else if (tessellationPath) {
                [vertexTable setAddress:geometryAddress atIndex:ShaderRecompiler::MetalAbi::GeometrySlot];
                [render drawMeshThreadgroups:MTLSizeMake(patches, params.instanceCount, 1) threadsPerObjectThreadgroup:MTLSizeMake(1, 1, 1) threadsPerMeshThreadgroup:MTLSizeMake(request.meshThreads, 1, 1)];
            } else if (mesh != nullptr) {
                ShaderRecompiler::MetalAbi::GeometryParameters geometry{};
                geometry.meshArguments = meshArgumentAddress;
                geometry.instanceCount = params.instanceCount;
                geometry.baseInstance = params.firstInstance;
                [vertexTable setAddress:uploadBytes(&geometry, sizeof(geometry)) atIndex:ShaderRecompiler::MetalAbi::GeometrySlot];
                const auto threads = MTLSizeMake(request.meshThreads, 1, 1);
                if (indirect != nullptr) [render drawMeshThreadgroupsWithIndirectBuffer:meshArgumentAddress threadsPerObjectThreadgroup:MTLSizeMake(1, 1, 1) threadsPerMeshThreadgroup:threads];
                else [render drawMeshThreadgroups:MTLSizeMake(meshGroups, params.instanceCount, 1) threadsPerObjectThreadgroup:MTLSizeMake(1, 1, 1) threadsPerMeshThreadgroup:threads];
            } else if (indirect != nullptr) {
                const auto bytes = static_cast<std::uint64_t>(params.indexCount) * params.indexSize;
                const auto indices = params.indexed ? resolve(params.indexAddress, bytes, false, snapshots, nullptr, false) : 0ull;
                for (std::uint32_t record = 0; record < indirect->count; ++record) {
                    const auto arguments = indirectAddress + static_cast<std::uint64_t>(record) * indirectStride;
                    if (params.indexed) [render drawIndexedPrimitives:primitive indexType:params.indexSize == 2u ? MTLIndexTypeUInt16 : MTLIndexTypeUInt32 indexBuffer:indices indexBufferLength:bytes indirectBuffer:arguments];
                    else [render drawPrimitives:primitive indirectBuffer:arguments];
                }
            } else if (params.indexed) {
                const auto bytes = static_cast<std::uint64_t>(params.indexCount) * params.indexSize;
                const auto indices = provoking ? uploadBytes(provoking->list.data(), bytes, bytes) : resolve(params.indexAddress, bytes, false, snapshots, nullptr, false);
                [render drawIndexedPrimitives:primitive indexCount:params.indexCount indexType:params.indexSize == 2u ? MTLIndexTypeUInt16 : MTLIndexTypeUInt32 indexBuffer:indices indexBufferLength:bytes instanceCount:params.instanceCount baseVertex:static_cast<NSInteger>(params.firstVertex) baseInstance:params.firstInstance];
            } else {
                [render drawPrimitives:primitive vertexStart:params.firstVertex vertexCount:params.indexCount instanceCount:params.instanceCount baseInstance:params.firstInstance];
            }
            lap(5);
            for (auto& [surface, resource] : targets) {
                surface->validEpoch = epoch;
                surface->drawnFrame = scanoutFrames;
                if (surface->dirty) continue;
                surface->guestAddress = resource.baseAddress;
                surface->guestBytes = Graphics::DescribeSurface(resource).guestBytes;
                if (surface->scaled) continue;
                surface->dirty = true;
                dirtySurfaces.push_back(surface);
            }
            if (depth != nullptr && (graphics.depthWrite || (stencil && graphics.stencilTest)) && !depth->dirty && graphics.depth->samples == 1u) markDepthDirty(*depth, *graphics.depth);
            ++recordedSinceSubmit;
            ++cbDraws;
            if (gpuTimeEnabled()) {
                char text[320];
                int used = std::snprintf(text, sizeof(text), "last draw: pass %ux%u, %u colors, depth %d, prim %u, %u indices x %u, viewport %.0fx%.0f, scissor %ux%u, vs %08llx ps %08llx, images", passWidth, passHeight, static_cast<unsigned>(targets.size()), depth != nullptr ? 1 : 0, static_cast<unsigned>(translated.primitive), params.indexCount, params.instanceCount, dynamic.viewport.width, dynamic.viewport.height, dynamic.scissor.width, dynamic.scissor.height, static_cast<unsigned long long>(front->program->msl.ContentHash().low & 0xffffffffull), static_cast<unsigned long long>(fragment != nullptr ? fragment->program->msl.ContentHash().low & 0xffffffffull : 0ull));
                for (std::size_t index = 0; index < uses.size() && index < 6 && used > 0 && used < static_cast<int>(sizeof(text)); ++index) used += std::snprintf(text + used, sizeof(text) - static_cast<std::size_t>(used), " %ux%u", uses[index].resource.width, uses[index].resource.height);
                cbLastDraw = text;
            }
            draws.fetch_add(1, std::memory_order_relaxed);
            if (profiling) {
                lap(6);
                for (std::size_t phase = 0; phase < DrawPhases; ++phase) drawPhaseNs[phase] += phases[phase];
                ++drawPhaseDraws;
            }
        }
    }
};

VulkanDevice::VulkanDevice(const PresentationWindow* window) : VulkanDevice(window, false) {}

VulkanDevice::VulkanDevice(CompileOnly) : VulkanDevice(nullptr, true) {}

VulkanDevice::VulkanDevice(const PresentationWindow* window, bool compileOnly) : state(std::make_unique<State>()), serial(0) {
    static std::atomic<std::uint64_t> serials{0};
    serial = serials.fetch_add(1, std::memory_order_relaxed) + 1;
    @autoreleasepool {
        auto& s = *state;
        s.compileOnly = compileOnly;
        std::string failure;
        s.device = Metal::Device::Create(&failure);
        if (s.device == nullptr) throw std::runtime_error("AGC graphics: no usable Metal 4 device: " + failure);
        s.native = (__bridge id<MTLDevice>)s.device->NativeDevice();
        s.msl = BuildMslTarget(s.native, window != nullptr);
        s.target = ShaderRecompiler::MslFrontendTarget(s.msl);
        s.groupLimit = {0xffffffffu, 0xffffu, 0xffffu};
        ShaderRecompiler::SetDefaultShaderBackend(ShaderRecompiler::ShaderBackendKind::Msl, s.msl);
        if (compileOnly) return;
        s.sync = Metal::Sync::Create(*s.device, &failure);
        if (s.sync == nullptr) throw std::runtime_error("AGC graphics: Metal sync could not be created: " + failure);
        Metal::CompilerConfig config;
        config.abiVersion = ShaderRecompiler::MetalAbi::Version;
        s.compiler = Metal::MetalCompiler::Create(*s.device, config, &failure);
        if (s.compiler == nullptr) throw std::runtime_error("AGC graphics: Metal compiler could not be created: " + failure);
        s.registry = std::make_unique<Metal::GuestRegistrySync>(s.device->Guest());
        s.registry->Refresh();
        NSError* error = nil;
        MTL4ArgumentTableDescriptor* descriptor = [MTL4ArgumentTableDescriptor new];
        descriptor.maxBufferBindCount = std::max(ShaderRecompiler::MetalAbi::WorkgroupMemorySlot, ShaderRecompiler::MetalAbi::VertexFetchSlot) + 1u;
        s.table = [s.native newArgumentTableWithDescriptor:descriptor error:&error];
        if (s.table == nil) throw std::runtime_error("AGC graphics: Metal argument table could not be created");
        descriptor.maxBufferBindCount = RenderSlots;
        s.vertexTable = [s.native newArgumentTableWithDescriptor:descriptor error:&error];
        s.fragmentTable = [s.native newArgumentTableWithDescriptor:descriptor error:&error];
        if (s.vertexTable == nil || s.fragmentTable == nil) throw std::runtime_error("AGC graphics: Metal render argument tables could not be created");
        s.fault = s.device->NewSharedBuffer(ShaderRecompiler::BdaAbi::FaultBufferBytes, "AnyPS5 fault buffer");
        if (!s.fault) throw std::runtime_error("AGC graphics: Metal fault buffer could not be allocated");
        std::memset(s.fault.contents, 0, ShaderRecompiler::BdaAbi::FaultBufferBytes);
        if (window != nullptr && window->context != nullptr) s.attachWindow(*window);
        {
            std::lock_guard lock(State::targetsMutex());
            State::targets().push_back(&s);
        }
        GuestMemory::SetFlushHook(&State::flushHook);
    }
}

VulkanDevice::~VulkanDevice() = default;

auto VulkanDevice::ReplayComputePipeline(const ShaderRecompiler::RecompileResult&, bool) -> bool { return false; }

auto VulkanDevice::WaitForPipelineJournalReplay() -> void {}

auto VulkanDevice::SavePipelineCache() -> void {}

auto VulkanDevice::SubmittedEpoch() const -> std::uint64_t {
    auto& s = *state;
    if (s.sync == nullptr) return 0;
    std::lock_guard lock(s.mutex);
    return s.lastSerial;
}

auto VulkanDevice::GpuCopyPossible(std::uint64_t, std::uint64_t, std::size_t) const -> bool { return false; }

auto VulkanDevice::HostSampleOrder(const Graphics::State&) const -> Graphics::SampleOrder { return {}; }

auto VulkanDevice::RealFramePending() const -> bool { return false; }

auto VulkanDevice::graphicsContext() const -> Graphics::Context {
    Graphics::Context context{};
    context.depthClamp = true;
    return context;
}

auto VulkanDevice::SealPassWriteOnly() -> void {}

auto VulkanDevice::AcquireRealImage() -> bool { return false; }

auto VulkanDevice::QueueRealFrame() -> void {}

auto VulkanDevice::WaitRecordedFor(std::uint64_t serial, std::uint64_t timeoutNanos) -> bool {
    if (serial == 0 || state->device == nullptr) return true;
    const auto milliseconds = std::min<std::uint64_t>((timeoutNanos + 999999u) / 1000000u, WaitTimeoutMs);
    return state->device->WaitSerial(Queue, serial, static_cast<std::uint32_t>(milliseconds));
}

auto VulkanDevice::ComputePipelinesCreated() const -> std::uint64_t { return state->pipelinesCreated.load(std::memory_order_relaxed); }

auto VulkanDevice::startJournalReplay() -> void {}

auto VulkanDevice::DeviceName() const -> std::string { return state->device->Limits().name; }

auto VulkanDevice::DriverInfo() const -> std::string { return "Metal 4"; }

auto VulkanDevice::CalibrateClock(double&, std::chrono::steady_clock::time_point&) const -> bool { return false; }

auto VulkanDevice::Target() const -> ShaderRecompiler::SpirvTarget { return state->target; }

auto VulkanDevice::ComputeTarget(std::uint32_t) const -> ShaderRecompiler::SpirvTarget { return state->target; }

auto VulkanDevice::ComputeFullSubgroups() const -> bool { return false; }

auto VulkanDevice::GeometryLimits() const -> std::optional<ShaderRecompiler::GeometryStageLimits> { return {}; }

auto VulkanDevice::MaxFragmentInputComponents() const -> std::uint32_t { return 124; }

auto VulkanDevice::WorkGroupCountLimit() const -> const std::uint32_t* { return state->groupLimit.data(); }

auto VulkanDevice::VendorId() const -> std::uint32_t { return 0x106b; }

auto VulkanDevice::MeshShaders() const -> bool { return state->msl.mesh.has_value(); }

auto VulkanDevice::NormalizeUnobservedViewportDepth(Graphics::State&, const ShaderRecompiler::ShaderPixelStageInfo&) const -> bool { return false; }

auto VulkanDevice::Device() const -> VkDevice { return VK_NULL_HANDLE; }

auto VulkanDevice::WaitIdle() -> void {
    auto& s = *state;
    if (s.sync == nullptr) return;
    std::lock_guard lock(s.mutex);
    s.writebackDirty();
    s.writebackDepths();
    s.flush();
    s.drain(s.lastSerial);
    for (const auto& [data, count] : s.depthProbes) {
        std::size_t nonzero = 0;
        for (std::size_t index = 0; index < count; ++index) nonzero += data[index] != 0.0f;
        std::fprintf(stderr, "[metal] depth export readback: first %f, %zu of %zu nonzero\n", data[0], nonzero, count);
    }
    s.depthProbes.clear();
}

auto VulkanDevice::PrepareForReplacement() -> void { WaitIdle(); }

auto VulkanDevice::ImportGuestMemory(const GuestAllocations::Mapped&, std::uint64_t, bool) -> bool {
    if (state->registry != nullptr) state->registry->Refresh();
    return true;
}

auto VulkanDevice::SubmitRecorded(bool reapFirst) -> void {
    auto& s = *state;
    if (s.sync == nullptr) return;
    std::lock_guard lock(s.mutex);
    if (reapFirst) s.reap();
    s.flush();
}

auto VulkanDevice::StoreIdleResults(bool reapFirst, const std::function<bool()>&) -> bool { SubmitRecorded(reapFirst); return false; }

auto VulkanDevice::CanWaitUnlocked() const -> bool { return true; }

auto VulkanDevice::SubmitAndEpoch() -> std::uint64_t {
    auto& s = *state;
    if (s.sync == nullptr) return 0;
    std::lock_guard lock(s.mutex);
    s.flush();
    return s.lastSerial > s.device->CompletedSerial(Queue) ? s.lastSerial : 0;
}

auto VulkanDevice::WaitRecorded(std::uint64_t value) -> void {
    if (value == 0 || state->device == nullptr) return;
    if (!state->device->WaitSerial(Queue, value, WaitTimeoutMs)) throw std::runtime_error("AGC graphics: Metal queue did not finish in time");
}

auto VulkanDevice::ReapRecorded(std::uint64_t value) -> void {
    auto& s = *state;
    if (s.sync == nullptr) return;
    std::lock_guard lock(s.mutex);
    s.complete(std::min(value, s.device->CompletedSerial(Queue)));
}

auto VulkanDevice::ReapRecorded() -> void {
    auto& s = *state;
    if (s.sync == nullptr) return;
    std::lock_guard lock(s.mutex);
    s.reap();
}

auto VulkanDevice::WriteLabelOnGpu(std::uint64_t address, std::span<const std::byte> bytes, std::uint64_t, std::uint32_t, bool) -> int {
    auto& s = *state;
    if (s.sync == nullptr || bytes.empty() || bytes.size() > Metal::Sync::MaxLabelBytes || address % 4 != 0 || bytes.size() % 4 != 0) return 4;
    std::lock_guard lock(s.mutex);
    if (GuestMemory::CurrentPacket().opcode != ReleaseMemOpcode || !GuestMemory::Accessible(reinterpret_cast<const void*>(address), bytes.size(), true)) return 3;
    s.reap();
    if (s.open) {
        const bool first = s.openLabels.empty();
        s.openLabelsActive = std::chrono::steady_clock::now();
        if (first) s.openLabelsSince = s.openLabelsActive;
        s.openLabels.push_back({address, std::vector<std::byte>(bytes.begin(), bytes.end())});
        s.noteWrite(address, bytes.size());
        s.labelsOnCompletion.fetch_add(1, std::memory_order_relaxed);
        if (first) s.armLabelTimer();
        return 0;
    }
    auto* completion = s.afterRecorded();
    if (completion == nullptr) {
        s.labelsOnCpu.fetch_add(1, std::memory_order_relaxed);
        return 1;
    }
    completion->labels.push_back({address, std::vector<std::byte>(bytes.begin(), bytes.end())});
    s.noteWrite(address, bytes.size(), s.completions.rbegin()->first);
    s.labelsOnCompletion.fetch_add(1, std::memory_order_relaxed);
    return 0;
}

auto VulkanDevice::AfterRecordedWork(std::function<void()> action, bool) -> bool {
    auto& s = *state;
    if (s.sync == nullptr) return false;
    std::lock_guard lock(s.mutex);
    auto* completion = s.afterRecorded();
    if (completion == nullptr) return false;
    completion->actions.push_back(std::move(action));
    s.actionsOnCompletion.fetch_add(1, std::memory_order_relaxed);
    return true;
}

auto VulkanDevice::PendingLabel(std::uint64_t, std::size_t, std::uint64_t, Graphics::Recorder::LabelRefusal*) const -> std::optional<Graphics::Recorder::LabelHit> { return {}; }

auto VulkanDevice::OpenWriteOverlaps(std::uint64_t address, std::size_t bytes) const -> bool {
    auto& s = *state;
    if (s.sync == nullptr) return false;
    std::lock_guard lock(s.mutex);
    return s.openWriteOverlaps(address, bytes);
}

auto VulkanDevice::RecordedWritesSettled(std::uint64_t, std::size_t) const -> bool {
    auto& s = *state;
    if (s.sync == nullptr) return true;
    std::lock_guard lock(s.mutex);
    s.reap();
    return s.completions.empty() && s.recordedSinceSubmit == 0;
}

auto VulkanDevice::SettleCompletions() -> void {
    auto& s = *state;
    if (s.sync == nullptr) return;
    std::lock_guard lock(s.mutex);
    if (!s.completions.empty()) s.drain(s.completions.rbegin()->first);
}

auto VulkanDevice::StoresPendingOver(std::uint64_t, std::size_t) const -> bool { return false; }

auto VulkanDevice::FillBuffer(std::uint64_t, std::size_t, std::span<const std::uint32_t, 4>) -> bool { return false; }

auto VulkanDevice::DumpSamplesOnGpu(std::uint64_t, std::uint32_t) -> bool { return false; }

auto VulkanDevice::CopyBuffer(std::uint64_t destination, std::uint64_t source, std::size_t bytes, std::size_t cpuMax, std::size_t, std::size_t, std::uint64_t, std::uint32_t, const CopyWriterNote&) -> CopyOutcome {
    CopyOutcome outcome{2, false, 0.0, CopyOutcome::None, false, false, 0.0, 0, 0, 0, false};
    if (bytes == 0) return outcome;
    if (bytes > cpuMax) {
        outcome.reason = CopyOutcome::Size;
        return outcome;
    }
    if (!state->copyWhenIdle(destination, source, bytes)) {
        outcome.reason = CopyOutcome::Reader;
        return outcome;
    }
    outcome.path = 0;
    return outcome;
}

auto VulkanDevice::CopyVerifyCounts() -> CopyVerification { return {}; }

auto VulkanDevice::CopyAliasCounts() -> CopyAliasing { return {}; }

auto VulkanDevice::ComputePipelineCounts() -> ComputePipelineCreation { return {GlobalComputePipelinesCreated().load(std::memory_order_relaxed), 0}; }

auto VulkanDevice::DispatchMoveCounts() -> DispatchMoveCount { return {}; }

auto VulkanDevice::ResolveMemory(std::uint64_t, std::size_t, bool) -> void {}

auto VulkanDevice::Window() const -> void* { return state->window; }

auto VulkanDevice::Resize(std::uint32_t width, std::uint32_t height) -> void {
    if (state->presenter != nullptr && width != 0 && height != 0) state->presenter->SetDrawableSize(width, height);
}

auto VulkanDevice::SelectDynamicRange(const DisplayBuffer*) -> void {}

auto VulkanDevice::Presentable() const -> bool { return state->presenter != nullptr; }

auto VulkanDevice::DualSrcBlend() const -> bool { return false; }

auto VulkanDevice::PrimitiveListRestart() const -> bool { return false; }

auto VulkanDevice::SamplerFilterMinmax() const -> bool { return false; }

auto VulkanDevice::ConservativeRasterization() const -> bool { return false; }

auto VulkanDevice::SubgroupStages() const -> VkShaderStageFlags { return VK_SHADER_STAGE_COMPUTE_BIT; }

auto VulkanDevice::ProvokingVertexLast() const -> bool { return false; }

auto VulkanDevice::GraphicsPipelineLibraries() const -> bool { return false; }

auto VulkanDevice::FlipInFlight() -> std::size_t { return 0; }

auto VulkanDevice::RetirePresents(std::size_t) -> double { return 0; }

auto VulkanDevice::PresentWaitsForSlots(const DisplayBuffer*) const -> bool { return false; }

auto VulkanDevice::AcquireImage() -> bool { return state->presenter != nullptr; }

auto VulkanDevice::PresentClear(std::uint32_t width, std::uint32_t height, bool opaque, const DisplayBuffer*) -> bool {
    auto& s = *state;
    if (s.presenter == nullptr) return false;
    std::vector<std::byte> pixels(static_cast<std::size_t>(width) * height * 4u);
    if (opaque) {
        for (std::size_t index = 3; index < pixels.size(); index += 4) pixels[index] = std::byte{0xff};
    }
    std::lock_guard lock(s.mutex);
    @autoreleasepool {
        s.settleForPresent();
        s.stagePresent(width, height, pixels);
    }
    return true;
}

auto VulkanDevice::PresentPixels(std::uint32_t width, std::uint32_t height, std::span<const std::byte> pixels) -> void {
    auto& s = *state;
    if (s.presenter == nullptr) return;
    std::lock_guard lock(s.mutex);
    @autoreleasepool {
        s.settleForPresent();
        s.stagePresent(width, height, pixels);
        s.presentPending();
    }
}

auto VulkanDevice::PresentDisplayBuffer(const DisplayBuffer& buffer, const DisplayBuffer*) -> bool {
    auto& s = *state;
    if (s.presenter == nullptr) return false;
    std::lock_guard lock(s.mutex);
    @autoreleasepool {
        if (GpuScanout(buffer)) {
            s.stageScanout(buffer);
            return true;
        }
        s.settleForPresent();
        const auto pixels = ReadDisplayBuffer(buffer);
        s.stagePresent(buffer.width, buffer.height, pixels);
    }
    return true;
}

auto VulkanDevice::FinishPresent() -> double {
    auto& s = *state;
    if (s.presenter == nullptr) return 0.0;
    @autoreleasepool {
        return s.presentPending();
    }
}

auto VulkanDevice::QueuePresent() -> void {}
auto VulkanDevice::PresentsOnOwnQueue() const -> bool { return false; }
auto VulkanDevice::HasComputePipeline(const ShaderRecompiler::RecompileResult&) const -> bool { return true; }
auto VulkanDevice::PrebuildComputePipeline(const ShaderRecompiler::RecompileResult&, std::uint64_t) -> void {}

auto VulkanDevice::FlipBatches(std::uint64_t& submissions, std::uint64_t& unsignaled) const -> void {
    submissions = 0;
    unsignaled = 0;
}

auto VulkanDevice::PresentCounts() -> PresentStatistics { return {}; }

auto VulkanDevice::PresyncCounts() -> PresyncStatistics { return {}; }

auto VulkanDevice::PrepareDispatch(const ShaderRecompiler::RecompileResult& shader, std::span<const Graphics::GuestMemorySnapshot>, std::uint64_t, std::uint64_t, std::optional<std::pair<std::uint64_t, std::size_t>>, const std::vector<ShaderRecompiler::RegisteredImageView>*, std::optional<std::uint64_t>) -> std::shared_ptr<PreparedDispatch> {
    ShaderRecompiler::RuntimeAbi::RequireVersion(shader.runtimeAbiVersion);
    if (shader.backend == ShaderRecompiler::ShaderBackendKind::Msl && !shader.msl.empty()) static_cast<void>(state->pipeline(shader));
    return {};
}

auto VulkanDevice::PreparePhaseMs(const PreparedDispatch&) -> std::span<const double, 5> {
    static constexpr double zeros[5] = {};
    return std::span<const double, 5>(zeros);
}

auto VulkanDevice::Dispatch(const ShaderRecompiler::RecompileResult& shader, std::uint32_t x, std::uint32_t y, std::uint32_t z, std::span<const Graphics::GuestMemorySnapshot> snapshots, std::uint64_t, std::shared_ptr<PreparedDispatch>, std::shared_ptr<const Recipe>*, std::optional<std::pair<std::uint64_t, std::size_t>>, const std::vector<ShaderRecompiler::RegisteredImageView>*, std::optional<std::uint64_t>) -> void {
    ShaderRecompiler::RuntimeAbi::RequireVersion(shader.runtimeAbiVersion);
    state->dispatch(shader, x, y, z, snapshots);
}

auto VulkanDevice::DispatchIndirect(const ShaderRecompiler::RecompileResult& shader, std::uint64_t arguments, std::span<const Graphics::GuestMemorySnapshot> snapshots, std::uint64_t, std::shared_ptr<PreparedDispatch>, std::shared_ptr<const Recipe>*, const std::array<std::uint32_t, 3>&, const std::vector<ShaderRecompiler::RegisteredImageView>*, std::optional<std::uint64_t>) -> IndirectOutcome {
    ShaderRecompiler::RuntimeAbi::RequireVersion(shader.runtimeAbiVersion);
    const auto started = std::chrono::steady_clock::now();
    WaitIdle();
    std::array<std::uint32_t, 3> groups{};
    std::memcpy(groups.data(), reinterpret_cast<const void*>(arguments), sizeof(groups));
    const auto readMs = std::chrono::duration<double, std::milli>(std::chrono::steady_clock::now() - started).count();
    const int reason = shader.workgroupMemoryDwords != 0 ? 8 : 0;
    const auto& limit = state->groupLimit;
    if (groups[0] > limit[0] || groups[1] > limit[1] || groups[2] > limit[2]) return {reason, readMs};
    state->dispatch(shader, groups[0], groups[1], groups[2], snapshots);
    return {reason, readMs};
}

auto VulkanDevice::PrepareRecipe(const std::shared_ptr<const Recipe>&, bool) -> std::shared_ptr<RecipeHit> { return {}; }

auto VulkanDevice::DispatchRecipe(const ShaderRecompiler::RecompileResult&, std::uint32_t, std::uint32_t, std::uint32_t, std::uint64_t, std::uint64_t, const std::shared_ptr<RecipeHit>&, IndirectOutcome&, const std::shared_ptr<PreparedDispatch>&, bool, const std::array<std::uint32_t, 3>&) -> RecipeOutcome { return RecipeOutcome::Rebuild; }

auto VulkanDevice::DispatchRecipes() -> bool { return false; }

auto VulkanDevice::VerifyRecipes() -> bool { return false; }

auto VulkanDevice::TemplateDataRefresh() -> bool { return false; }

auto VulkanDevice::NoteRecipe(RecipeEvent, bool) -> void {}

auto VulkanDevice::NoteRecipe(RecipeEvent, RecipeKind) -> void {}

auto VulkanDevice::NoteDrawRecipeMiss(DrawRecipePrecheck) -> void {}

auto VulkanDevice::Draw(const Graphics::State& graphics, const Pm4::DrawParameters& draw, std::span<const Graphics::CompiledShader> shaders, std::span<const Graphics::GuestMemorySnapshot> snapshots, std::shared_ptr<const DrawRecipe>*, const DrawTraceContext*, std::uint64_t, const std::vector<std::uint32_t>*, std::optional<std::uint64_t>) -> Graphics::DrawResult {
    for (const auto& shader : shaders) ShaderRecompiler::RuntimeAbi::RequireVersion(shader.program->runtimeAbiVersion);
    state->draw(graphics, draw, shaders, snapshots);
    return Graphics::DrawResult::Handled;
}

auto VulkanDevice::KnownDrawRejection(const Graphics::State& graphics, std::span<const Graphics::CompiledShader> shaders) const -> std::optional<std::string> { return DrawRejection(graphics, shaders); }

auto VulkanDevice::ColorMetadataPass(const Graphics::ColorMetadataPass&) -> void {}

auto VulkanDevice::DrawFromRecipe(const Graphics::State&, const Pm4::DrawParameters&, std::span<const Graphics::CompiledShader>, std::span<const Graphics::GuestMemorySnapshot>, const std::shared_ptr<const DrawRecipe>&, const DrawTraceContext*) -> RecipeOutcome { return RecipeOutcome::Rebuild; }

auto VulkanDevice::DrawIndirectSupport() const -> IndirectDrawSupport { return {true, false, false}; }

auto VulkanDevice::EnqueueDraw(const Graphics::State& graphics, const Pm4::DrawParameters& draw, std::span<const Graphics::CompiledShader> shaders, std::span<const Graphics::GuestMemorySnapshot> snapshots) -> void {
    for (const auto& shader : shaders) ShaderRecompiler::RuntimeAbi::RequireVersion(shader.program->runtimeAbiVersion);
    state->draw(graphics, draw, shaders, snapshots);
}

auto VulkanDevice::PrebuildGraphicsLibraries(const Graphics::ShaderStages&, std::span<const Graphics::CompiledShader>) -> bool { return false; }

}
