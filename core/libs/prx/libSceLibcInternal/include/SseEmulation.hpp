#ifndef CORE_LIBS_PRX_LIBSCELIBCINTERNAL_INCLUDE_SSEEMULATION_HPP
#define CORE_LIBS_PRX_LIBSCELIBCINTERNAL_INCLUDE_SSEEMULATION_HPP

// The subset of SSE2 that VectorAlgorithms.cpp uses, in plain C++ for hosts without it (native arm64).
// Lanes keep their bit patterns so compare masks and bitwise operations behave as on x86.
#include <bit>
#include <cstdint>
#include <cstring>

struct Packed4f {
    std::uint32_t lane[4];
};
struct Packed2d {
    std::uint64_t lane[2];
};

#define _MM_SHUFFLE(z, y, x, w) (((z) << 6) | ((y) << 4) | ((x) << 2) | (w))

namespace SseEmulation {

inline float F(std::uint32_t bits) { return std::bit_cast<float>(bits); }
inline double D(std::uint64_t bits) { return std::bit_cast<double>(bits); }
inline std::uint32_t Bits(float value) { return std::bit_cast<std::uint32_t>(value); }
inline std::uint64_t Bits(double value) { return std::bit_cast<std::uint64_t>(value); }

}

inline Packed4f _mm_set_ss(float value) { return {{SseEmulation::Bits(value), 0, 0, 0}}; }
inline Packed2d _mm_set_sd(double value) { return {{SseEmulation::Bits(value), 0}}; }
inline Packed4f _mm_load_ss(const float* address) { return _mm_set_ss(*address); }
inline Packed2d _mm_load_sd(const double* address) { Packed2d result{}; std::memcpy(&result.lane[0], address, sizeof(double)); return result; }
inline Packed4f _mm_loadu_ps(const float* address) { Packed4f result; std::memcpy(result.lane, address, sizeof(result.lane)); return result; }
inline Packed2d _mm_loadu_pd(const double* address) { Packed2d result; std::memcpy(result.lane, address, sizeof(result.lane)); return result; }
inline float _mm_cvtss_f32(Packed4f value) { return SseEmulation::F(value.lane[0]); }
inline double _mm_cvtsd_f64(Packed2d value) { return SseEmulation::D(value.lane[0]); }

inline Packed4f _mm_min_ps(Packed4f a, Packed4f b) {
    Packed4f r;
    for (int i = 0; i < 4; ++i) r.lane[i] = SseEmulation::F(a.lane[i]) < SseEmulation::F(b.lane[i]) ? a.lane[i] : b.lane[i];
    return r;
}
inline Packed4f _mm_max_ps(Packed4f a, Packed4f b) {
    Packed4f r;
    for (int i = 0; i < 4; ++i) r.lane[i] = SseEmulation::F(a.lane[i]) > SseEmulation::F(b.lane[i]) ? a.lane[i] : b.lane[i];
    return r;
}
inline Packed2d _mm_min_pd(Packed2d a, Packed2d b) {
    Packed2d r;
    for (int i = 0; i < 2; ++i) r.lane[i] = SseEmulation::D(a.lane[i]) < SseEmulation::D(b.lane[i]) ? a.lane[i] : b.lane[i];
    return r;
}
inline Packed2d _mm_max_pd(Packed2d a, Packed2d b) {
    Packed2d r;
    for (int i = 0; i < 2; ++i) r.lane[i] = SseEmulation::D(a.lane[i]) > SseEmulation::D(b.lane[i]) ? a.lane[i] : b.lane[i];
    return r;
}
inline Packed4f _mm_min_ss(Packed4f a, Packed4f b) { Packed4f r = a; r.lane[0] = _mm_min_ps(a, b).lane[0]; return r; }
inline Packed4f _mm_max_ss(Packed4f a, Packed4f b) { Packed4f r = a; r.lane[0] = _mm_max_ps(a, b).lane[0]; return r; }
inline Packed2d _mm_min_sd(Packed2d a, Packed2d b) { Packed2d r = a; r.lane[0] = _mm_min_pd(a, b).lane[0]; return r; }
inline Packed2d _mm_max_sd(Packed2d a, Packed2d b) { Packed2d r = a; r.lane[0] = _mm_max_pd(a, b).lane[0]; return r; }

#define _mm_shuffle_ps(a, b, imm) SseEmulation::ShuffleSingle((a), (b), (imm))
#define _mm_shuffle_pd(a, b, imm) SseEmulation::ShuffleDouble((a), (b), (imm))

namespace SseEmulation {

inline Packed4f ShuffleSingle(Packed4f a, Packed4f b, int imm) {
    return {{a.lane[imm & 3], a.lane[(imm >> 2) & 3], b.lane[(imm >> 4) & 3], b.lane[(imm >> 6) & 3]}};
}
inline Packed2d ShuffleDouble(Packed2d a, Packed2d b, int imm) { return {{a.lane[imm & 1], b.lane[(imm >> 1) & 1]}}; }

}

inline Packed2d _mm_unpackhi_pd(Packed2d a, Packed2d b) { return {{a.lane[1], b.lane[1]}}; }

inline Packed4f _mm_cmplt_ps(Packed4f a, Packed4f b) {
    Packed4f r;
    for (int i = 0; i < 4; ++i) r.lane[i] = SseEmulation::F(a.lane[i]) < SseEmulation::F(b.lane[i]) ? 0xffffffffu : 0u;
    return r;
}
inline Packed2d _mm_cmplt_pd(Packed2d a, Packed2d b) {
    Packed2d r;
    for (int i = 0; i < 2; ++i) r.lane[i] = SseEmulation::D(a.lane[i]) < SseEmulation::D(b.lane[i]) ? ~std::uint64_t{0} : 0u;
    return r;
}
inline Packed4f _mm_cmpeq_ps(Packed4f a, Packed4f b) {
    Packed4f r;
    for (int i = 0; i < 4; ++i) r.lane[i] = SseEmulation::F(a.lane[i]) == SseEmulation::F(b.lane[i]) ? 0xffffffffu : 0u;
    return r;
}
inline Packed2d _mm_cmpeq_pd(Packed2d a, Packed2d b) {
    Packed2d r;
    for (int i = 0; i < 2; ++i) r.lane[i] = SseEmulation::D(a.lane[i]) == SseEmulation::D(b.lane[i]) ? ~std::uint64_t{0} : 0u;
    return r;
}
inline Packed4f _mm_cmpnle_ss(Packed4f a, Packed4f b) {
    Packed4f r = a;
    r.lane[0] = !(SseEmulation::F(a.lane[0]) <= SseEmulation::F(b.lane[0])) ? 0xffffffffu : 0u;
    return r;
}
inline Packed2d _mm_cmpnle_sd(Packed2d a, Packed2d b) {
    Packed2d r = a;
    r.lane[0] = !(SseEmulation::D(a.lane[0]) <= SseEmulation::D(b.lane[0])) ? ~std::uint64_t{0} : 0u;
    return r;
}
inline int _mm_movemask_ps(Packed4f a) { return static_cast<int>((a.lane[0] >> 31) | ((a.lane[1] >> 31) << 1) | ((a.lane[2] >> 31) << 2) | ((a.lane[3] >> 31) << 3)); }
inline int _mm_movemask_pd(Packed2d a) { return static_cast<int>((a.lane[0] >> 63) | ((a.lane[1] >> 63) << 1)); }
inline int _mm_ucomigt_ss(Packed4f a, Packed4f b) { return SseEmulation::F(a.lane[0]) > SseEmulation::F(b.lane[0]); }
inline int _mm_ucomige_ss(Packed4f a, Packed4f b) { return SseEmulation::F(a.lane[0]) >= SseEmulation::F(b.lane[0]); }
inline int _mm_ucomigt_sd(Packed2d a, Packed2d b) { return SseEmulation::D(a.lane[0]) > SseEmulation::D(b.lane[0]); }
inline int _mm_ucomige_sd(Packed2d a, Packed2d b) { return SseEmulation::D(a.lane[0]) >= SseEmulation::D(b.lane[0]); }

inline Packed4f _mm_or_ps(Packed4f a, Packed4f b) { Packed4f r; for (int i = 0; i < 4; ++i) r.lane[i] = a.lane[i] | b.lane[i]; return r; }
inline Packed4f _mm_and_ps(Packed4f a, Packed4f b) { Packed4f r; for (int i = 0; i < 4; ++i) r.lane[i] = a.lane[i] & b.lane[i]; return r; }
inline Packed4f _mm_andnot_ps(Packed4f a, Packed4f b) { Packed4f r; for (int i = 0; i < 4; ++i) r.lane[i] = ~a.lane[i] & b.lane[i]; return r; }
inline Packed2d _mm_or_pd(Packed2d a, Packed2d b) { return {{a.lane[0] | b.lane[0], a.lane[1] | b.lane[1]}}; }
inline Packed2d _mm_and_pd(Packed2d a, Packed2d b) { return {{a.lane[0] & b.lane[0], a.lane[1] & b.lane[1]}}; }
inline Packed2d _mm_andnot_pd(Packed2d a, Packed2d b) { return {{~a.lane[0] & b.lane[0], ~a.lane[1] & b.lane[1]}}; }

#endif
