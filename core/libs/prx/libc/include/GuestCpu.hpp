#ifndef CORE_LIBS_PRX_LIBC_INCLUDE_GUESTCPU_HPP
#define CORE_LIBS_PRX_LIBC_INCLUDE_GUESTCPU_HPP

#include <array>
#include <cstdint>

#if defined(__x86_64__)

#include <x86intrin.h>
#include <xmmintrin.h>

namespace GuestCpu {

inline std::uint64_t ReadTsc() { return __rdtsc(); }

inline std::array<std::uint32_t, 4> Cpuid(const std::uint32_t leaf, const std::uint32_t subleaf) {
    std::uint32_t eax;
    std::uint32_t ebx;
    std::uint32_t ecx;
    std::uint32_t edx;
    asm volatile("cpuid" : "=a"(eax), "=b"(ebx), "=c"(ecx), "=d"(edx) : "0"(leaf), "2"(subleaf));
    return {eax, ebx, ecx, edx};
}

inline std::uint64_t Xgetbv(const std::uint32_t index) {
    std::uint32_t low;
    std::uint32_t high;
    asm volatile("xgetbv" : "=a"(low), "=d"(high) : "c"(index));
    return (static_cast<std::uint64_t>(high) << 32) | low;
}

inline std::uint32_t Mxcsr() { return _mm_getcsr(); }
inline void SetMxcsr(const std::uint32_t value) { _mm_setcsr(value); }

inline std::uint16_t X87Control() {
    std::uint16_t control;
    asm volatile("fnstcw %0" : "=m"(control));
    return control;
}

inline void SetX87Control(const std::uint16_t value) {
    asm volatile("fldcw %0" : : "m"(value));
}

inline std::uint16_t X87Status() {
    std::uint16_t status;
    asm volatile("fnstsw %0" : "=am"(status));
    return status;
}

inline void SetX87Status(const std::uint16_t value) {
    std::array<std::uint32_t, 7> environment;
    asm volatile("fnstenv %0" : "=m"(environment));
    environment[1] = (environment[1] & 0xffff0000u) | value;
    asm volatile("fldenv %0" : : "m"(environment));
}

inline void X87ClearExceptions() { asm volatile("fnclex"); }
inline void X87Wait() { asm volatile("fwait"); }

template<typename T>
inline T X87Scale(const T value, const int exponent) {
    long double result;
    asm volatile("fscale" : "=t"(result) : "0"(value), "u"(static_cast<long double>(exponent)));
    return static_cast<T>(result);
}

inline std::uint32_t MxcsrMask() {
    alignas(16) std::array<std::uint32_t, 128> state;
    asm volatile("fxsave %0" : "=m"(state));
    return state[7] != 0 ? state[7] : 0xffbfu;
}

inline std::array<std::uint32_t, 7> X87Environment() {
    std::array<std::uint32_t, 7> environment;
    asm volatile("fnstenv %0\n\tfldcw %0" : "+m"(environment));
    return environment;
}

inline void SetX87Environment(const std::array<std::uint32_t, 7>& environment) {
    asm volatile("fldenv %0" : : "m"(environment) : "st", "st(1)", "st(2)", "st(3)", "st(4)", "st(5)", "st(6)", "st(7)");
}

inline void RaiseInvalidForSignalingNan(const float value) {
    volatile int unordered = _mm_ucomieq_ss(_mm_set_ss(value), _mm_setzero_ps());
    (void)unordered;
}

}

#elif defined(__aarch64__)

#include <cmath>
#include <cstring>

#include "prx/libc/include/GuestFpState.hpp"

namespace GuestCpu {

inline std::uint64_t ReadTsc() {
    std::uint64_t value;
    asm volatile("mrs %0, cntvct_el0" : "=r"(value));
    return value;
}

inline std::array<std::uint32_t, 4> Cpuid(const std::uint32_t, const std::uint32_t) { return {0, 0, 0, 0}; }
inline std::uint64_t Xgetbv(const std::uint32_t) { return 0; }

inline std::uint32_t Mxcsr() { return LibcDetail::GuestFp().mxcsr; }
inline void SetMxcsr(const std::uint32_t value) { LibcDetail::GuestFp().mxcsr = value; }
inline std::uint16_t X87Control() { return LibcDetail::GuestFp().control; }
inline void SetX87Control(const std::uint16_t value) { LibcDetail::GuestFp().control = value; }
inline std::uint16_t X87Status() { return LibcDetail::GuestFp().status; }
inline void SetX87Status(const std::uint16_t value) { LibcDetail::GuestFp().status = value; }
inline void X87ClearExceptions() { LibcDetail::GuestFp().status &= static_cast<std::uint16_t>(~0x80ffu); }
inline void X87Wait() {}
inline float X87Scale(const float value, const int exponent) { return std::ldexp(value, exponent); }
inline std::uint32_t MxcsrMask() { return 0xffbfu; }

inline std::array<std::uint32_t, 7> X87Environment() {
    const auto& guest = LibcDetail::GuestFp();
    return {guest.control, guest.status, 0xffffu, 0, 0, 0, 0};
}

inline void SetX87Environment(const std::array<std::uint32_t, 7>& environment) {
    auto& guest = LibcDetail::GuestFp();
    guest.control = static_cast<std::uint16_t>(environment[0]);
    guest.status = static_cast<std::uint16_t>(environment[1]);
}

inline void RaiseInvalidForSignalingNan(const float value) {
    std::uint32_t bits;
    std::memcpy(&bits, &value, sizeof(bits));
    if (std::isnan(value) && (bits & 0x00400000u) == 0) {
        auto& guest = LibcDetail::GuestFp();
        guest.status |= 1u;
        guest.mxcsr |= 1u;
    }
}

}

#else
#error "GuestCpu.hpp supports only x86-64 and arm64 targets"
#endif

#endif
