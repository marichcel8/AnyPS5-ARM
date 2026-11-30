#include "prx/libc/include/general/AsmMacros.hpp"
#include "prx/libc/include/general/VabiMacros.hpp"

#include <stdexcept>
#include <string>

extern "C" [[noreturn]] void APS5_VABI NKWebKitNullDelegate_nid_no_patch(const char* function) {
    throw std::invalid_argument(std::string(function) + " requires an object with a delegate");
}

#if defined(__aarch64__)
__asm__(".text\n.p2align 2\n" APS5_ASM_FUNCTION("_ZN7WebCore11MediaPlayer10cancelLoadEv")
        "cbz x0, 1f\n"
        "ldr x0, [x0, #0x50]\n"
        "cbz x0, 1f\n"
        "ldr x16, [x0, #0]\n"
        "ldr x16, [x16, #0x20]\n"
        "br x16\n"
        "1:\n"
        "adr x0, 2f\n"
        "b " APS5_ASM_SYMBOL("NKWebKitNullDelegate_nid_no_patch") "\n"
        "2:\n"
        ".asciz \"_ZN7WebCore11MediaPlayer10cancelLoadEv\"\n"
        APS5_ASM_FUNCTION_END("_ZN7WebCore11MediaPlayer10cancelLoadEv"));
#else
__asm__(".text\n" APS5_ASM_FUNCTION("_ZN7WebCore11MediaPlayer10cancelLoadEv")
        "test %rdi, %rdi\n"
        "jz 1f\n"
        "mov 0x50(%rdi), %rdi\n"
        "test %rdi, %rdi\n"
        "jz 1f\n"
        "mov (%rdi), %rax\n"
        "jmp *0x20(%rax)\n"
        "1:\n"
        "lea 2f(%rip), %rdi\n"
        "jmp " APS5_ASM_SYMBOL("NKWebKitNullDelegate_nid_no_patch") "\n"
        "2:\n"
        ".asciz \"_ZN7WebCore11MediaPlayer10cancelLoadEv\"\n"
        APS5_ASM_FUNCTION_END("_ZN7WebCore11MediaPlayer10cancelLoadEv"));
#endif

#if defined(__aarch64__)
__asm__(".text\n.p2align 2\n" APS5_ASM_FUNCTION("_ZN7WebCore11MediaPlayer10readyStateEv")
        "cbz x0, 1f\n"
        "ldr x0, [x0, #0x50]\n"
        "cbz x0, 1f\n"
        "ldr x16, [x0, #0]\n"
        "ldr x16, [x16, #0x1b0]\n"
        "br x16\n"
        "1:\n"
        "adr x0, 2f\n"
        "b " APS5_ASM_SYMBOL("NKWebKitNullDelegate_nid_no_patch") "\n"
        "2:\n"
        ".asciz \"_ZN7WebCore11MediaPlayer10readyStateEv\"\n"
        APS5_ASM_FUNCTION_END("_ZN7WebCore11MediaPlayer10readyStateEv"));
#else
__asm__(".text\n" APS5_ASM_FUNCTION("_ZN7WebCore11MediaPlayer10readyStateEv")
        "test %rdi, %rdi\n"
        "jz 1f\n"
        "mov 0x50(%rdi), %rdi\n"
        "test %rdi, %rdi\n"
        "jz 1f\n"
        "mov (%rdi), %rax\n"
        "jmp *0x1b0(%rax)\n"
        "1:\n"
        "lea 2f(%rip), %rdi\n"
        "jmp " APS5_ASM_SYMBOL("NKWebKitNullDelegate_nid_no_patch") "\n"
        "2:\n"
        ".asciz \"_ZN7WebCore11MediaPlayer10readyStateEv\"\n"
        APS5_ASM_FUNCTION_END("_ZN7WebCore11MediaPlayer10readyStateEv"));
#endif

#if defined(__aarch64__)
__asm__(".text\n.p2align 2\n" APS5_ASM_FUNCTION("_ZN7WebCore11MediaPlayer11naturalSizeEv")
        "cbz x0, 1f\n"
        "ldr x0, [x0, #0x50]\n"
        "cbz x0, 1f\n"
        "ldr x16, [x0, #0]\n"
        "ldr x16, [x16, #0x90]\n"
        "br x16\n"
        "1:\n"
        "adr x0, 2f\n"
        "b " APS5_ASM_SYMBOL("NKWebKitNullDelegate_nid_no_patch") "\n"
        "2:\n"
        ".asciz \"_ZN7WebCore11MediaPlayer11naturalSizeEv\"\n"
        APS5_ASM_FUNCTION_END("_ZN7WebCore11MediaPlayer11naturalSizeEv"));
#else
__asm__(".text\n" APS5_ASM_FUNCTION("_ZN7WebCore11MediaPlayer11naturalSizeEv")
        "test %rdi, %rdi\n"
        "jz 1f\n"
        "mov 0x50(%rdi), %rdi\n"
        "test %rdi, %rdi\n"
        "jz 1f\n"
        "mov (%rdi), %rax\n"
        "jmp *0x90(%rax)\n"
        "1:\n"
        "lea 2f(%rip), %rdi\n"
        "jmp " APS5_ASM_SYMBOL("NKWebKitNullDelegate_nid_no_patch") "\n"
        "2:\n"
        ".asciz \"_ZN7WebCore11MediaPlayer11naturalSizeEv\"\n"
        APS5_ASM_FUNCTION_END("_ZN7WebCore11MediaPlayer11naturalSizeEv"));
#endif

#if defined(__aarch64__)
__asm__(".text\n.p2align 2\n" APS5_ASM_FUNCTION("_ZN7WebCore11MediaPlayer11rateChangedEv")
        "cbz x0, 1f\n"
        "ldr x0, [x0, #0x18]\n"
        "cbz x0, 1f\n"
        "ldr x16, [x0, #0]\n"
        "ldr x16, [x16, #0x40]\n"
        "br x16\n"
        "1:\n"
        "adr x0, 2f\n"
        "b " APS5_ASM_SYMBOL("NKWebKitNullDelegate_nid_no_patch") "\n"
        "2:\n"
        ".asciz \"_ZN7WebCore11MediaPlayer11rateChangedEv\"\n"
        APS5_ASM_FUNCTION_END("_ZN7WebCore11MediaPlayer11rateChangedEv"));
#else
__asm__(".text\n" APS5_ASM_FUNCTION("_ZN7WebCore11MediaPlayer11rateChangedEv")
        "test %rdi, %rdi\n"
        "jz 1f\n"
        "mov 0x18(%rdi), %rdi\n"
        "test %rdi, %rdi\n"
        "jz 1f\n"
        "mov (%rdi), %rax\n"
        "jmp *0x40(%rax)\n"
        "1:\n"
        "lea 2f(%rip), %rdi\n"
        "jmp " APS5_ASM_SYMBOL("NKWebKitNullDelegate_nid_no_patch") "\n"
        "2:\n"
        ".asciz \"_ZN7WebCore11MediaPlayer11rateChangedEv\"\n"
        APS5_ASM_FUNCTION_END("_ZN7WebCore11MediaPlayer11rateChangedEv"));
#endif

#if defined(__aarch64__)
__asm__(".text\n.p2align 2\n" APS5_ASM_FUNCTION("_ZN7WebCore11MediaPlayer11sizeChangedEv")
        "cbz x0, 1f\n"
        "ldr x0, [x0, #0x18]\n"
        "cbz x0, 1f\n"
        "ldr x16, [x0, #0]\n"
        "ldr x16, [x16, #0x60]\n"
        "br x16\n"
        "1:\n"
        "adr x0, 2f\n"
        "b " APS5_ASM_SYMBOL("NKWebKitNullDelegate_nid_no_patch") "\n"
        "2:\n"
        ".asciz \"_ZN7WebCore11MediaPlayer11sizeChangedEv\"\n"
        APS5_ASM_FUNCTION_END("_ZN7WebCore11MediaPlayer11sizeChangedEv"));
#else
__asm__(".text\n" APS5_ASM_FUNCTION("_ZN7WebCore11MediaPlayer11sizeChangedEv")
        "test %rdi, %rdi\n"
        "jz 1f\n"
        "mov 0x18(%rdi), %rdi\n"
        "test %rdi, %rdi\n"
        "jz 1f\n"
        "mov (%rdi), %rax\n"
        "jmp *0x60(%rax)\n"
        "1:\n"
        "lea 2f(%rip), %rdi\n"
        "jmp " APS5_ASM_SYMBOL("NKWebKitNullDelegate_nid_no_patch") "\n"
        "2:\n"
        ".asciz \"_ZN7WebCore11MediaPlayer11sizeChangedEv\"\n"
        APS5_ASM_FUNCTION_END("_ZN7WebCore11MediaPlayer11sizeChangedEv"));
#endif

#if defined(__aarch64__)
__asm__(".text\n.p2align 2\n" APS5_ASM_FUNCTION("_ZN7WebCore11MediaPlayer11timeChangedEv")
        "cbz x0, 1f\n"
        "ldr x0, [x0, #0x18]\n"
        "cbz x0, 1f\n"
        "ldr x16, [x0, #0]\n"
        "ldr x16, [x16, #0x30]\n"
        "br x16\n"
        "1:\n"
        "adr x0, 2f\n"
        "b " APS5_ASM_SYMBOL("NKWebKitNullDelegate_nid_no_patch") "\n"
        "2:\n"
        ".asciz \"_ZN7WebCore11MediaPlayer11timeChangedEv\"\n"
        APS5_ASM_FUNCTION_END("_ZN7WebCore11MediaPlayer11timeChangedEv"));
#else
__asm__(".text\n" APS5_ASM_FUNCTION("_ZN7WebCore11MediaPlayer11timeChangedEv")
        "test %rdi, %rdi\n"
        "jz 1f\n"
        "mov 0x18(%rdi), %rdi\n"
        "test %rdi, %rdi\n"
        "jz 1f\n"
        "mov (%rdi), %rax\n"
        "jmp *0x30(%rax)\n"
        "1:\n"
        "lea 2f(%rip), %rdi\n"
        "jmp " APS5_ASM_SYMBOL("NKWebKitNullDelegate_nid_no_patch") "\n"
        "2:\n"
        ".asciz \"_ZN7WebCore11MediaPlayer11timeChangedEv\"\n"
        APS5_ASM_FUNCTION_END("_ZN7WebCore11MediaPlayer11timeChangedEv"));
#endif

#if defined(__aarch64__)
__asm__(".text\n.p2align 2\n" APS5_ASM_FUNCTION("_ZN7WebCore11MediaPlayer12addTextTrackERNS_22InbandTextTrackPrivateE")
        "cbz x0, 1f\n"
        "ldr x0, [x0, #0x18]\n"
        "cbz x0, 1f\n"
        "ldr x16, [x0, #0]\n"
        "ldr x16, [x16, #0x128]\n"
        "br x16\n"
        "1:\n"
        "adr x0, 2f\n"
        "b " APS5_ASM_SYMBOL("NKWebKitNullDelegate_nid_no_patch") "\n"
        "2:\n"
        ".asciz \"_ZN7WebCore11MediaPlayer12addTextTrackERNS_22InbandTextTrackPrivateE\"\n"
        APS5_ASM_FUNCTION_END("_ZN7WebCore11MediaPlayer12addTextTrackERNS_22InbandTextTrackPrivateE"));
#else
__asm__(".text\n" APS5_ASM_FUNCTION("_ZN7WebCore11MediaPlayer12addTextTrackERNS_22InbandTextTrackPrivateE")
        "test %rdi, %rdi\n"
        "jz 1f\n"
        "mov 0x18(%rdi), %rdi\n"
        "test %rdi, %rdi\n"
        "jz 1f\n"
        "mov (%rdi), %rax\n"
        "jmp *0x128(%rax)\n"
        "1:\n"
        "lea 2f(%rip), %rdi\n"
        "jmp " APS5_ASM_SYMBOL("NKWebKitNullDelegate_nid_no_patch") "\n"
        "2:\n"
        ".asciz \"_ZN7WebCore11MediaPlayer12addTextTrackERNS_22InbandTextTrackPrivateE\"\n"
        APS5_ASM_FUNCTION_END("_ZN7WebCore11MediaPlayer12addTextTrackERNS_22InbandTextTrackPrivateE"));
#endif

#if defined(__aarch64__)
__asm__(".text\n.p2align 2\n" APS5_ASM_FUNCTION("_ZN7WebCore11MediaPlayer12networkStateEv")
        "cbz x0, 1f\n"
        "ldr x0, [x0, #0x50]\n"
        "cbz x0, 1f\n"
        "ldr x16, [x0, #0]\n"
        "ldr x16, [x16, #0x1a8]\n"
        "br x16\n"
        "1:\n"
        "adr x0, 2f\n"
        "b " APS5_ASM_SYMBOL("NKWebKitNullDelegate_nid_no_patch") "\n"
        "2:\n"
        ".asciz \"_ZN7WebCore11MediaPlayer12networkStateEv\"\n"
        APS5_ASM_FUNCTION_END("_ZN7WebCore11MediaPlayer12networkStateEv"));
#else
__asm__(".text\n" APS5_ASM_FUNCTION("_ZN7WebCore11MediaPlayer12networkStateEv")
        "test %rdi, %rdi\n"
        "jz 1f\n"
        "mov 0x50(%rdi), %rdi\n"
        "test %rdi, %rdi\n"
        "jz 1f\n"
        "mov (%rdi), %rax\n"
        "jmp *0x1a8(%rax)\n"
        "1:\n"
        "lea 2f(%rip), %rdi\n"
        "jmp " APS5_ASM_SYMBOL("NKWebKitNullDelegate_nid_no_patch") "\n"
        "2:\n"
        ".asciz \"_ZN7WebCore11MediaPlayer12networkStateEv\"\n"
        APS5_ASM_FUNCTION_END("_ZN7WebCore11MediaPlayer12networkStateEv"));
#endif

#if defined(__aarch64__)
__asm__(".text\n.p2align 2\n" APS5_ASM_FUNCTION("_ZN7WebCore11MediaPlayer13addAudioTrackERNS_17AudioTrackPrivateE")
        "cbz x0, 1f\n"
        "ldr x0, [x0, #0x18]\n"
        "cbz x0, 1f\n"
        "ldr x16, [x0, #0]\n"
        "ldr x16, [x16, #0x120]\n"
        "br x16\n"
        "1:\n"
        "adr x0, 2f\n"
        "b " APS5_ASM_SYMBOL("NKWebKitNullDelegate_nid_no_patch") "\n"
        "2:\n"
        ".asciz \"_ZN7WebCore11MediaPlayer13addAudioTrackERNS_17AudioTrackPrivateE\"\n"
        APS5_ASM_FUNCTION_END("_ZN7WebCore11MediaPlayer13addAudioTrackERNS_17AudioTrackPrivateE"));
#else
__asm__(".text\n" APS5_ASM_FUNCTION("_ZN7WebCore11MediaPlayer13addAudioTrackERNS_17AudioTrackPrivateE")
        "test %rdi, %rdi\n"
        "jz 1f\n"
        "mov 0x18(%rdi), %rdi\n"
        "test %rdi, %rdi\n"
        "jz 1f\n"
        "mov (%rdi), %rax\n"
        "jmp *0x120(%rax)\n"
        "1:\n"
        "lea 2f(%rip), %rdi\n"
        "jmp " APS5_ASM_SYMBOL("NKWebKitNullDelegate_nid_no_patch") "\n"
        "2:\n"
        ".asciz \"_ZN7WebCore11MediaPlayer13addAudioTrackERNS_17AudioTrackPrivateE\"\n"
        APS5_ASM_FUNCTION_END("_ZN7WebCore11MediaPlayer13addAudioTrackERNS_17AudioTrackPrivateE"));
#endif

#if defined(__aarch64__)
__asm__(".text\n.p2align 2\n" APS5_ASM_FUNCTION("_ZN7WebCore11MediaPlayer13addVideoTrackERNS_17VideoTrackPrivateE")
        "cbz x0, 1f\n"
        "ldr x0, [x0, #0x18]\n"
        "cbz x0, 1f\n"
        "ldr x16, [x0, #0]\n"
        "ldr x16, [x16, #0x130]\n"
        "br x16\n"
        "1:\n"
        "adr x0, 2f\n"
        "b " APS5_ASM_SYMBOL("NKWebKitNullDelegate_nid_no_patch") "\n"
        "2:\n"
        ".asciz \"_ZN7WebCore11MediaPlayer13addVideoTrackERNS_17VideoTrackPrivateE\"\n"
        APS5_ASM_FUNCTION_END("_ZN7WebCore11MediaPlayer13addVideoTrackERNS_17VideoTrackPrivateE"));
#else
__asm__(".text\n" APS5_ASM_FUNCTION("_ZN7WebCore11MediaPlayer13addVideoTrackERNS_17VideoTrackPrivateE")
        "test %rdi, %rdi\n"
        "jz 1f\n"
        "mov 0x18(%rdi), %rdi\n"
        "test %rdi, %rdi\n"
        "jz 1f\n"
        "mov (%rdi), %rax\n"
        "jmp *0x130(%rax)\n"
        "1:\n"
        "lea 2f(%rip), %rdi\n"
        "jmp " APS5_ASM_SYMBOL("NKWebKitNullDelegate_nid_no_patch") "\n"
        "2:\n"
        ".asciz \"_ZN7WebCore11MediaPlayer13addVideoTrackERNS_17VideoTrackPrivateE\"\n"
        APS5_ASM_FUNCTION_END("_ZN7WebCore11MediaPlayer13addVideoTrackERNS_17VideoTrackPrivateE"));
#endif

#if defined(__aarch64__)
__asm__(".text\n.p2align 2\n" APS5_ASM_FUNCTION("_ZN7WebCore11MediaPlayer13tracksChangedEv")
        "cbz x0, 1f\n"
        "ldr x0, [x0, #0x50]\n"
        "cbz x0, 1f\n"
        "ldr x16, [x0, #0]\n"
        "ldr x16, [x16, #0x2f0]\n"
        "br x16\n"
        "1:\n"
        "adr x0, 2f\n"
        "b " APS5_ASM_SYMBOL("NKWebKitNullDelegate_nid_no_patch") "\n"
        "2:\n"
        ".asciz \"_ZN7WebCore11MediaPlayer13tracksChangedEv\"\n"
        APS5_ASM_FUNCTION_END("_ZN7WebCore11MediaPlayer13tracksChangedEv"));
#else
__asm__(".text\n" APS5_ASM_FUNCTION("_ZN7WebCore11MediaPlayer13tracksChangedEv")
        "test %rdi, %rdi\n"
        "jz 1f\n"
        "mov 0x50(%rdi), %rdi\n"
        "test %rdi, %rdi\n"
        "jz 1f\n"
        "mov (%rdi), %rax\n"
        "jmp *0x2f0(%rax)\n"
        "1:\n"
        "lea 2f(%rip), %rdi\n"
        "jmp " APS5_ASM_SYMBOL("NKWebKitNullDelegate_nid_no_patch") "\n"
        "2:\n"
        ".asciz \"_ZN7WebCore11MediaPlayer13tracksChangedEv\"\n"
        APS5_ASM_FUNCTION_END("_ZN7WebCore11MediaPlayer13tracksChangedEv"));
#endif

#if defined(__aarch64__)
__asm__(".text\n.p2align 2\n" APS5_ASM_FUNCTION("_ZN7WebCore11MediaPlayer15durationChangedEv")
        "cbz x0, 1f\n"
        "ldr x0, [x0, #0x18]\n"
        "cbz x0, 1f\n"
        "ldr x16, [x0, #0]\n"
        "ldr x16, [x16, #0x38]\n"
        "br x16\n"
        "1:\n"
        "adr x0, 2f\n"
        "b " APS5_ASM_SYMBOL("NKWebKitNullDelegate_nid_no_patch") "\n"
        "2:\n"
        ".asciz \"_ZN7WebCore11MediaPlayer15durationChangedEv\"\n"
        APS5_ASM_FUNCTION_END("_ZN7WebCore11MediaPlayer15durationChangedEv"));
#else
__asm__(".text\n" APS5_ASM_FUNCTION("_ZN7WebCore11MediaPlayer15durationChangedEv")
        "test %rdi, %rdi\n"
        "jz 1f\n"
        "mov 0x18(%rdi), %rdi\n"
        "test %rdi, %rdi\n"
        "jz 1f\n"
        "mov (%rdi), %rax\n"
        "jmp *0x38(%rax)\n"
        "1:\n"
        "lea 2f(%rip), %rdi\n"
        "jmp " APS5_ASM_SYMBOL("NKWebKitNullDelegate_nid_no_patch") "\n"
        "2:\n"
        ".asciz \"_ZN7WebCore11MediaPlayer15durationChangedEv\"\n"
        APS5_ASM_FUNCTION_END("_ZN7WebCore11MediaPlayer15durationChangedEv"));
#endif

#if defined(__aarch64__)
__asm__(".text\n.p2align 2\n" APS5_ASM_FUNCTION("_ZN7WebCore11MediaPlayer15removeTextTrackERNS_22InbandTextTrackPrivateE")
        "cbz x0, 1f\n"
        "ldr x0, [x0, #0x18]\n"
        "cbz x0, 1f\n"
        "ldr x16, [x0, #0]\n"
        "ldr x16, [x16, #0x140]\n"
        "br x16\n"
        "1:\n"
        "adr x0, 2f\n"
        "b " APS5_ASM_SYMBOL("NKWebKitNullDelegate_nid_no_patch") "\n"
        "2:\n"
        ".asciz \"_ZN7WebCore11MediaPlayer15removeTextTrackERNS_22InbandTextTrackPrivateE\"\n"
        APS5_ASM_FUNCTION_END("_ZN7WebCore11MediaPlayer15removeTextTrackERNS_22InbandTextTrackPrivateE"));
#else
__asm__(".text\n" APS5_ASM_FUNCTION("_ZN7WebCore11MediaPlayer15removeTextTrackERNS_22InbandTextTrackPrivateE")
        "test %rdi, %rdi\n"
        "jz 1f\n"
        "mov 0x18(%rdi), %rdi\n"
        "test %rdi, %rdi\n"
        "jz 1f\n"
        "mov (%rdi), %rax\n"
        "jmp *0x140(%rax)\n"
        "1:\n"
        "lea 2f(%rip), %rdi\n"
        "jmp " APS5_ASM_SYMBOL("NKWebKitNullDelegate_nid_no_patch") "\n"
        "2:\n"
        ".asciz \"_ZN7WebCore11MediaPlayer15removeTextTrackERNS_22InbandTextTrackPrivateE\"\n"
        APS5_ASM_FUNCTION_END("_ZN7WebCore11MediaPlayer15removeTextTrackERNS_22InbandTextTrackPrivateE"));
#endif

#if defined(__aarch64__)
__asm__(".text\n.p2align 2\n" APS5_ASM_FUNCTION("_ZN7WebCore11MediaPlayer16removeAudioTrackERNS_17AudioTrackPrivateE")
        "cbz x0, 1f\n"
        "ldr x0, [x0, #0x18]\n"
        "cbz x0, 1f\n"
        "ldr x16, [x0, #0]\n"
        "ldr x16, [x16, #0x138]\n"
        "br x16\n"
        "1:\n"
        "adr x0, 2f\n"
        "b " APS5_ASM_SYMBOL("NKWebKitNullDelegate_nid_no_patch") "\n"
        "2:\n"
        ".asciz \"_ZN7WebCore11MediaPlayer16removeAudioTrackERNS_17AudioTrackPrivateE\"\n"
        APS5_ASM_FUNCTION_END("_ZN7WebCore11MediaPlayer16removeAudioTrackERNS_17AudioTrackPrivateE"));
#else
__asm__(".text\n" APS5_ASM_FUNCTION("_ZN7WebCore11MediaPlayer16removeAudioTrackERNS_17AudioTrackPrivateE")
        "test %rdi, %rdi\n"
        "jz 1f\n"
        "mov 0x18(%rdi), %rdi\n"
        "test %rdi, %rdi\n"
        "jz 1f\n"
        "mov (%rdi), %rax\n"
        "jmp *0x138(%rax)\n"
        "1:\n"
        "lea 2f(%rip), %rdi\n"
        "jmp " APS5_ASM_SYMBOL("NKWebKitNullDelegate_nid_no_patch") "\n"
        "2:\n"
        ".asciz \"_ZN7WebCore11MediaPlayer16removeAudioTrackERNS_17AudioTrackPrivateE\"\n"
        APS5_ASM_FUNCTION_END("_ZN7WebCore11MediaPlayer16removeAudioTrackERNS_17AudioTrackPrivateE"));
#endif

#if defined(__aarch64__)
__asm__(".text\n.p2align 2\n" APS5_ASM_FUNCTION("_ZN7WebCore11MediaPlayer16removeVideoTrackERNS_17VideoTrackPrivateE")
        "cbz x0, 1f\n"
        "ldr x0, [x0, #0x18]\n"
        "cbz x0, 1f\n"
        "ldr x16, [x0, #0]\n"
        "ldr x16, [x16, #0x148]\n"
        "br x16\n"
        "1:\n"
        "adr x0, 2f\n"
        "b " APS5_ASM_SYMBOL("NKWebKitNullDelegate_nid_no_patch") "\n"
        "2:\n"
        ".asciz \"_ZN7WebCore11MediaPlayer16removeVideoTrackERNS_17VideoTrackPrivateE\"\n"
        APS5_ASM_FUNCTION_END("_ZN7WebCore11MediaPlayer16removeVideoTrackERNS_17VideoTrackPrivateE"));
#else
__asm__(".text\n" APS5_ASM_FUNCTION("_ZN7WebCore11MediaPlayer16removeVideoTrackERNS_17VideoTrackPrivateE")
        "test %rdi, %rdi\n"
        "jz 1f\n"
        "mov 0x18(%rdi), %rdi\n"
        "test %rdi, %rdi\n"
        "jz 1f\n"
        "mov (%rdi), %rax\n"
        "jmp *0x148(%rax)\n"
        "1:\n"
        "lea 2f(%rip), %rdi\n"
        "jmp " APS5_ASM_SYMBOL("NKWebKitNullDelegate_nid_no_patch") "\n"
        "2:\n"
        ".asciz \"_ZN7WebCore11MediaPlayer16removeVideoTrackERNS_17VideoTrackPrivateE\"\n"
        APS5_ASM_FUNCTION_END("_ZN7WebCore11MediaPlayer16removeVideoTrackERNS_17VideoTrackPrivateE"));
#endif

#if defined(__aarch64__)
__asm__(".text\n.p2align 2\n" APS5_ASM_FUNCTION("_ZN7WebCore11MediaPlayer17seekWithToleranceERKN3WTF9MediaTimeES4_S4_")
        "cbz x0, 1f\n"
        "ldr x0, [x0, #0x50]\n"
        "cbz x0, 1f\n"
        "ldr x16, [x0, #0]\n"
        "ldr x16, [x16, #0x118]\n"
        "br x16\n"
        "1:\n"
        "adr x0, 2f\n"
        "b " APS5_ASM_SYMBOL("NKWebKitNullDelegate_nid_no_patch") "\n"
        "2:\n"
        ".asciz \"_ZN7WebCore11MediaPlayer17seekWithToleranceERKN3WTF9MediaTimeES4_S4_\"\n"
        APS5_ASM_FUNCTION_END("_ZN7WebCore11MediaPlayer17seekWithToleranceERKN3WTF9MediaTimeES4_S4_"));
#else
__asm__(".text\n" APS5_ASM_FUNCTION("_ZN7WebCore11MediaPlayer17seekWithToleranceERKN3WTF9MediaTimeES4_S4_")
        "test %rdi, %rdi\n"
        "jz 1f\n"
        "mov 0x50(%rdi), %rdi\n"
        "test %rdi, %rdi\n"
        "jz 1f\n"
        "mov (%rdi), %rax\n"
        "jmp *0x118(%rax)\n"
        "1:\n"
        "lea 2f(%rip), %rdi\n"
        "jmp " APS5_ASM_SYMBOL("NKWebKitNullDelegate_nid_no_patch") "\n"
        "2:\n"
        ".asciz \"_ZN7WebCore11MediaPlayer17seekWithToleranceERKN3WTF9MediaTimeES4_S4_\"\n"
        APS5_ASM_FUNCTION_END("_ZN7WebCore11MediaPlayer17seekWithToleranceERKN3WTF9MediaTimeES4_S4_"));
#endif

#if defined(__aarch64__)
__asm__(".text\n.p2align 2\n" APS5_ASM_FUNCTION("_ZN7WebCore11MediaPlayer18liveUpdateIntervalEv")
        "cbz x0, 1f\n"
        "ldr x0, [x0, #0x50]\n"
        "cbz x0, 1f\n"
        "ldr x16, [x0, #0]\n"
        "ldr x16, [x16, #0x1f0]\n"
        "br x16\n"
        "1:\n"
        "adr x0, 2f\n"
        "b " APS5_ASM_SYMBOL("NKWebKitNullDelegate_nid_no_patch") "\n"
        "2:\n"
        ".asciz \"_ZN7WebCore11MediaPlayer18liveUpdateIntervalEv\"\n"
        APS5_ASM_FUNCTION_END("_ZN7WebCore11MediaPlayer18liveUpdateIntervalEv"));
#else
__asm__(".text\n" APS5_ASM_FUNCTION("_ZN7WebCore11MediaPlayer18liveUpdateIntervalEv")
        "test %rdi, %rdi\n"
        "jz 1f\n"
        "mov 0x50(%rdi), %rdi\n"
        "test %rdi, %rdi\n"
        "jz 1f\n"
        "mov (%rdi), %rax\n"
        "jmp *0x1f0(%rax)\n"
        "1:\n"
        "lea 2f(%rip), %rdi\n"
        "jmp " APS5_ASM_SYMBOL("NKWebKitNullDelegate_nid_no_patch") "\n"
        "2:\n"
        ".asciz \"_ZN7WebCore11MediaPlayer18liveUpdateIntervalEv\"\n"
        APS5_ASM_FUNCTION_END("_ZN7WebCore11MediaPlayer18liveUpdateIntervalEv"));
#endif

#if defined(__aarch64__)
__asm__(".text\n.p2align 2\n" APS5_ASM_FUNCTION("_ZN7WebCore11MediaPlayer18mediaEngineUpdatedEv")
        "cbz x0, 1f\n"
        "ldr x0, [x0, #0x18]\n"
        "cbz x0, 1f\n"
        "ldr x16, [x0, #0]\n"
        "ldr x16, [x16, #0x68]\n"
        "br x16\n"
        "1:\n"
        "adr x0, 2f\n"
        "b " APS5_ASM_SYMBOL("NKWebKitNullDelegate_nid_no_patch") "\n"
        "2:\n"
        ".asciz \"_ZN7WebCore11MediaPlayer18mediaEngineUpdatedEv\"\n"
        APS5_ASM_FUNCTION_END("_ZN7WebCore11MediaPlayer18mediaEngineUpdatedEv"));
#else
__asm__(".text\n" APS5_ASM_FUNCTION("_ZN7WebCore11MediaPlayer18mediaEngineUpdatedEv")
        "test %rdi, %rdi\n"
        "jz 1f\n"
        "mov 0x18(%rdi), %rdi\n"
        "test %rdi, %rdi\n"
        "jz 1f\n"
        "mov (%rdi), %rax\n"
        "jmp *0x68(%rax)\n"
        "1:\n"
        "lea 2f(%rip), %rdi\n"
        "jmp " APS5_ASM_SYMBOL("NKWebKitNullDelegate_nid_no_patch") "\n"
        "2:\n"
        ".asciz \"_ZN7WebCore11MediaPlayer18mediaEngineUpdatedEv\"\n"
        APS5_ASM_FUNCTION_END("_ZN7WebCore11MediaPlayer18mediaEngineUpdatedEv"));
#endif

#if defined(__aarch64__)
__asm__(".text\n.p2align 2\n" APS5_ASM_FUNCTION("_ZN7WebCore11MediaPlayer18setBufferingPolicyENS_16MediaPlayerEnums15BufferingPolicyE")
        "cbz x0, 1f\n"
        "ldr x0, [x0, #0x50]\n"
        "cbz x0, 1f\n"
        "ldr x16, [x0, #0]\n"
        "ldr x16, [x16, #0x58]\n"
        "br x16\n"
        "1:\n"
        "adr x0, 2f\n"
        "b " APS5_ASM_SYMBOL("NKWebKitNullDelegate_nid_no_patch") "\n"
        "2:\n"
        ".asciz \"_ZN7WebCore11MediaPlayer18setBufferingPolicyENS_16MediaPlayerEnums15BufferingPolicyE\"\n"
        APS5_ASM_FUNCTION_END("_ZN7WebCore11MediaPlayer18setBufferingPolicyENS_16MediaPlayerEnums15BufferingPolicyE"));
#else
__asm__(".text\n" APS5_ASM_FUNCTION("_ZN7WebCore11MediaPlayer18setBufferingPolicyENS_16MediaPlayerEnums15BufferingPolicyE")
        "test %rdi, %rdi\n"
        "jz 1f\n"
        "mov 0x50(%rdi), %rdi\n"
        "test %rdi, %rdi\n"
        "jz 1f\n"
        "mov (%rdi), %rax\n"
        "jmp *0x58(%rax)\n"
        "1:\n"
        "lea 2f(%rip), %rdi\n"
        "jmp " APS5_ASM_SYMBOL("NKWebKitNullDelegate_nid_no_patch") "\n"
        "2:\n"
        ".asciz \"_ZN7WebCore11MediaPlayer18setBufferingPolicyENS_16MediaPlayerEnums15BufferingPolicyE\"\n"
        APS5_ASM_FUNCTION_END("_ZN7WebCore11MediaPlayer18setBufferingPolicyENS_16MediaPlayerEnums15BufferingPolicyE"));
#endif

#if defined(__aarch64__)
__asm__(".text\n.p2align 2\n" APS5_ASM_FUNCTION("_ZN7WebCore11MediaPlayer19syncTextTrackBoundsEv")
        "cbz x0, 1f\n"
        "ldr x0, [x0, #0x50]\n"
        "cbz x0, 1f\n"
        "ldr x16, [x0, #0]\n"
        "ldr x16, [x16, #0x2e8]\n"
        "br x16\n"
        "1:\n"
        "adr x0, 2f\n"
        "b " APS5_ASM_SYMBOL("NKWebKitNullDelegate_nid_no_patch") "\n"
        "2:\n"
        ".asciz \"_ZN7WebCore11MediaPlayer19syncTextTrackBoundsEv\"\n"
        APS5_ASM_FUNCTION_END("_ZN7WebCore11MediaPlayer19syncTextTrackBoundsEv"));
#else
__asm__(".text\n" APS5_ASM_FUNCTION("_ZN7WebCore11MediaPlayer19syncTextTrackBoundsEv")
        "test %rdi, %rdi\n"
        "jz 1f\n"
        "mov 0x50(%rdi), %rdi\n"
        "test %rdi, %rdi\n"
        "jz 1f\n"
        "mov (%rdi), %rax\n"
        "jmp *0x2e8(%rax)\n"
        "1:\n"
        "lea 2f(%rip), %rdi\n"
        "jmp " APS5_ASM_SYMBOL("NKWebKitNullDelegate_nid_no_patch") "\n"
        "2:\n"
        ".asciz \"_ZN7WebCore11MediaPlayer19syncTextTrackBoundsEv\"\n"
        APS5_ASM_FUNCTION_END("_ZN7WebCore11MediaPlayer19syncTextTrackBoundsEv"));
#endif

#if defined(__aarch64__)
__asm__(".text\n.p2align 2\n" APS5_ASM_FUNCTION("_ZN7WebCore11MediaPlayer20cachedResourceLoaderEv")
        "cbz x0, 1f\n"
        "ldr x0, [x0, #0x18]\n"
        "cbz x0, 1f\n"
        "ldr x16, [x0, #0]\n"
        "ldr x16, [x16, #0xf8]\n"
        "br x16\n"
        "1:\n"
        "adr x0, 2f\n"
        "b " APS5_ASM_SYMBOL("NKWebKitNullDelegate_nid_no_patch") "\n"
        "2:\n"
        ".asciz \"_ZN7WebCore11MediaPlayer20cachedResourceLoaderEv\"\n"
        APS5_ASM_FUNCTION_END("_ZN7WebCore11MediaPlayer20cachedResourceLoaderEv"));
#else
__asm__(".text\n" APS5_ASM_FUNCTION("_ZN7WebCore11MediaPlayer20cachedResourceLoaderEv")
        "test %rdi, %rdi\n"
        "jz 1f\n"
        "mov 0x18(%rdi), %rdi\n"
        "test %rdi, %rdi\n"
        "jz 1f\n"
        "mov (%rdi), %rax\n"
        "jmp *0xf8(%rax)\n"
        "1:\n"
        "lea 2f(%rip), %rdi\n"
        "jmp " APS5_ASM_SYMBOL("NKWebKitNullDelegate_nid_no_patch") "\n"
        "2:\n"
        ".asciz \"_ZN7WebCore11MediaPlayer20cachedResourceLoaderEv\"\n"
        APS5_ASM_FUNCTION_END("_ZN7WebCore11MediaPlayer20cachedResourceLoaderEv"));
#endif

#if defined(__aarch64__)
__asm__(".text\n.p2align 2\n" APS5_ASM_FUNCTION("_ZN7WebCore11MediaPlayer20playbackStateChangedEv")
        "cbz x0, 1f\n"
        "ldr x0, [x0, #0x18]\n"
        "cbz x0, 1f\n"
        "ldr x16, [x0, #0]\n"
        "ldr x16, [x16, #0x48]\n"
        "br x16\n"
        "1:\n"
        "adr x0, 2f\n"
        "b " APS5_ASM_SYMBOL("NKWebKitNullDelegate_nid_no_patch") "\n"
        "2:\n"
        ".asciz \"_ZN7WebCore11MediaPlayer20playbackStateChangedEv\"\n"
        APS5_ASM_FUNCTION_END("_ZN7WebCore11MediaPlayer20playbackStateChangedEv"));
#else
__asm__(".text\n" APS5_ASM_FUNCTION("_ZN7WebCore11MediaPlayer20playbackStateChangedEv")
        "test %rdi, %rdi\n"
        "jz 1f\n"
        "mov 0x18(%rdi), %rdi\n"
        "test %rdi, %rdi\n"
        "jz 1f\n"
        "mov (%rdi), %rax\n"
        "jmp *0x48(%rax)\n"
        "1:\n"
        "lea 2f(%rip), %rdi\n"
        "jmp " APS5_ASM_SYMBOL("NKWebKitNullDelegate_nid_no_patch") "\n"
        "2:\n"
        ".asciz \"_ZN7WebCore11MediaPlayer20playbackStateChangedEv\"\n"
        APS5_ASM_FUNCTION_END("_ZN7WebCore11MediaPlayer20playbackStateChangedEv"));
#endif

#if defined(__aarch64__)
__asm__(".text\n.p2align 2\n" APS5_ASM_FUNCTION("_ZN7WebCore11MediaPlayer20resourceNotSupportedEv")
        "cbz x0, 1f\n"
        "ldr x0, [x0, #0x18]\n"
        "cbz x0, 1f\n"
        "ldr x16, [x0, #0]\n"
        "ldr x16, [x16, #0x50]\n"
        "br x16\n"
        "1:\n"
        "adr x0, 2f\n"
        "b " APS5_ASM_SYMBOL("NKWebKitNullDelegate_nid_no_patch") "\n"
        "2:\n"
        ".asciz \"_ZN7WebCore11MediaPlayer20resourceNotSupportedEv\"\n"
        APS5_ASM_FUNCTION_END("_ZN7WebCore11MediaPlayer20resourceNotSupportedEv"));
#else
__asm__(".text\n" APS5_ASM_FUNCTION("_ZN7WebCore11MediaPlayer20resourceNotSupportedEv")
        "test %rdi, %rdi\n"
        "jz 1f\n"
        "mov 0x18(%rdi), %rdi\n"
        "test %rdi, %rdi\n"
        "jz 1f\n"
        "mov (%rdi), %rax\n"
        "jmp *0x50(%rax)\n"
        "1:\n"
        "lea 2f(%rip), %rdi\n"
        "jmp " APS5_ASM_SYMBOL("NKWebKitNullDelegate_nid_no_patch") "\n"
        "2:\n"
        ".asciz \"_ZN7WebCore11MediaPlayer20resourceNotSupportedEv\"\n"
        APS5_ASM_FUNCTION_END("_ZN7WebCore11MediaPlayer20resourceNotSupportedEv"));
#endif

#if defined(__aarch64__)
__asm__(".text\n.p2align 2\n" APS5_ASM_FUNCTION("_ZN7WebCore11MediaPlayer21characteristicChangedEv")
        "cbz x0, 1f\n"
        "ldr x0, [x0, #0x18]\n"
        "cbz x0, 1f\n"
        "ldr x16, [x0, #0]\n"
        "ldr x16, [x16, #0x78]\n"
        "br x16\n"
        "1:\n"
        "adr x0, 2f\n"
        "b " APS5_ASM_SYMBOL("NKWebKitNullDelegate_nid_no_patch") "\n"
        "2:\n"
        ".asciz \"_ZN7WebCore11MediaPlayer21characteristicChangedEv\"\n"
        APS5_ASM_FUNCTION_END("_ZN7WebCore11MediaPlayer21characteristicChangedEv"));
#else
__asm__(".text\n" APS5_ASM_FUNCTION("_ZN7WebCore11MediaPlayer21characteristicChangedEv")
        "test %rdi, %rdi\n"
        "jz 1f\n"
        "mov 0x18(%rdi), %rdi\n"
        "test %rdi, %rdi\n"
        "jz 1f\n"
        "mov (%rdi), %rax\n"
        "jmp *0x78(%rax)\n"
        "1:\n"
        "lea 2f(%rip), %rdi\n"
        "jmp " APS5_ASM_SYMBOL("NKWebKitNullDelegate_nid_no_patch") "\n"
        "2:\n"
        ".asciz \"_ZN7WebCore11MediaPlayer21characteristicChangedEv\"\n"
        APS5_ASM_FUNCTION_END("_ZN7WebCore11MediaPlayer21characteristicChangedEv"));
#endif

#if defined(__aarch64__)
__asm__(".text\n.p2align 2\n" APS5_ASM_FUNCTION("_ZN7WebCore11MediaPlayer22performTaskAtMediaTimeEON3WTF8FunctionIFvvEEERKNS1_9MediaTimeE")
        "cbz x0, 1f\n"
        "ldr x0, [x0, #0x50]\n"
        "cbz x0, 1f\n"
        "ldr x16, [x0, #0]\n"
        "ldr x16, [x16, #0x358]\n"
        "br x16\n"
        "1:\n"
        "adr x0, 2f\n"
        "b " APS5_ASM_SYMBOL("NKWebKitNullDelegate_nid_no_patch") "\n"
        "2:\n"
        ".asciz \"_ZN7WebCore11MediaPlayer22performTaskAtMediaTimeEON3WTF8FunctionIFvvEEERKNS1_9MediaTimeE\"\n"
        APS5_ASM_FUNCTION_END("_ZN7WebCore11MediaPlayer22performTaskAtMediaTimeEON3WTF8FunctionIFvvEEERKNS1_9MediaTimeE"));
#else
__asm__(".text\n" APS5_ASM_FUNCTION("_ZN7WebCore11MediaPlayer22performTaskAtMediaTimeEON3WTF8FunctionIFvvEEERKNS1_9MediaTimeE")
        "test %rdi, %rdi\n"
        "jz 1f\n"
        "mov 0x50(%rdi), %rdi\n"
        "test %rdi, %rdi\n"
        "jz 1f\n"
        "mov (%rdi), %rax\n"
        "jmp *0x358(%rax)\n"
        "1:\n"
        "lea 2f(%rip), %rdi\n"
        "jmp " APS5_ASM_SYMBOL("NKWebKitNullDelegate_nid_no_patch") "\n"
        "2:\n"
        ".asciz \"_ZN7WebCore11MediaPlayer22performTaskAtMediaTimeEON3WTF8FunctionIFvvEEERKNS1_9MediaTimeE\"\n"
        APS5_ASM_FUNCTION_END("_ZN7WebCore11MediaPlayer22performTaskAtMediaTimeEON3WTF8FunctionIFvvEEERKNS1_9MediaTimeE"));
#endif

#if defined(__aarch64__)
__asm__(".text\n.p2align 2\n" APS5_ASM_FUNCTION("_ZN7WebCore11MediaPlayer24firstVideoFrameAvailableEv")
        "cbz x0, 1f\n"
        "ldr x0, [x0, #0x18]\n"
        "cbz x0, 1f\n"
        "ldr x16, [x0, #0]\n"
        "ldr x16, [x16, #0x70]\n"
        "br x16\n"
        "1:\n"
        "adr x0, 2f\n"
        "b " APS5_ASM_SYMBOL("NKWebKitNullDelegate_nid_no_patch") "\n"
        "2:\n"
        ".asciz \"_ZN7WebCore11MediaPlayer24firstVideoFrameAvailableEv\"\n"
        APS5_ASM_FUNCTION_END("_ZN7WebCore11MediaPlayer24firstVideoFrameAvailableEv"));
#else
__asm__(".text\n" APS5_ASM_FUNCTION("_ZN7WebCore11MediaPlayer24firstVideoFrameAvailableEv")
        "test %rdi, %rdi\n"
        "jz 1f\n"
        "mov 0x18(%rdi), %rdi\n"
        "test %rdi, %rdi\n"
        "jz 1f\n"
        "mov (%rdi), %rax\n"
        "jmp *0x70(%rax)\n"
        "1:\n"
        "lea 2f(%rip), %rdi\n"
        "jmp " APS5_ASM_SYMBOL("NKWebKitNullDelegate_nid_no_patch") "\n"
        "2:\n"
        ".asciz \"_ZN7WebCore11MediaPlayer24firstVideoFrameAvailableEv\"\n"
        APS5_ASM_FUNCTION_END("_ZN7WebCore11MediaPlayer24firstVideoFrameAvailableEv"));
#endif

#if defined(__aarch64__)
__asm__(".text\n.p2align 2\n" APS5_ASM_FUNCTION("_ZN7WebCore11MediaPlayer24remoteEngineFailedToLoadEv")
        "cbz x0, 1f\n"
        "ldr x0, [x0, #0x18]\n"
        "cbz x0, 1f\n"
        "ldr x16, [x0, #0]\n"
        "ldr x16, [x16, #0x178]\n"
        "br x16\n"
        "1:\n"
        "adr x0, 2f\n"
        "b " APS5_ASM_SYMBOL("NKWebKitNullDelegate_nid_no_patch") "\n"
        "2:\n"
        ".asciz \"_ZN7WebCore11MediaPlayer24remoteEngineFailedToLoadEv\"\n"
        APS5_ASM_FUNCTION_END("_ZN7WebCore11MediaPlayer24remoteEngineFailedToLoadEv"));
#else
__asm__(".text\n" APS5_ASM_FUNCTION("_ZN7WebCore11MediaPlayer24remoteEngineFailedToLoadEv")
        "test %rdi, %rdi\n"
        "jz 1f\n"
        "mov 0x18(%rdi), %rdi\n"
        "test %rdi, %rdi\n"
        "jz 1f\n"
        "mov (%rdi), %rax\n"
        "jmp *0x178(%rax)\n"
        "1:\n"
        "lea 2f(%rip), %rdi\n"
        "jmp " APS5_ASM_SYMBOL("NKWebKitNullDelegate_nid_no_patch") "\n"
        "2:\n"
        ".asciz \"_ZN7WebCore11MediaPlayer24remoteEngineFailedToLoadEv\"\n"
        APS5_ASM_FUNCTION_END("_ZN7WebCore11MediaPlayer24remoteEngineFailedToLoadEv"));
#endif

#if defined(__aarch64__)
__asm__(".text\n.p2align 2\n" APS5_ASM_FUNCTION("_ZN7WebCore11MediaPlayer24setClosedCaptionsVisibleEb")
        "cbz x0, 1f\n"
        "ldr x0, [x0, #0x50]\n"
        "cbz x0, 1f\n"
        "ldr x16, [x0, #0]\n"
        "ldr x16, [x16, #0x190]\n"
        "br x16\n"
        "1:\n"
        "adr x0, 2f\n"
        "b " APS5_ASM_SYMBOL("NKWebKitNullDelegate_nid_no_patch") "\n"
        "2:\n"
        ".asciz \"_ZN7WebCore11MediaPlayer24setClosedCaptionsVisibleEb\"\n"
        APS5_ASM_FUNCTION_END("_ZN7WebCore11MediaPlayer24setClosedCaptionsVisibleEb"));
#else
__asm__(".text\n" APS5_ASM_FUNCTION("_ZN7WebCore11MediaPlayer24setClosedCaptionsVisibleEb")
        "test %rdi, %rdi\n"
        "jz 1f\n"
        "mov 0x50(%rdi), %rdi\n"
        "test %rdi, %rdi\n"
        "jz 1f\n"
        "mov (%rdi), %rax\n"
        "jmp *0x190(%rax)\n"
        "1:\n"
        "lea 2f(%rip), %rdi\n"
        "jmp " APS5_ASM_SYMBOL("NKWebKitNullDelegate_nid_no_patch") "\n"
        "2:\n"
        ".asciz \"_ZN7WebCore11MediaPlayer24setClosedCaptionsVisibleEb\"\n"
        APS5_ASM_FUNCTION_END("_ZN7WebCore11MediaPlayer24setClosedCaptionsVisibleEb"));
#endif

#if defined(__aarch64__)
__asm__(".text\n.p2align 2\n" APS5_ASM_FUNCTION("_ZN7WebCore11MediaPlayer25bufferedTimeRangesChangedEv")
        "cbz x0, 1f\n"
        "ldr x0, [x0, #0x18]\n"
        "cbz x0, 1f\n"
        "ldr x16, [x0, #0]\n"
        "ldr x16, [x16, #0x1b8]\n"
        "br x16\n"
        "1:\n"
        "adr x0, 2f\n"
        "b " APS5_ASM_SYMBOL("NKWebKitNullDelegate_nid_no_patch") "\n"
        "2:\n"
        ".asciz \"_ZN7WebCore11MediaPlayer25bufferedTimeRangesChangedEv\"\n"
        APS5_ASM_FUNCTION_END("_ZN7WebCore11MediaPlayer25bufferedTimeRangesChangedEv"));
#else
__asm__(".text\n" APS5_ASM_FUNCTION("_ZN7WebCore11MediaPlayer25bufferedTimeRangesChangedEv")
        "test %rdi, %rdi\n"
        "jz 1f\n"
        "mov 0x18(%rdi), %rdi\n"
        "test %rdi, %rdi\n"
        "jz 1f\n"
        "mov (%rdi), %rax\n"
        "jmp *0x1b8(%rax)\n"
        "1:\n"
        "lea 2f(%rip), %rdi\n"
        "jmp " APS5_ASM_SYMBOL("NKWebKitNullDelegate_nid_no_patch") "\n"
        "2:\n"
        ".asciz \"_ZN7WebCore11MediaPlayer25bufferedTimeRangesChangedEv\"\n"
        APS5_ASM_FUNCTION_END("_ZN7WebCore11MediaPlayer25bufferedTimeRangesChangedEv"));
#endif

#if defined(__aarch64__)
__asm__(".text\n.p2align 2\n" APS5_ASM_FUNCTION("_ZN7WebCore11MediaPlayer25seekableTimeRangesChangedEv")
        "cbz x0, 1f\n"
        "ldr x0, [x0, #0x18]\n"
        "cbz x0, 1f\n"
        "ldr x16, [x0, #0]\n"
        "ldr x16, [x16, #0x1c0]\n"
        "br x16\n"
        "1:\n"
        "adr x0, 2f\n"
        "b " APS5_ASM_SYMBOL("NKWebKitNullDelegate_nid_no_patch") "\n"
        "2:\n"
        ".asciz \"_ZN7WebCore11MediaPlayer25seekableTimeRangesChangedEv\"\n"
        APS5_ASM_FUNCTION_END("_ZN7WebCore11MediaPlayer25seekableTimeRangesChangedEv"));
#else
__asm__(".text\n" APS5_ASM_FUNCTION("_ZN7WebCore11MediaPlayer25seekableTimeRangesChangedEv")
        "test %rdi, %rdi\n"
        "jz 1f\n"
        "mov 0x18(%rdi), %rdi\n"
        "test %rdi, %rdi\n"
        "jz 1f\n"
        "mov (%rdi), %rax\n"
        "jmp *0x1c0(%rax)\n"
        "1:\n"
        "lea 2f(%rip), %rdi\n"
        "jmp " APS5_ASM_SYMBOL("NKWebKitNullDelegate_nid_no_patch") "\n"
        "2:\n"
        ".asciz \"_ZN7WebCore11MediaPlayer25seekableTimeRangesChangedEv\"\n"
        APS5_ASM_FUNCTION_END("_ZN7WebCore11MediaPlayer25seekableTimeRangesChangedEv"));
#endif

#if defined(__aarch64__)
__asm__(".text\n.p2align 2\n" APS5_ASM_FUNCTION("_ZN7WebCore11MediaPlayer25shouldIgnoreIntrinsicSizeEv")
        "cbz x0, 1f\n"
        "ldr x0, [x0, #0x50]\n"
        "cbz x0, 1f\n"
        "ldr x16, [x0, #0]\n"
        "ldr x16, [x16, #0x360]\n"
        "br x16\n"
        "1:\n"
        "adr x0, 2f\n"
        "b " APS5_ASM_SYMBOL("NKWebKitNullDelegate_nid_no_patch") "\n"
        "2:\n"
        ".asciz \"_ZN7WebCore11MediaPlayer25shouldIgnoreIntrinsicSizeEv\"\n"
        APS5_ASM_FUNCTION_END("_ZN7WebCore11MediaPlayer25shouldIgnoreIntrinsicSizeEv"));
#else
__asm__(".text\n" APS5_ASM_FUNCTION("_ZN7WebCore11MediaPlayer25shouldIgnoreIntrinsicSizeEv")
        "test %rdi, %rdi\n"
        "jz 1f\n"
        "mov 0x50(%rdi), %rdi\n"
        "test %rdi, %rdi\n"
        "jz 1f\n"
        "mov (%rdi), %rax\n"
        "jmp *0x360(%rax)\n"
        "1:\n"
        "lea 2f(%rip), %rdi\n"
        "jmp " APS5_ASM_SYMBOL("NKWebKitNullDelegate_nid_no_patch") "\n"
        "2:\n"
        ".asciz \"_ZN7WebCore11MediaPlayer25shouldIgnoreIntrinsicSizeEv\"\n"
        APS5_ASM_FUNCTION_END("_ZN7WebCore11MediaPlayer25shouldIgnoreIntrinsicSizeEv"));
#endif

#if defined(__aarch64__)
__asm__(".text\n.p2align 2\n" APS5_ASM_FUNCTION("_ZN7WebCore11MediaPlayer26activeSourceBuffersChangedEv")
        "cbz x0, 1f\n"
        "ldr x0, [x0, #0x18]\n"
        "cbz x0, 1f\n"
        "ldr x16, [x0, #0]\n"
        "ldr x16, [x16, #0x98]\n"
        "br x16\n"
        "1:\n"
        "adr x0, 2f\n"
        "b " APS5_ASM_SYMBOL("NKWebKitNullDelegate_nid_no_patch") "\n"
        "2:\n"
        ".asciz \"_ZN7WebCore11MediaPlayer26activeSourceBuffersChangedEv\"\n"
        APS5_ASM_FUNCTION_END("_ZN7WebCore11MediaPlayer26activeSourceBuffersChangedEv"));
#else
__asm__(".text\n" APS5_ASM_FUNCTION("_ZN7WebCore11MediaPlayer26activeSourceBuffersChangedEv")
        "test %rdi, %rdi\n"
        "jz 1f\n"
        "mov 0x18(%rdi), %rdi\n"
        "test %rdi, %rdi\n"
        "jz 1f\n"
        "mov (%rdi), %rax\n"
        "jmp *0x98(%rax)\n"
        "1:\n"
        "lea 2f(%rip), %rdi\n"
        "jmp " APS5_ASM_SYMBOL("NKWebKitNullDelegate_nid_no_patch") "\n"
        "2:\n"
        ".asciz \"_ZN7WebCore11MediaPlayer26activeSourceBuffersChangedEv\"\n"
        APS5_ASM_FUNCTION_END("_ZN7WebCore11MediaPlayer26activeSourceBuffersChangedEv"));
#endif

#if defined(__aarch64__)
__asm__(".text\n.p2align 2\n" APS5_ASM_FUNCTION("_ZN7WebCore11MediaPlayer26applicationDidBecomeActiveEv")
        "cbz x0, 1f\n"
        "ldr x0, [x0, #0x50]\n"
        "cbz x0, 1f\n"
        "ldr x16, [x0, #0]\n"
        "ldr x16, [x16, #0x350]\n"
        "br x16\n"
        "1:\n"
        "adr x0, 2f\n"
        "b " APS5_ASM_SYMBOL("NKWebKitNullDelegate_nid_no_patch") "\n"
        "2:\n"
        ".asciz \"_ZN7WebCore11MediaPlayer26applicationDidBecomeActiveEv\"\n"
        APS5_ASM_FUNCTION_END("_ZN7WebCore11MediaPlayer26applicationDidBecomeActiveEv"));
#else
__asm__(".text\n" APS5_ASM_FUNCTION("_ZN7WebCore11MediaPlayer26applicationDidBecomeActiveEv")
        "test %rdi, %rdi\n"
        "jz 1f\n"
        "mov 0x50(%rdi), %rdi\n"
        "test %rdi, %rdi\n"
        "jz 1f\n"
        "mov (%rdi), %rax\n"
        "jmp *0x350(%rax)\n"
        "1:\n"
        "lea 2f(%rip), %rdi\n"
        "jmp " APS5_ASM_SYMBOL("NKWebKitNullDelegate_nid_no_patch") "\n"
        "2:\n"
        ".asciz \"_ZN7WebCore11MediaPlayer26applicationDidBecomeActiveEv\"\n"
        APS5_ASM_FUNCTION_END("_ZN7WebCore11MediaPlayer26applicationDidBecomeActiveEv"));
#endif

#if defined(__aarch64__)
__asm__(".text\n.p2align 2\n" APS5_ASM_FUNCTION("_ZN7WebCore11MediaPlayer26setTextTrackRepresentationEPNS_23TextTrackRepresentationE")
        "cbz x0, 1f\n"
        "ldr x0, [x0, #0x50]\n"
        "cbz x0, 1f\n"
        "ldr x16, [x0, #0]\n"
        "ldr x16, [x16, #0x2e0]\n"
        "br x16\n"
        "1:\n"
        "adr x0, 2f\n"
        "b " APS5_ASM_SYMBOL("NKWebKitNullDelegate_nid_no_patch") "\n"
        "2:\n"
        ".asciz \"_ZN7WebCore11MediaPlayer26setTextTrackRepresentationEPNS_23TextTrackRepresentationE\"\n"
        APS5_ASM_FUNCTION_END("_ZN7WebCore11MediaPlayer26setTextTrackRepresentationEPNS_23TextTrackRepresentationE"));
#else
__asm__(".text\n" APS5_ASM_FUNCTION("_ZN7WebCore11MediaPlayer26setTextTrackRepresentationEPNS_23TextTrackRepresentationE")
        "test %rdi, %rdi\n"
        "jz 1f\n"
        "mov 0x50(%rdi), %rdi\n"
        "test %rdi, %rdi\n"
        "jz 1f\n"
        "mov (%rdi), %rax\n"
        "jmp *0x2e0(%rax)\n"
        "1:\n"
        "lea 2f(%rip), %rdi\n"
        "jmp " APS5_ASM_SYMBOL("NKWebKitNullDelegate_nid_no_patch") "\n"
        "2:\n"
        ".asciz \"_ZN7WebCore11MediaPlayer26setTextTrackRepresentationEPNS_23TextTrackRepresentationE\"\n"
        APS5_ASM_FUNCTION_END("_ZN7WebCore11MediaPlayer26setTextTrackRepresentationEPNS_23TextTrackRepresentationE"));
#endif

#if defined(__aarch64__)
__asm__(".text\n.p2align 2\n" APS5_ASM_FUNCTION("_ZN7WebCore11MediaPlayer27applicationWillResignActiveEv")
        "cbz x0, 1f\n"
        "ldr x0, [x0, #0x50]\n"
        "cbz x0, 1f\n"
        "ldr x16, [x0, #0]\n"
        "ldr x16, [x16, #0x348]\n"
        "br x16\n"
        "1:\n"
        "adr x0, 2f\n"
        "b " APS5_ASM_SYMBOL("NKWebKitNullDelegate_nid_no_patch") "\n"
        "2:\n"
        ".asciz \"_ZN7WebCore11MediaPlayer27applicationWillResignActiveEv\"\n"
        APS5_ASM_FUNCTION_END("_ZN7WebCore11MediaPlayer27applicationWillResignActiveEv"));
#else
__asm__(".text\n" APS5_ASM_FUNCTION("_ZN7WebCore11MediaPlayer27applicationWillResignActiveEv")
        "test %rdi, %rdi\n"
        "jz 1f\n"
        "mov 0x50(%rdi), %rdi\n"
        "test %rdi, %rdi\n"
        "jz 1f\n"
        "mov (%rdi), %rax\n"
        "jmp *0x348(%rax)\n"
        "1:\n"
        "lea 2f(%rip), %rdi\n"
        "jmp " APS5_ASM_SYMBOL("NKWebKitNullDelegate_nid_no_patch") "\n"
        "2:\n"
        ".asciz \"_ZN7WebCore11MediaPlayer27applicationWillResignActiveEv\"\n"
        APS5_ASM_FUNCTION_END("_ZN7WebCore11MediaPlayer27applicationWillResignActiveEv"));
#endif

#if defined(__aarch64__)
__asm__(".text\n.p2align 2\n" APS5_ASM_FUNCTION("_ZN7WebCore11MediaPlayer28setShouldMaintainAspectRatioEb")
        "cbz x0, 1f\n"
        "ldr x0, [x0, #0x50]\n"
        "cbz x0, 1f\n"
        "ldr x16, [x0, #0]\n"
        "ldr x16, [x16, #0x268]\n"
        "br x16\n"
        "1:\n"
        "adr x0, 2f\n"
        "b " APS5_ASM_SYMBOL("NKWebKitNullDelegate_nid_no_patch") "\n"
        "2:\n"
        ".asciz \"_ZN7WebCore11MediaPlayer28setShouldMaintainAspectRatioEb\"\n"
        APS5_ASM_FUNCTION_END("_ZN7WebCore11MediaPlayer28setShouldMaintainAspectRatioEb"));
#else
__asm__(".text\n" APS5_ASM_FUNCTION("_ZN7WebCore11MediaPlayer28setShouldMaintainAspectRatioEb")
        "test %rdi, %rdi\n"
        "jz 1f\n"
        "mov 0x50(%rdi), %rdi\n"
        "test %rdi, %rdi\n"
        "jz 1f\n"
        "mov (%rdi), %rax\n"
        "jmp *0x268(%rax)\n"
        "1:\n"
        "lea 2f(%rip), %rdi\n"
        "jmp " APS5_ASM_SYMBOL("NKWebKitNullDelegate_nid_no_patch") "\n"
        "2:\n"
        ".asciz \"_ZN7WebCore11MediaPlayer28setShouldMaintainAspectRatioEb\"\n"
        APS5_ASM_FUNCTION_END("_ZN7WebCore11MediaPlayer28setShouldMaintainAspectRatioEb"));
#endif

#if defined(__aarch64__)
__asm__(".text\n.p2align 2\n" APS5_ASM_FUNCTION("_ZN7WebCore11MediaPlayer29acceleratedCompositingEnabledEv")
        "cbz x0, 1f\n"
        "ldr x0, [x0, #0x18]\n"
        "cbz x0, 1f\n"
        "ldr x16, [x0, #0]\n"
        "ldr x16, [x16, #0x90]\n"
        "br x16\n"
        "1:\n"
        "adr x0, 2f\n"
        "b " APS5_ASM_SYMBOL("NKWebKitNullDelegate_nid_no_patch") "\n"
        "2:\n"
        ".asciz \"_ZN7WebCore11MediaPlayer29acceleratedCompositingEnabledEv\"\n"
        APS5_ASM_FUNCTION_END("_ZN7WebCore11MediaPlayer29acceleratedCompositingEnabledEv"));
#else
__asm__(".text\n" APS5_ASM_FUNCTION("_ZN7WebCore11MediaPlayer29acceleratedCompositingEnabledEv")
        "test %rdi, %rdi\n"
        "jz 1f\n"
        "mov 0x18(%rdi), %rdi\n"
        "test %rdi, %rdi\n"
        "jz 1f\n"
        "mov (%rdi), %rax\n"
        "jmp *0x90(%rax)\n"
        "1:\n"
        "lea 2f(%rip), %rdi\n"
        "jmp " APS5_ASM_SYMBOL("NKWebKitNullDelegate_nid_no_patch") "\n"
        "2:\n"
        ".asciz \"_ZN7WebCore11MediaPlayer29acceleratedCompositingEnabledEv\"\n"
        APS5_ASM_FUNCTION_END("_ZN7WebCore11MediaPlayer29acceleratedCompositingEnabledEv"));
#endif

#if defined(__aarch64__)
__asm__(".text\n.p2align 2\n" APS5_ASM_FUNCTION("_ZN7WebCore11MediaPlayer32acceleratedRenderingStateChangedEv")
        "cbz x0, 1f\n"
        "ldr x0, [x0, #0x50]\n"
        "cbz x0, 1f\n"
        "ldr x16, [x0, #0]\n"
        "ldr x16, [x16, #0x260]\n"
        "br x16\n"
        "1:\n"
        "adr x0, 2f\n"
        "b " APS5_ASM_SYMBOL("NKWebKitNullDelegate_nid_no_patch") "\n"
        "2:\n"
        ".asciz \"_ZN7WebCore11MediaPlayer32acceleratedRenderingStateChangedEv\"\n"
        APS5_ASM_FUNCTION_END("_ZN7WebCore11MediaPlayer32acceleratedRenderingStateChangedEv"));
#else
__asm__(".text\n" APS5_ASM_FUNCTION("_ZN7WebCore11MediaPlayer32acceleratedRenderingStateChangedEv")
        "test %rdi, %rdi\n"
        "jz 1f\n"
        "mov 0x50(%rdi), %rdi\n"
        "test %rdi, %rdi\n"
        "jz 1f\n"
        "mov (%rdi), %rax\n"
        "jmp *0x260(%rax)\n"
        "1:\n"
        "lea 2f(%rip), %rdi\n"
        "jmp " APS5_ASM_SYMBOL("NKWebKitNullDelegate_nid_no_patch") "\n"
        "2:\n"
        ".asciz \"_ZN7WebCore11MediaPlayer32acceleratedRenderingStateChangedEv\"\n"
        APS5_ASM_FUNCTION_END("_ZN7WebCore11MediaPlayer32acceleratedRenderingStateChangedEv"));
#endif

#if defined(__aarch64__)
__asm__(".text\n.p2align 2\n" APS5_ASM_FUNCTION("_ZN7WebCore11MediaPlayer34seekableTimeRangesLastModifiedTimeEv")
        "cbz x0, 1f\n"
        "ldr x0, [x0, #0x50]\n"
        "cbz x0, 1f\n"
        "ldr x16, [x0, #0]\n"
        "ldr x16, [x16, #0x1e8]\n"
        "br x16\n"
        "1:\n"
        "adr x0, 2f\n"
        "b " APS5_ASM_SYMBOL("NKWebKitNullDelegate_nid_no_patch") "\n"
        "2:\n"
        ".asciz \"_ZN7WebCore11MediaPlayer34seekableTimeRangesLastModifiedTimeEv\"\n"
        APS5_ASM_FUNCTION_END("_ZN7WebCore11MediaPlayer34seekableTimeRangesLastModifiedTimeEv"));
#else
__asm__(".text\n" APS5_ASM_FUNCTION("_ZN7WebCore11MediaPlayer34seekableTimeRangesLastModifiedTimeEv")
        "test %rdi, %rdi\n"
        "jz 1f\n"
        "mov 0x50(%rdi), %rdi\n"
        "test %rdi, %rdi\n"
        "jz 1f\n"
        "mov (%rdi), %rax\n"
        "jmp *0x1e8(%rax)\n"
        "1:\n"
        "lea 2f(%rip), %rdi\n"
        "jmp " APS5_ASM_SYMBOL("NKWebKitNullDelegate_nid_no_patch") "\n"
        "2:\n"
        ".asciz \"_ZN7WebCore11MediaPlayer34seekableTimeRangesLastModifiedTimeEv\"\n"
        APS5_ASM_FUNCTION_END("_ZN7WebCore11MediaPlayer34seekableTimeRangesLastModifiedTimeEv"));
#endif

#if defined(__aarch64__)
__asm__(".text\n.p2align 2\n" APS5_ASM_FUNCTION("_ZN7WebCore11MediaPlayer4playEv")
        "cbz x0, 1f\n"
        "ldr x0, [x0, #0x50]\n"
        "cbz x0, 1f\n"
        "ldr x16, [x0, #0]\n"
        "ldr x16, [x16, #0x48]\n"
        "br x16\n"
        "1:\n"
        "adr x0, 2f\n"
        "b " APS5_ASM_SYMBOL("NKWebKitNullDelegate_nid_no_patch") "\n"
        "2:\n"
        ".asciz \"_ZN7WebCore11MediaPlayer4playEv\"\n"
        APS5_ASM_FUNCTION_END("_ZN7WebCore11MediaPlayer4playEv"));
#else
__asm__(".text\n" APS5_ASM_FUNCTION("_ZN7WebCore11MediaPlayer4playEv")
        "test %rdi, %rdi\n"
        "jz 1f\n"
        "mov 0x50(%rdi), %rdi\n"
        "test %rdi, %rdi\n"
        "jz 1f\n"
        "mov (%rdi), %rax\n"
        "jmp *0x48(%rax)\n"
        "1:\n"
        "lea 2f(%rip), %rdi\n"
        "jmp " APS5_ASM_SYMBOL("NKWebKitNullDelegate_nid_no_patch") "\n"
        "2:\n"
        ".asciz \"_ZN7WebCore11MediaPlayer4playEv\"\n"
        APS5_ASM_FUNCTION_END("_ZN7WebCore11MediaPlayer4playEv"));
#endif

#if defined(__aarch64__)
__asm__(".text\n.p2align 2\n" APS5_ASM_FUNCTION("_ZN7WebCore11MediaPlayer4seekERKN3WTF9MediaTimeE")
        "cbz x0, 1f\n"
        "ldr x0, [x0, #0x50]\n"
        "cbz x0, 1f\n"
        "ldr x16, [x0, #0]\n"
        "ldr x16, [x16, #0x110]\n"
        "br x16\n"
        "1:\n"
        "adr x0, 2f\n"
        "b " APS5_ASM_SYMBOL("NKWebKitNullDelegate_nid_no_patch") "\n"
        "2:\n"
        ".asciz \"_ZN7WebCore11MediaPlayer4seekERKN3WTF9MediaTimeE\"\n"
        APS5_ASM_FUNCTION_END("_ZN7WebCore11MediaPlayer4seekERKN3WTF9MediaTimeE"));
#else
__asm__(".text\n" APS5_ASM_FUNCTION("_ZN7WebCore11MediaPlayer4seekERKN3WTF9MediaTimeE")
        "test %rdi, %rdi\n"
        "jz 1f\n"
        "mov 0x50(%rdi), %rdi\n"
        "test %rdi, %rdi\n"
        "jz 1f\n"
        "mov (%rdi), %rax\n"
        "jmp *0x110(%rax)\n"
        "1:\n"
        "lea 2f(%rip), %rdi\n"
        "jmp " APS5_ASM_SYMBOL("NKWebKitNullDelegate_nid_no_patch") "\n"
        "2:\n"
        ".asciz \"_ZN7WebCore11MediaPlayer4seekERKN3WTF9MediaTimeE\"\n"
        APS5_ASM_FUNCTION_END("_ZN7WebCore11MediaPlayer4seekERKN3WTF9MediaTimeE"));
#endif

#if defined(__aarch64__)
__asm__(".text\n.p2align 2\n" APS5_ASM_FUNCTION("_ZN7WebCore11MediaPlayer5paintERNS_15GraphicsContextERKNS_9FloatRectE")
        "cbz x0, 1f\n"
        "ldr x0, [x0, #0x50]\n"
        "cbz x0, 1f\n"
        "ldr x16, [x0, #0]\n"
        "ldr x16, [x16, #0x218]\n"
        "br x16\n"
        "1:\n"
        "adr x0, 2f\n"
        "b " APS5_ASM_SYMBOL("NKWebKitNullDelegate_nid_no_patch") "\n"
        "2:\n"
        ".asciz \"_ZN7WebCore11MediaPlayer5paintERNS_15GraphicsContextERKNS_9FloatRectE\"\n"
        APS5_ASM_FUNCTION_END("_ZN7WebCore11MediaPlayer5paintERNS_15GraphicsContextERKNS_9FloatRectE"));
#else
__asm__(".text\n" APS5_ASM_FUNCTION("_ZN7WebCore11MediaPlayer5paintERNS_15GraphicsContextERKNS_9FloatRectE")
        "test %rdi, %rdi\n"
        "jz 1f\n"
        "mov 0x50(%rdi), %rdi\n"
        "test %rdi, %rdi\n"
        "jz 1f\n"
        "mov (%rdi), %rax\n"
        "jmp *0x218(%rax)\n"
        "1:\n"
        "lea 2f(%rip), %rdi\n"
        "jmp " APS5_ASM_SYMBOL("NKWebKitNullDelegate_nid_no_patch") "\n"
        "2:\n"
        ".asciz \"_ZN7WebCore11MediaPlayer5paintERNS_15GraphicsContextERKNS_9FloatRectE\"\n"
        APS5_ASM_FUNCTION_END("_ZN7WebCore11MediaPlayer5paintERNS_15GraphicsContextERKNS_9FloatRectE"));
#endif

#if defined(__aarch64__)
__asm__(".text\n.p2align 2\n" APS5_ASM_FUNCTION("_ZN7WebCore11MediaPlayer5pauseEv")
        "cbz x0, 1f\n"
        "ldr x0, [x0, #0x50]\n"
        "cbz x0, 1f\n"
        "ldr x16, [x0, #0]\n"
        "ldr x16, [x16, #0x50]\n"
        "br x16\n"
        "1:\n"
        "adr x0, 2f\n"
        "b " APS5_ASM_SYMBOL("NKWebKitNullDelegate_nid_no_patch") "\n"
        "2:\n"
        ".asciz \"_ZN7WebCore11MediaPlayer5pauseEv\"\n"
        APS5_ASM_FUNCTION_END("_ZN7WebCore11MediaPlayer5pauseEv"));
#else
__asm__(".text\n" APS5_ASM_FUNCTION("_ZN7WebCore11MediaPlayer5pauseEv")
        "test %rdi, %rdi\n"
        "jz 1f\n"
        "mov 0x50(%rdi), %rdi\n"
        "test %rdi, %rdi\n"
        "jz 1f\n"
        "mov (%rdi), %rax\n"
        "jmp *0x50(%rax)\n"
        "1:\n"
        "lea 2f(%rip), %rdi\n"
        "jmp " APS5_ASM_SYMBOL("NKWebKitNullDelegate_nid_no_patch") "\n"
        "2:\n"
        ".asciz \"_ZN7WebCore11MediaPlayer5pauseEv\"\n"
        APS5_ASM_FUNCTION_END("_ZN7WebCore11MediaPlayer5pauseEv"));
#endif

#if defined(__aarch64__)
__asm__(".text\n.p2align 2\n" APS5_ASM_FUNCTION("_ZN7WebCore11MediaPlayer7repaintEv")
        "cbz x0, 1f\n"
        "ldr x0, [x0, #0x18]\n"
        "cbz x0, 1f\n"
        "ldr x16, [x0, #0]\n"
        "ldr x16, [x16, #0x58]\n"
        "br x16\n"
        "1:\n"
        "adr x0, 2f\n"
        "b " APS5_ASM_SYMBOL("NKWebKitNullDelegate_nid_no_patch") "\n"
        "2:\n"
        ".asciz \"_ZN7WebCore11MediaPlayer7repaintEv\"\n"
        APS5_ASM_FUNCTION_END("_ZN7WebCore11MediaPlayer7repaintEv"));
#else
__asm__(".text\n" APS5_ASM_FUNCTION("_ZN7WebCore11MediaPlayer7repaintEv")
        "test %rdi, %rdi\n"
        "jz 1f\n"
        "mov 0x18(%rdi), %rdi\n"
        "test %rdi, %rdi\n"
        "jz 1f\n"
        "mov (%rdi), %rax\n"
        "jmp *0x58(%rax)\n"
        "1:\n"
        "lea 2f(%rip), %rdi\n"
        "jmp " APS5_ASM_SYMBOL("NKWebKitNullDelegate_nid_no_patch") "\n"
        "2:\n"
        ".asciz \"_ZN7WebCore11MediaPlayer7repaintEv\"\n"
        APS5_ASM_FUNCTION_END("_ZN7WebCore11MediaPlayer7repaintEv"));
#endif

#if defined(__aarch64__)
__asm__(".text\n.p2align 2\n" APS5_ASM_FUNCTION("_ZN7WebCore11MediaPlayer7setRateEd")
        "cbz x0, 1f\n"
        "ldr x0, [x0, #0x50]\n"
        "cbz x0, 1f\n"
        "ldr x16, [x0, #0]\n"
        "ldr x16, [x16, #0x140]\n"
        "br x16\n"
        "1:\n"
        "adr x0, 2f\n"
        "b " APS5_ASM_SYMBOL("NKWebKitNullDelegate_nid_no_patch") "\n"
        "2:\n"
        ".asciz \"_ZN7WebCore11MediaPlayer7setRateEd\"\n"
        APS5_ASM_FUNCTION_END("_ZN7WebCore11MediaPlayer7setRateEd"));
#else
__asm__(".text\n" APS5_ASM_FUNCTION("_ZN7WebCore11MediaPlayer7setRateEd")
        "test %rdi, %rdi\n"
        "jz 1f\n"
        "mov 0x50(%rdi), %rdi\n"
        "test %rdi, %rdi\n"
        "jz 1f\n"
        "mov (%rdi), %rax\n"
        "jmp *0x140(%rax)\n"
        "1:\n"
        "lea 2f(%rip), %rdi\n"
        "jmp " APS5_ASM_SYMBOL("NKWebKitNullDelegate_nid_no_patch") "\n"
        "2:\n"
        ".asciz \"_ZN7WebCore11MediaPlayer7setRateEd\"\n"
        APS5_ASM_FUNCTION_END("_ZN7WebCore11MediaPlayer7setRateEd"));
#endif

#if defined(__aarch64__)
__asm__(".text\n.p2align 2\n" APS5_ASM_FUNCTION("_ZN7WebCore16HTMLInputElement11selectColorEN3WTF10StringViewE")
        "cbz x0, 1f\n"
        "ldr x0, [x0, #0xf8]\n"
        "cbz x0, 1f\n"
        "ldr x16, [x0, #0]\n"
        "ldr x16, [x16, #0x348]\n"
        "br x16\n"
        "1:\n"
        "adr x0, 2f\n"
        "b " APS5_ASM_SYMBOL("NKWebKitNullDelegate_nid_no_patch") "\n"
        "2:\n"
        ".asciz \"_ZN7WebCore16HTMLInputElement11selectColorEN3WTF10StringViewE\"\n"
        APS5_ASM_FUNCTION_END("_ZN7WebCore16HTMLInputElement11selectColorEN3WTF10StringViewE"));
#else
__asm__(".text\n" APS5_ASM_FUNCTION("_ZN7WebCore16HTMLInputElement11selectColorEN3WTF10StringViewE")
        "test %rdi, %rdi\n"
        "jz 1f\n"
        "mov 0xf8(%rdi), %rdi\n"
        "test %rdi, %rdi\n"
        "jz 1f\n"
        "mov (%rdi), %rax\n"
        "jmp *0x348(%rax)\n"
        "1:\n"
        "lea 2f(%rip), %rdi\n"
        "jmp " APS5_ASM_SYMBOL("NKWebKitNullDelegate_nid_no_patch") "\n"
        "2:\n"
        ".asciz \"_ZN7WebCore16HTMLInputElement11selectColorEN3WTF10StringViewE\"\n"
        APS5_ASM_FUNCTION_END("_ZN7WebCore16HTMLInputElement11selectColorEN3WTF10StringViewE"));
#endif

#if defined(__aarch64__)
__asm__(".text\n.p2align 2\n" APS5_ASM_FUNCTION("_ZN7WebCore16HTMLInputElement5filesEv")
        "cbz x0, 1f\n"
        "ldr x0, [x0, #0xf8]\n"
        "cbz x0, 1f\n"
        "ldr x16, [x0, #0]\n"
        "ldr x16, [x16, #0x278]\n"
        "br x16\n"
        "1:\n"
        "adr x0, 2f\n"
        "b " APS5_ASM_SYMBOL("NKWebKitNullDelegate_nid_no_patch") "\n"
        "2:\n"
        ".asciz \"_ZN7WebCore16HTMLInputElement5filesEv\"\n"
        APS5_ASM_FUNCTION_END("_ZN7WebCore16HTMLInputElement5filesEv"));
#else
__asm__(".text\n" APS5_ASM_FUNCTION("_ZN7WebCore16HTMLInputElement5filesEv")
        "test %rdi, %rdi\n"
        "jz 1f\n"
        "mov 0xf8(%rdi), %rdi\n"
        "test %rdi, %rdi\n"
        "jz 1f\n"
        "mov (%rdi), %rax\n"
        "jmp *0x278(%rax)\n"
        "1:\n"
        "lea 2f(%rip), %rdi\n"
        "jmp " APS5_ASM_SYMBOL("NKWebKitNullDelegate_nid_no_patch") "\n"
        "2:\n"
        ".asciz \"_ZN7WebCore16HTMLInputElement5filesEv\"\n"
        APS5_ASM_FUNCTION_END("_ZN7WebCore16HTMLInputElement5filesEv"));
#endif

#if defined(__aarch64__)
__asm__(".text\n.p2align 2\n" APS5_ASM_FUNCTION("_ZN7WebCore18RenderLayerBacking30setIsTrackingDisplayListReplayEb")
        "cbz x0, 1f\n"
        "ldr x0, [x0, #0x38]\n"
        "cbz x0, 1f\n"
        "ldr x16, [x0, #0]\n"
        "ldr x16, [x16, #0x2b0]\n"
        "br x16\n"
        "1:\n"
        "adr x0, 2f\n"
        "b " APS5_ASM_SYMBOL("NKWebKitNullDelegate_nid_no_patch") "\n"
        "2:\n"
        ".asciz \"_ZN7WebCore18RenderLayerBacking30setIsTrackingDisplayListReplayEb\"\n"
        APS5_ASM_FUNCTION_END("_ZN7WebCore18RenderLayerBacking30setIsTrackingDisplayListReplayEb"));
#else
__asm__(".text\n" APS5_ASM_FUNCTION("_ZN7WebCore18RenderLayerBacking30setIsTrackingDisplayListReplayEb")
        "test %rdi, %rdi\n"
        "jz 1f\n"
        "mov 0x38(%rdi), %rdi\n"
        "test %rdi, %rdi\n"
        "jz 1f\n"
        "mov (%rdi), %rax\n"
        "jmp *0x2b0(%rax)\n"
        "1:\n"
        "lea 2f(%rip), %rdi\n"
        "jmp " APS5_ASM_SYMBOL("NKWebKitNullDelegate_nid_no_patch") "\n"
        "2:\n"
        ".asciz \"_ZN7WebCore18RenderLayerBacking30setIsTrackingDisplayListReplayEb\"\n"
        APS5_ASM_FUNCTION_END("_ZN7WebCore18RenderLayerBacking30setIsTrackingDisplayListReplayEb"));
#endif

#if defined(__aarch64__)
__asm__(".text\n.p2align 2\n" APS5_ASM_FUNCTION("_ZN7WebCore22CanvasRenderingContext5derefEv")
        "cbz x0, 1f\n"
        "ldr x0, [x0, #0x18]\n"
        "cbz x0, 1f\n"
        "ldr x16, [x0, #0]\n"
        "ldr x16, [x16, #0x18]\n"
        "br x16\n"
        "1:\n"
        "adr x0, 2f\n"
        "b " APS5_ASM_SYMBOL("NKWebKitNullDelegate_nid_no_patch") "\n"
        "2:\n"
        ".asciz \"_ZN7WebCore22CanvasRenderingContext5derefEv\"\n"
        APS5_ASM_FUNCTION_END("_ZN7WebCore22CanvasRenderingContext5derefEv"));
#else
__asm__(".text\n" APS5_ASM_FUNCTION("_ZN7WebCore22CanvasRenderingContext5derefEv")
        "test %rdi, %rdi\n"
        "jz 1f\n"
        "mov 0x18(%rdi), %rdi\n"
        "test %rdi, %rdi\n"
        "jz 1f\n"
        "mov (%rdi), %rax\n"
        "jmp *0x18(%rax)\n"
        "1:\n"
        "lea 2f(%rip), %rdi\n"
        "jmp " APS5_ASM_SYMBOL("NKWebKitNullDelegate_nid_no_patch") "\n"
        "2:\n"
        ".asciz \"_ZN7WebCore22CanvasRenderingContext5derefEv\"\n"
        APS5_ASM_FUNCTION_END("_ZN7WebCore22CanvasRenderingContext5derefEv"));
#endif

#if defined(__aarch64__)
__asm__(".text\n.p2align 2\n" APS5_ASM_FUNCTION("_ZN7WebCore4Page23clearUndoRedoOperationsEv")
        "cbz x0, 1f\n"
        "ldr x0, [x0, #0x78]\n"
        "cbz x0, 1f\n"
        "ldr x16, [x0, #0]\n"
        "ldr x16, [x16, #0x128]\n"
        "br x16\n"
        "1:\n"
        "adr x0, 2f\n"
        "b " APS5_ASM_SYMBOL("NKWebKitNullDelegate_nid_no_patch") "\n"
        "2:\n"
        ".asciz \"_ZN7WebCore4Page23clearUndoRedoOperationsEv\"\n"
        APS5_ASM_FUNCTION_END("_ZN7WebCore4Page23clearUndoRedoOperationsEv"));
#else
__asm__(".text\n" APS5_ASM_FUNCTION("_ZN7WebCore4Page23clearUndoRedoOperationsEv")
        "test %rdi, %rdi\n"
        "jz 1f\n"
        "mov 0x78(%rdi), %rdi\n"
        "test %rdi, %rdi\n"
        "jz 1f\n"
        "mov (%rdi), %rax\n"
        "jmp *0x128(%rax)\n"
        "1:\n"
        "lea 2f(%rip), %rdi\n"
        "jmp " APS5_ASM_SYMBOL("NKWebKitNullDelegate_nid_no_patch") "\n"
        "2:\n"
        ".asciz \"_ZN7WebCore4Page23clearUndoRedoOperationsEv\"\n"
        APS5_ASM_FUNCTION_END("_ZN7WebCore4Page23clearUndoRedoOperationsEv"));
#endif

#if defined(__aarch64__)
__asm__(".text\n.p2align 2\n" APS5_ASM_FUNCTION("_ZN7WebCore6Chrome23enableSuddenTerminationEv")
        "cbz x0, 1f\n"
        "ldr x0, [x0, #0x10]\n"
        "cbz x0, 1f\n"
        "ldr x16, [x0, #0]\n"
        "ldr x16, [x16, #0x388]\n"
        "br x16\n"
        "1:\n"
        "adr x0, 2f\n"
        "b " APS5_ASM_SYMBOL("NKWebKitNullDelegate_nid_no_patch") "\n"
        "2:\n"
        ".asciz \"_ZN7WebCore6Chrome23enableSuddenTerminationEv\"\n"
        APS5_ASM_FUNCTION_END("_ZN7WebCore6Chrome23enableSuddenTerminationEv"));
#else
__asm__(".text\n" APS5_ASM_FUNCTION("_ZN7WebCore6Chrome23enableSuddenTerminationEv")
        "test %rdi, %rdi\n"
        "jz 1f\n"
        "mov 0x10(%rdi), %rdi\n"
        "test %rdi, %rdi\n"
        "jz 1f\n"
        "mov (%rdi), %rax\n"
        "jmp *0x388(%rax)\n"
        "1:\n"
        "lea 2f(%rip), %rdi\n"
        "jmp " APS5_ASM_SYMBOL("NKWebKitNullDelegate_nid_no_patch") "\n"
        "2:\n"
        ".asciz \"_ZN7WebCore6Chrome23enableSuddenTerminationEv\"\n"
        APS5_ASM_FUNCTION_END("_ZN7WebCore6Chrome23enableSuddenTerminationEv"));
#endif

#if defined(__aarch64__)
__asm__(".text\n.p2align 2\n" APS5_ASM_FUNCTION("_ZN7WebCore6Chrome24disableSuddenTerminationEv")
        "cbz x0, 1f\n"
        "ldr x0, [x0, #0x10]\n"
        "cbz x0, 1f\n"
        "ldr x16, [x0, #0]\n"
        "ldr x16, [x16, #0x390]\n"
        "br x16\n"
        "1:\n"
        "adr x0, 2f\n"
        "b " APS5_ASM_SYMBOL("NKWebKitNullDelegate_nid_no_patch") "\n"
        "2:\n"
        ".asciz \"_ZN7WebCore6Chrome24disableSuddenTerminationEv\"\n"
        APS5_ASM_FUNCTION_END("_ZN7WebCore6Chrome24disableSuddenTerminationEv"));
#else
__asm__(".text\n" APS5_ASM_FUNCTION("_ZN7WebCore6Chrome24disableSuddenTerminationEv")
        "test %rdi, %rdi\n"
        "jz 1f\n"
        "mov 0x10(%rdi), %rdi\n"
        "test %rdi, %rdi\n"
        "jz 1f\n"
        "mov (%rdi), %rax\n"
        "jmp *0x390(%rax)\n"
        "1:\n"
        "lea 2f(%rip), %rdi\n"
        "jmp " APS5_ASM_SYMBOL("NKWebKitNullDelegate_nid_no_patch") "\n"
        "2:\n"
        ".asciz \"_ZN7WebCore6Chrome24disableSuddenTerminationEv\"\n"
        APS5_ASM_FUNCTION_END("_ZN7WebCore6Chrome24disableSuddenTerminationEv"));
#endif

#if defined(__aarch64__)
__asm__(".text\n.p2align 2\n" APS5_ASM_FUNCTION("_ZNK7WebCore11FrameLoader6pageIDEv")
        "cbz x0, 1f\n"
        "ldr x0, [x0, #0x8]\n"
        "cbz x0, 1f\n"
        "ldr x16, [x0, #0]\n"
        "ldr x16, [x16, #0x28]\n"
        "br x16\n"
        "1:\n"
        "adr x0, 2f\n"
        "b " APS5_ASM_SYMBOL("NKWebKitNullDelegate_nid_no_patch") "\n"
        "2:\n"
        ".asciz \"_ZNK7WebCore11FrameLoader6pageIDEv\"\n"
        APS5_ASM_FUNCTION_END("_ZNK7WebCore11FrameLoader6pageIDEv"));
#else
__asm__(".text\n" APS5_ASM_FUNCTION("_ZNK7WebCore11FrameLoader6pageIDEv")
        "test %rdi, %rdi\n"
        "jz 1f\n"
        "mov 0x8(%rdi), %rdi\n"
        "test %rdi, %rdi\n"
        "jz 1f\n"
        "mov (%rdi), %rax\n"
        "jmp *0x28(%rax)\n"
        "1:\n"
        "lea 2f(%rip), %rdi\n"
        "jmp " APS5_ASM_SYMBOL("NKWebKitNullDelegate_nid_no_patch") "\n"
        "2:\n"
        ".asciz \"_ZNK7WebCore11FrameLoader6pageIDEv\"\n"
        APS5_ASM_FUNCTION_END("_ZNK7WebCore11FrameLoader6pageIDEv"));
#endif

#if defined(__aarch64__)
__asm__(".text\n.p2align 2\n" APS5_ASM_FUNCTION("_ZNK7WebCore11FrameLoader7frameIDEv")
        "cbz x0, 1f\n"
        "ldr x0, [x0, #0x8]\n"
        "cbz x0, 1f\n"
        "ldr x16, [x0, #0]\n"
        "ldr x16, [x16, #0x30]\n"
        "br x16\n"
        "1:\n"
        "adr x0, 2f\n"
        "b " APS5_ASM_SYMBOL("NKWebKitNullDelegate_nid_no_patch") "\n"
        "2:\n"
        ".asciz \"_ZNK7WebCore11FrameLoader7frameIDEv\"\n"
        APS5_ASM_FUNCTION_END("_ZNK7WebCore11FrameLoader7frameIDEv"));
#else
__asm__(".text\n" APS5_ASM_FUNCTION("_ZNK7WebCore11FrameLoader7frameIDEv")
        "test %rdi, %rdi\n"
        "jz 1f\n"
        "mov 0x8(%rdi), %rdi\n"
        "test %rdi, %rdi\n"
        "jz 1f\n"
        "mov (%rdi), %rax\n"
        "jmp *0x30(%rax)\n"
        "1:\n"
        "lea 2f(%rip), %rdi\n"
        "jmp " APS5_ASM_SYMBOL("NKWebKitNullDelegate_nid_no_patch") "\n"
        "2:\n"
        ".asciz \"_ZNK7WebCore11FrameLoader7frameIDEv\"\n"
        APS5_ASM_FUNCTION_END("_ZNK7WebCore11FrameLoader7frameIDEv"));
#endif

#if defined(__aarch64__)
__asm__(".text\n.p2align 2\n" APS5_ASM_FUNCTION("_ZNK7WebCore11MediaPlayer13isVideoPlayerEv")
        "cbz x0, 1f\n"
        "ldr x0, [x0, #0x18]\n"
        "cbz x0, 1f\n"
        "ldr x16, [x0, #0]\n"
        "ldr x16, [x16, #0xd0]\n"
        "br x16\n"
        "1:\n"
        "adr x0, 2f\n"
        "b " APS5_ASM_SYMBOL("NKWebKitNullDelegate_nid_no_patch") "\n"
        "2:\n"
        ".asciz \"_ZNK7WebCore11MediaPlayer13isVideoPlayerEv\"\n"
        APS5_ASM_FUNCTION_END("_ZNK7WebCore11MediaPlayer13isVideoPlayerEv"));
#else
__asm__(".text\n" APS5_ASM_FUNCTION("_ZNK7WebCore11MediaPlayer13isVideoPlayerEv")
        "test %rdi, %rdi\n"
        "jz 1f\n"
        "mov 0x18(%rdi), %rdi\n"
        "test %rdi, %rdi\n"
        "jz 1f\n"
        "mov (%rdi), %rax\n"
        "jmp *0xd0(%rax)\n"
        "1:\n"
        "lea 2f(%rip), %rdi\n"
        "jmp " APS5_ASM_SYMBOL("NKWebKitNullDelegate_nid_no_patch") "\n"
        "2:\n"
        ".asciz \"_ZNK7WebCore11MediaPlayer13isVideoPlayerEv\"\n"
        APS5_ASM_FUNCTION_END("_ZNK7WebCore11MediaPlayer13isVideoPlayerEv"));
#endif

#if defined(__aarch64__)
__asm__(".text\n.p2align 2\n" APS5_ASM_FUNCTION("_ZNK7WebCore11MediaPlayer13movieLoadTypeEv")
        "cbz x0, 1f\n"
        "ldr x0, [x0, #0x50]\n"
        "cbz x0, 1f\n"
        "ldr x16, [x0, #0]\n"
        "ldr x16, [x16, #0x288]\n"
        "br x16\n"
        "1:\n"
        "adr x0, 2f\n"
        "b " APS5_ASM_SYMBOL("NKWebKitNullDelegate_nid_no_patch") "\n"
        "2:\n"
        ".asciz \"_ZNK7WebCore11MediaPlayer13movieLoadTypeEv\"\n"
        APS5_ASM_FUNCTION_END("_ZNK7WebCore11MediaPlayer13movieLoadTypeEv"));
#else
__asm__(".text\n" APS5_ASM_FUNCTION("_ZNK7WebCore11MediaPlayer13movieLoadTypeEv")
        "test %rdi, %rdi\n"
        "jz 1f\n"
        "mov 0x50(%rdi), %rdi\n"
        "test %rdi, %rdi\n"
        "jz 1f\n"
        "mov (%rdi), %rax\n"
        "jmp *0x288(%rax)\n"
        "1:\n"
        "lea 2f(%rip), %rdi\n"
        "jmp " APS5_ASM_SYMBOL("NKWebKitNullDelegate_nid_no_patch") "\n"
        "2:\n"
        ".asciz \"_ZNK7WebCore11MediaPlayer13movieLoadTypeEv\"\n"
        APS5_ASM_FUNCTION_END("_ZNK7WebCore11MediaPlayer13movieLoadTypeEv"));
#endif

#if defined(__aarch64__)
__asm__(".text\n.p2align 2\n" APS5_ASM_FUNCTION("_ZNK7WebCore11MediaPlayer13platformLayerEv")
        "cbz x0, 1f\n"
        "ldr x0, [x0, #0x50]\n"
        "cbz x0, 1f\n"
        "ldr x16, [x0, #0]\n"
        "ldr x16, [x16, #0x38]\n"
        "br x16\n"
        "1:\n"
        "adr x0, 2f\n"
        "b " APS5_ASM_SYMBOL("NKWebKitNullDelegate_nid_no_patch") "\n"
        "2:\n"
        ".asciz \"_ZNK7WebCore11MediaPlayer13platformLayerEv\"\n"
        APS5_ASM_FUNCTION_END("_ZNK7WebCore11MediaPlayer13platformLayerEv"));
#else
__asm__(".text\n" APS5_ASM_FUNCTION("_ZNK7WebCore11MediaPlayer13platformLayerEv")
        "test %rdi, %rdi\n"
        "jz 1f\n"
        "mov 0x50(%rdi), %rdi\n"
        "test %rdi, %rdi\n"
        "jz 1f\n"
        "mov (%rdi), %rax\n"
        "jmp *0x38(%rax)\n"
        "1:\n"
        "lea 2f(%rip), %rdi\n"
        "jmp " APS5_ASM_SYMBOL("NKWebKitNullDelegate_nid_no_patch") "\n"
        "2:\n"
        ".asciz \"_ZNK7WebCore11MediaPlayer13platformLayerEv\"\n"
        APS5_ASM_FUNCTION_END("_ZNK7WebCore11MediaPlayer13platformLayerEv"));
#endif

#if defined(__aarch64__)
__asm__(".text\n.p2align 2\n" APS5_ASM_FUNCTION("_ZNK7WebCore11MediaPlayer13requestedRateEv")
        "cbz x0, 1f\n"
        "ldr x0, [x0, #0x18]\n"
        "cbz x0, 1f\n"
        "ldr x16, [x0, #0]\n"
        "ldr x16, [x16, #0x180]\n"
        "br x16\n"
        "1:\n"
        "adr x0, 2f\n"
        "b " APS5_ASM_SYMBOL("NKWebKitNullDelegate_nid_no_patch") "\n"
        "2:\n"
        ".asciz \"_ZNK7WebCore11MediaPlayer13requestedRateEv\"\n"
        APS5_ASM_FUNCTION_END("_ZNK7WebCore11MediaPlayer13requestedRateEv"));
#else
__asm__(".text\n" APS5_ASM_FUNCTION("_ZNK7WebCore11MediaPlayer13requestedRateEv")
        "test %rdi, %rdi\n"
        "jz 1f\n"
        "mov 0x18(%rdi), %rdi\n"
        "test %rdi, %rdi\n"
        "jz 1f\n"
        "mov (%rdi), %rax\n"
        "jmp *0x180(%rax)\n"
        "1:\n"
        "lea 2f(%rip), %rdi\n"
        "jmp " APS5_ASM_SYMBOL("NKWebKitNullDelegate_nid_no_patch") "\n"
        "2:\n"
        ".asciz \"_ZNK7WebCore11MediaPlayer13requestedRateEv\"\n"
        APS5_ASM_FUNCTION_END("_ZNK7WebCore11MediaPlayer13requestedRateEv"));
#endif

#if defined(__aarch64__)
__asm__(".text\n.p2align 2\n" APS5_ASM_FUNCTION("_ZNK7WebCore11MediaPlayer16canSaveMediaDataEv")
        "cbz x0, 1f\n"
        "ldr x0, [x0, #0x50]\n"
        "cbz x0, 1f\n"
        "ldr x16, [x0, #0]\n"
        "ldr x16, [x16, #0x88]\n"
        "br x16\n"
        "1:\n"
        "adr x0, 2f\n"
        "b " APS5_ASM_SYMBOL("NKWebKitNullDelegate_nid_no_patch") "\n"
        "2:\n"
        ".asciz \"_ZNK7WebCore11MediaPlayer16canSaveMediaDataEv\"\n"
        APS5_ASM_FUNCTION_END("_ZNK7WebCore11MediaPlayer16canSaveMediaDataEv"));
#else
__asm__(".text\n" APS5_ASM_FUNCTION("_ZNK7WebCore11MediaPlayer16canSaveMediaDataEv")
        "test %rdi, %rdi\n"
        "jz 1f\n"
        "mov 0x50(%rdi), %rdi\n"
        "test %rdi, %rdi\n"
        "jz 1f\n"
        "mov (%rdi), %rax\n"
        "jmp *0x88(%rax)\n"
        "1:\n"
        "lea 2f(%rip), %rdi\n"
        "jmp " APS5_ASM_SYMBOL("NKWebKitNullDelegate_nid_no_patch") "\n"
        "2:\n"
        ".asciz \"_ZNK7WebCore11MediaPlayer16canSaveMediaDataEv\"\n"
        APS5_ASM_FUNCTION_END("_ZNK7WebCore11MediaPlayer16canSaveMediaDataEv"));
#endif

#if defined(__aarch64__)
__asm__(".text\n.p2align 2\n" APS5_ASM_FUNCTION("_ZNK7WebCore11MediaPlayer16supportsScanningEv")
        "cbz x0, 1f\n"
        "ldr x0, [x0, #0x50]\n"
        "cbz x0, 1f\n"
        "ldr x16, [x0, #0]\n"
        "ldr x16, [x16, #0x70]\n"
        "br x16\n"
        "1:\n"
        "adr x0, 2f\n"
        "b " APS5_ASM_SYMBOL("NKWebKitNullDelegate_nid_no_patch") "\n"
        "2:\n"
        ".asciz \"_ZNK7WebCore11MediaPlayer16supportsScanningEv\"\n"
        APS5_ASM_FUNCTION_END("_ZNK7WebCore11MediaPlayer16supportsScanningEv"));
#else
__asm__(".text\n" APS5_ASM_FUNCTION("_ZNK7WebCore11MediaPlayer16supportsScanningEv")
        "test %rdi, %rdi\n"
        "jz 1f\n"
        "mov 0x50(%rdi), %rdi\n"
        "test %rdi, %rdi\n"
        "jz 1f\n"
        "mov (%rdi), %rax\n"
        "jmp *0x70(%rax)\n"
        "1:\n"
        "lea 2f(%rip), %rdi\n"
        "jmp " APS5_ASM_SYMBOL("NKWebKitNullDelegate_nid_no_patch") "\n"
        "2:\n"
        ".asciz \"_ZNK7WebCore11MediaPlayer16supportsScanningEv\"\n"
        APS5_ASM_FUNCTION_END("_ZNK7WebCore11MediaPlayer16supportsScanningEv"));
#endif

#if defined(__aarch64__)
__asm__(".text\n.p2align 2\n" APS5_ASM_FUNCTION("_ZNK7WebCore11MediaPlayer17decodedFrameCountEv")
        "cbz x0, 1f\n"
        "ldr x0, [x0, #0x50]\n"
        "cbz x0, 1f\n"
        "ldr x16, [x0, #0]\n"
        "ldr x16, [x16, #0x2a8]\n"
        "br x16\n"
        "1:\n"
        "adr x0, 2f\n"
        "b " APS5_ASM_SYMBOL("NKWebKitNullDelegate_nid_no_patch") "\n"
        "2:\n"
        ".asciz \"_ZNK7WebCore11MediaPlayer17decodedFrameCountEv\"\n"
        APS5_ASM_FUNCTION_END("_ZNK7WebCore11MediaPlayer17decodedFrameCountEv"));
#else
__asm__(".text\n" APS5_ASM_FUNCTION("_ZNK7WebCore11MediaPlayer17decodedFrameCountEv")
        "test %rdi, %rdi\n"
        "jz 1f\n"
        "mov 0x50(%rdi), %rdi\n"
        "test %rdi, %rdi\n"
        "jz 1f\n"
        "mov (%rdi), %rax\n"
        "jmp *0x2a8(%rax)\n"
        "1:\n"
        "lea 2f(%rip), %rdi\n"
        "jmp " APS5_ASM_SYMBOL("NKWebKitNullDelegate_nid_no_patch") "\n"
        "2:\n"
        ".asciz \"_ZNK7WebCore11MediaPlayer17decodedFrameCountEv\"\n"
        APS5_ASM_FUNCTION_END("_ZNK7WebCore11MediaPlayer17decodedFrameCountEv"));
#endif

#if defined(__aarch64__)
__asm__(".text\n.p2align 2\n" APS5_ASM_FUNCTION("_ZNK7WebCore11MediaPlayer17doesHaveAttributeERKN3WTF10AtomStringEPS2_")
        "cbz x0, 1f\n"
        "ldr x0, [x0, #0x18]\n"
        "cbz x0, 1f\n"
        "ldr x16, [x0, #0]\n"
        "ldr x16, [x16, #0x108]\n"
        "br x16\n"
        "1:\n"
        "adr x0, 2f\n"
        "b " APS5_ASM_SYMBOL("NKWebKitNullDelegate_nid_no_patch") "\n"
        "2:\n"
        ".asciz \"_ZNK7WebCore11MediaPlayer17doesHaveAttributeERKN3WTF10AtomStringEPS2_\"\n"
        APS5_ASM_FUNCTION_END("_ZNK7WebCore11MediaPlayer17doesHaveAttributeERKN3WTF10AtomStringEPS2_"));
#else
__asm__(".text\n" APS5_ASM_FUNCTION("_ZNK7WebCore11MediaPlayer17doesHaveAttributeERKN3WTF10AtomStringEPS2_")
        "test %rdi, %rdi\n"
        "jz 1f\n"
        "mov 0x18(%rdi), %rdi\n"
        "test %rdi, %rdi\n"
        "jz 1f\n"
        "mov (%rdi), %rax\n"
        "jmp *0x108(%rax)\n"
        "1:\n"
        "lea 2f(%rip), %rdi\n"
        "jmp " APS5_ASM_SYMBOL("NKWebKitNullDelegate_nid_no_patch") "\n"
        "2:\n"
        ".asciz \"_ZNK7WebCore11MediaPlayer17doesHaveAttributeERKN3WTF10AtomStringEPS2_\"\n"
        APS5_ASM_FUNCTION_END("_ZNK7WebCore11MediaPlayer17doesHaveAttributeERKN3WTF10AtomStringEPS2_"));
#endif

#if defined(__aarch64__)
__asm__(".text\n.p2align 2\n" APS5_ASM_FUNCTION("_ZNK7WebCore11MediaPlayer17droppedFrameCountEv")
        "cbz x0, 1f\n"
        "ldr x0, [x0, #0x50]\n"
        "cbz x0, 1f\n"
        "ldr x16, [x0, #0]\n"
        "ldr x16, [x16, #0x2b0]\n"
        "br x16\n"
        "1:\n"
        "adr x0, 2f\n"
        "b " APS5_ASM_SYMBOL("NKWebKitNullDelegate_nid_no_patch") "\n"
        "2:\n"
        ".asciz \"_ZNK7WebCore11MediaPlayer17droppedFrameCountEv\"\n"
        APS5_ASM_FUNCTION_END("_ZNK7WebCore11MediaPlayer17droppedFrameCountEv"));
#else
__asm__(".text\n" APS5_ASM_FUNCTION("_ZNK7WebCore11MediaPlayer17droppedFrameCountEv")
        "test %rdi, %rdi\n"
        "jz 1f\n"
        "mov 0x50(%rdi), %rdi\n"
        "test %rdi, %rdi\n"
        "jz 1f\n"
        "mov (%rdi), %rax\n"
        "jmp *0x2b0(%rax)\n"
        "1:\n"
        "lea 2f(%rip), %rdi\n"
        "jmp " APS5_ASM_SYMBOL("NKWebKitNullDelegate_nid_no_patch") "\n"
        "2:\n"
        ".asciz \"_ZNK7WebCore11MediaPlayer17droppedFrameCountEv\"\n"
        APS5_ASM_FUNCTION_END("_ZNK7WebCore11MediaPlayer17droppedFrameCountEv"));
#endif

#if defined(__aarch64__)
__asm__(".text\n.p2align 2\n" APS5_ASM_FUNCTION("_ZNK7WebCore11MediaPlayer17hasClosedCaptionsEv")
        "cbz x0, 1f\n"
        "ldr x0, [x0, #0x50]\n"
        "cbz x0, 1f\n"
        "ldr x16, [x0, #0]\n"
        "ldr x16, [x16, #0x188]\n"
        "br x16\n"
        "1:\n"
        "adr x0, 2f\n"
        "b " APS5_ASM_SYMBOL("NKWebKitNullDelegate_nid_no_patch") "\n"
        "2:\n"
        ".asciz \"_ZNK7WebCore11MediaPlayer17hasClosedCaptionsEv\"\n"
        APS5_ASM_FUNCTION_END("_ZNK7WebCore11MediaPlayer17hasClosedCaptionsEv"));
#else
__asm__(".text\n" APS5_ASM_FUNCTION("_ZNK7WebCore11MediaPlayer17hasClosedCaptionsEv")
        "test %rdi, %rdi\n"
        "jz 1f\n"
        "mov 0x50(%rdi), %rdi\n"
        "test %rdi, %rdi\n"
        "jz 1f\n"
        "mov (%rdi), %rax\n"
        "jmp *0x188(%rax)\n"
        "1:\n"
        "lea 2f(%rip), %rdi\n"
        "jmp " APS5_ASM_SYMBOL("NKWebKitNullDelegate_nid_no_patch") "\n"
        "2:\n"
        ".asciz \"_ZNK7WebCore11MediaPlayer17hasClosedCaptionsEv\"\n"
        APS5_ASM_FUNCTION_END("_ZNK7WebCore11MediaPlayer17hasClosedCaptionsEv"));
#endif

#if defined(__aarch64__)
__asm__(".text\n.p2align 2\n" APS5_ASM_FUNCTION("_ZNK7WebCore11MediaPlayer18maxFastForwardRateEv")
        "cbz x0, 1f\n"
        "ldr x0, [x0, #0x50]\n"
        "cbz x0, 1f\n"
        "ldr x16, [x0, #0]\n"
        "ldr x16, [x16, #0x198]\n"
        "br x16\n"
        "1:\n"
        "adr x0, 2f\n"
        "b " APS5_ASM_SYMBOL("NKWebKitNullDelegate_nid_no_patch") "\n"
        "2:\n"
        ".asciz \"_ZNK7WebCore11MediaPlayer18maxFastForwardRateEv\"\n"
        APS5_ASM_FUNCTION_END("_ZNK7WebCore11MediaPlayer18maxFastForwardRateEv"));
#else
__asm__(".text\n" APS5_ASM_FUNCTION("_ZNK7WebCore11MediaPlayer18maxFastForwardRateEv")
        "test %rdi, %rdi\n"
        "jz 1f\n"
        "mov 0x50(%rdi), %rdi\n"
        "test %rdi, %rdi\n"
        "jz 1f\n"
        "mov (%rdi), %rax\n"
        "jmp *0x198(%rax)\n"
        "1:\n"
        "lea 2f(%rip), %rdi\n"
        "jmp " APS5_ASM_SYMBOL("NKWebKitNullDelegate_nid_no_patch") "\n"
        "2:\n"
        ".asciz \"_ZNK7WebCore11MediaPlayer18maxFastForwardRateEv\"\n"
        APS5_ASM_FUNCTION_END("_ZNK7WebCore11MediaPlayer18maxFastForwardRateEv"));
#endif

#if defined(__aarch64__)
__asm__(".text\n.p2align 2\n" APS5_ASM_FUNCTION("_ZNK7WebCore11MediaPlayer18minFastReverseRateEv")
        "cbz x0, 1f\n"
        "ldr x0, [x0, #0x50]\n"
        "cbz x0, 1f\n"
        "ldr x16, [x0, #0]\n"
        "ldr x16, [x16, #0x1a0]\n"
        "br x16\n"
        "1:\n"
        "adr x0, 2f\n"
        "b " APS5_ASM_SYMBOL("NKWebKitNullDelegate_nid_no_patch") "\n"
        "2:\n"
        ".asciz \"_ZNK7WebCore11MediaPlayer18minFastReverseRateEv\"\n"
        APS5_ASM_FUNCTION_END("_ZNK7WebCore11MediaPlayer18minFastReverseRateEv"));
#else
__asm__(".text\n" APS5_ASM_FUNCTION("_ZNK7WebCore11MediaPlayer18minFastReverseRateEv")
        "test %rdi, %rdi\n"
        "jz 1f\n"
        "mov 0x50(%rdi), %rdi\n"
        "test %rdi, %rdi\n"
        "jz 1f\n"
        "mov (%rdi), %rax\n"
        "jmp *0x1a0(%rax)\n"
        "1:\n"
        "lea 2f(%rip), %rdi\n"
        "jmp " APS5_ASM_SYMBOL("NKWebKitNullDelegate_nid_no_patch") "\n"
        "2:\n"
        ".asciz \"_ZNK7WebCore11MediaPlayer18minFastReverseRateEv\"\n"
        APS5_ASM_FUNCTION_END("_ZNK7WebCore11MediaPlayer18minFastReverseRateEv"));
#endif

#if defined(__aarch64__)
__asm__(".text\n.p2align 2\n" APS5_ASM_FUNCTION("_ZNK7WebCore11MediaPlayer18shouldDisableSleepEv")
        "cbz x0, 1f\n"
        "ldr x0, [x0, #0x18]\n"
        "cbz x0, 1f\n"
        "ldr x16, [x0, #0]\n"
        "ldr x16, [x16, #0x1a0]\n"
        "br x16\n"
        "1:\n"
        "adr x0, 2f\n"
        "b " APS5_ASM_SYMBOL("NKWebKitNullDelegate_nid_no_patch") "\n"
        "2:\n"
        ".asciz \"_ZNK7WebCore11MediaPlayer18shouldDisableSleepEv\"\n"
        APS5_ASM_FUNCTION_END("_ZNK7WebCore11MediaPlayer18shouldDisableSleepEv"));
#else
__asm__(".text\n" APS5_ASM_FUNCTION("_ZNK7WebCore11MediaPlayer18shouldDisableSleepEv")
        "test %rdi, %rdi\n"
        "jz 1f\n"
        "mov 0x18(%rdi), %rdi\n"
        "test %rdi, %rdi\n"
        "jz 1f\n"
        "mov (%rdi), %rax\n"
        "jmp *0x1a0(%rax)\n"
        "1:\n"
        "lea 2f(%rip), %rdi\n"
        "jmp " APS5_ASM_SYMBOL("NKWebKitNullDelegate_nid_no_patch") "\n"
        "2:\n"
        ".asciz \"_ZNK7WebCore11MediaPlayer18shouldDisableSleepEv\"\n"
        APS5_ASM_FUNCTION_END("_ZNK7WebCore11MediaPlayer18shouldDisableSleepEv"));
#endif

#if defined(__aarch64__)
__asm__(".text\n.p2align 2\n" APS5_ASM_FUNCTION("_ZNK7WebCore11MediaPlayer18supportsFullscreenEv")
        "cbz x0, 1f\n"
        "ldr x0, [x0, #0x50]\n"
        "cbz x0, 1f\n"
        "ldr x16, [x0, #0]\n"
        "ldr x16, [x16, #0x68]\n"
        "br x16\n"
        "1:\n"
        "adr x0, 2f\n"
        "b " APS5_ASM_SYMBOL("NKWebKitNullDelegate_nid_no_patch") "\n"
        "2:\n"
        ".asciz \"_ZNK7WebCore11MediaPlayer18supportsFullscreenEv\"\n"
        APS5_ASM_FUNCTION_END("_ZNK7WebCore11MediaPlayer18supportsFullscreenEv"));
#else
__asm__(".text\n" APS5_ASM_FUNCTION("_ZNK7WebCore11MediaPlayer18supportsFullscreenEv")
        "test %rdi, %rdi\n"
        "jz 1f\n"
        "mov 0x50(%rdi), %rdi\n"
        "test %rdi, %rdi\n"
        "jz 1f\n"
        "mov (%rdi), %rax\n"
        "jmp *0x68(%rax)\n"
        "1:\n"
        "lea 2f(%rip), %rdi\n"
        "jmp " APS5_ASM_SYMBOL("NKWebKitNullDelegate_nid_no_patch") "\n"
        "2:\n"
        ".asciz \"_ZNK7WebCore11MediaPlayer18supportsFullscreenEv\"\n"
        APS5_ASM_FUNCTION_END("_ZNK7WebCore11MediaPlayer18supportsFullscreenEv"));
#endif

#if defined(__aarch64__)
__asm__(".text\n.p2align 2\n" APS5_ASM_FUNCTION("_ZNK7WebCore11MediaPlayer19mediaCacheDirectoryEv")
        "cbz x0, 1f\n"
        "ldr x0, [x0, #0x18]\n"
        "cbz x0, 1f\n"
        "ldr x16, [x0, #0]\n"
        "ldr x16, [x16, #0x118]\n"
        "br x16\n"
        "1:\n"
        "adr x0, 2f\n"
        "b " APS5_ASM_SYMBOL("NKWebKitNullDelegate_nid_no_patch") "\n"
        "2:\n"
        ".asciz \"_ZNK7WebCore11MediaPlayer19mediaCacheDirectoryEv\"\n"
        APS5_ASM_FUNCTION_END("_ZNK7WebCore11MediaPlayer19mediaCacheDirectoryEv"));
#else
__asm__(".text\n" APS5_ASM_FUNCTION("_ZNK7WebCore11MediaPlayer19mediaCacheDirectoryEv")
        "test %rdi, %rdi\n"
        "jz 1f\n"
        "mov 0x18(%rdi), %rdi\n"
        "test %rdi, %rdi\n"
        "jz 1f\n"
        "mov (%rdi), %rax\n"
        "jmp *0x118(%rax)\n"
        "1:\n"
        "lea 2f(%rip), %rdi\n"
        "jmp " APS5_ASM_SYMBOL("NKWebKitNullDelegate_nid_no_patch") "\n"
        "2:\n"
        ".asciz \"_ZNK7WebCore11MediaPlayer19mediaCacheDirectoryEv\"\n"
        APS5_ASM_FUNCTION_END("_ZNK7WebCore11MediaPlayer19mediaCacheDirectoryEv"));
#endif

#if defined(__aarch64__)
__asm__(".text\n.p2align 2\n" APS5_ASM_FUNCTION("_ZNK7WebCore11MediaPlayer19playerContentsScaleEv")
        "cbz x0, 1f\n"
        "ldr x0, [x0, #0x18]\n"
        "cbz x0, 1f\n"
        "ldr x16, [x0, #0]\n"
        "ldr x16, [x16, #0xe0]\n"
        "br x16\n"
        "1:\n"
        "adr x0, 2f\n"
        "b " APS5_ASM_SYMBOL("NKWebKitNullDelegate_nid_no_patch") "\n"
        "2:\n"
        ".asciz \"_ZNK7WebCore11MediaPlayer19playerContentsScaleEv\"\n"
        APS5_ASM_FUNCTION_END("_ZNK7WebCore11MediaPlayer19playerContentsScaleEv"));
#else
__asm__(".text\n" APS5_ASM_FUNCTION("_ZNK7WebCore11MediaPlayer19playerContentsScaleEv")
        "test %rdi, %rdi\n"
        "jz 1f\n"
        "mov 0x18(%rdi), %rdi\n"
        "test %rdi, %rdi\n"
        "jz 1f\n"
        "mov (%rdi), %rax\n"
        "jmp *0xe0(%rax)\n"
        "1:\n"
        "lea 2f(%rip), %rdi\n"
        "jmp " APS5_ASM_SYMBOL("NKWebKitNullDelegate_nid_no_patch") "\n"
        "2:\n"
        ".asciz \"_ZNK7WebCore11MediaPlayer19playerContentsScaleEv\"\n"
        APS5_ASM_FUNCTION_END("_ZNK7WebCore11MediaPlayer19playerContentsScaleEv"));
#endif

#if defined(__aarch64__)
__asm__(".text\n.p2align 2\n" APS5_ASM_FUNCTION("_ZNK7WebCore11MediaPlayer20playerContentBoxRectEv")
        "cbz x0, 1f\n"
        "ldr x0, [x0, #0x18]\n"
        "cbz x0, 1f\n"
        "ldr x16, [x0, #0]\n"
        "ldr x16, [x16, #0xd8]\n"
        "br x16\n"
        "1:\n"
        "adr x0, 2f\n"
        "b " APS5_ASM_SYMBOL("NKWebKitNullDelegate_nid_no_patch") "\n"
        "2:\n"
        ".asciz \"_ZNK7WebCore11MediaPlayer20playerContentBoxRectEv\"\n"
        APS5_ASM_FUNCTION_END("_ZNK7WebCore11MediaPlayer20playerContentBoxRectEv"));
#else
__asm__(".text\n" APS5_ASM_FUNCTION("_ZNK7WebCore11MediaPlayer20playerContentBoxRectEv")
        "test %rdi, %rdi\n"
        "jz 1f\n"
        "mov 0x18(%rdi), %rdi\n"
        "test %rdi, %rdi\n"
        "jz 1f\n"
        "mov (%rdi), %rax\n"
        "jmp *0xd8(%rax)\n"
        "1:\n"
        "lea 2f(%rip), %rdi\n"
        "jmp " APS5_ASM_SYMBOL("NKWebKitNullDelegate_nid_no_patch") "\n"
        "2:\n"
        ".asciz \"_ZNK7WebCore11MediaPlayer20playerContentBoxRectEv\"\n"
        APS5_ASM_FUNCTION_END("_ZNK7WebCore11MediaPlayer20playerContentBoxRectEv"));
#endif

#if defined(__aarch64__)
__asm__(".text\n.p2align 2\n" APS5_ASM_FUNCTION("_ZNK7WebCore11MediaPlayer20renderingModeChangedEv")
        "cbz x0, 1f\n"
        "ldr x0, [x0, #0x18]\n"
        "cbz x0, 1f\n"
        "ldr x16, [x0, #0]\n"
        "ldr x16, [x16, #0x88]\n"
        "br x16\n"
        "1:\n"
        "adr x0, 2f\n"
        "b " APS5_ASM_SYMBOL("NKWebKitNullDelegate_nid_no_patch") "\n"
        "2:\n"
        ".asciz \"_ZNK7WebCore11MediaPlayer20renderingModeChangedEv\"\n"
        APS5_ASM_FUNCTION_END("_ZNK7WebCore11MediaPlayer20renderingModeChangedEv"));
#else
__asm__(".text\n" APS5_ASM_FUNCTION("_ZNK7WebCore11MediaPlayer20renderingModeChangedEv")
        "test %rdi, %rdi\n"
        "jz 1f\n"
        "mov 0x18(%rdi), %rdi\n"
        "test %rdi, %rdi\n"
        "jz 1f\n"
        "mov (%rdi), %rax\n"
        "jmp *0x88(%rax)\n"
        "1:\n"
        "lea 2f(%rip), %rdi\n"
        "jmp " APS5_ASM_SYMBOL("NKWebKitNullDelegate_nid_no_patch") "\n"
        "2:\n"
        ".asciz \"_ZNK7WebCore11MediaPlayer20renderingModeChangedEv\"\n"
        APS5_ASM_FUNCTION_END("_ZNK7WebCore11MediaPlayer20renderingModeChangedEv"));
#endif

#if defined(__aarch64__)
__asm__(".text\n.p2align 2\n" APS5_ASM_FUNCTION("_ZNK7WebCore11MediaPlayer21audioDecodedByteCountEv")
        "cbz x0, 1f\n"
        "ldr x0, [x0, #0x50]\n"
        "cbz x0, 1f\n"
        "ldr x16, [x0, #0]\n"
        "ldr x16, [x16, #0x2b8]\n"
        "br x16\n"
        "1:\n"
        "adr x0, 2f\n"
        "b " APS5_ASM_SYMBOL("NKWebKitNullDelegate_nid_no_patch") "\n"
        "2:\n"
        ".asciz \"_ZNK7WebCore11MediaPlayer21audioDecodedByteCountEv\"\n"
        APS5_ASM_FUNCTION_END("_ZNK7WebCore11MediaPlayer21audioDecodedByteCountEv"));
#else
__asm__(".text\n" APS5_ASM_FUNCTION("_ZNK7WebCore11MediaPlayer21audioDecodedByteCountEv")
        "test %rdi, %rdi\n"
        "jz 1f\n"
        "mov 0x50(%rdi), %rdi\n"
        "test %rdi, %rdi\n"
        "jz 1f\n"
        "mov (%rdi), %rax\n"
        "jmp *0x2b8(%rax)\n"
        "1:\n"
        "lea 2f(%rip), %rdi\n"
        "jmp " APS5_ASM_SYMBOL("NKWebKitNullDelegate_nid_no_patch") "\n"
        "2:\n"
        ".asciz \"_ZNK7WebCore11MediaPlayer21audioDecodedByteCountEv\"\n"
        APS5_ASM_FUNCTION_END("_ZNK7WebCore11MediaPlayer21audioDecodedByteCountEv"));
#endif

#if defined(__aarch64__)
__asm__(".text\n.p2align 2\n" APS5_ASM_FUNCTION("_ZNK7WebCore11MediaPlayer21videoDecodedByteCountEv")
        "cbz x0, 1f\n"
        "ldr x0, [x0, #0x50]\n"
        "cbz x0, 1f\n"
        "ldr x16, [x0, #0]\n"
        "ldr x16, [x16, #0x2c0]\n"
        "br x16\n"
        "1:\n"
        "adr x0, 2f\n"
        "b " APS5_ASM_SYMBOL("NKWebKitNullDelegate_nid_no_patch") "\n"
        "2:\n"
        ".asciz \"_ZNK7WebCore11MediaPlayer21videoDecodedByteCountEv\"\n"
        APS5_ASM_FUNCTION_END("_ZNK7WebCore11MediaPlayer21videoDecodedByteCountEv"));
#else
__asm__(".text\n" APS5_ASM_FUNCTION("_ZNK7WebCore11MediaPlayer21videoDecodedByteCountEv")
        "test %rdi, %rdi\n"
        "jz 1f\n"
        "mov 0x50(%rdi), %rdi\n"
        "test %rdi, %rdi\n"
        "jz 1f\n"
        "mov (%rdi), %rax\n"
        "jmp *0x2c0(%rax)\n"
        "1:\n"
        "lea 2f(%rip), %rdi\n"
        "jmp " APS5_ASM_SYMBOL("NKWebKitNullDelegate_nid_no_patch") "\n"
        "2:\n"
        ".asciz \"_ZNK7WebCore11MediaPlayer21videoDecodedByteCountEv\"\n"
        APS5_ASM_FUNCTION_END("_ZNK7WebCore11MediaPlayer21videoDecodedByteCountEv"));
#endif

#if defined(__aarch64__)
__asm__(".text\n.p2align 2\n" APS5_ASM_FUNCTION("_ZNK7WebCore11MediaPlayer22didPassCORSAccessCheckEv")
        "cbz x0, 1f\n"
        "ldr x0, [x0, #0x50]\n"
        "cbz x0, 1f\n"
        "ldr x16, [x0, #0]\n"
        "ldr x16, [x16, #0x278]\n"
        "br x16\n"
        "1:\n"
        "adr x0, 2f\n"
        "b " APS5_ASM_SYMBOL("NKWebKitNullDelegate_nid_no_patch") "\n"
        "2:\n"
        ".asciz \"_ZNK7WebCore11MediaPlayer22didPassCORSAccessCheckEv\"\n"
        APS5_ASM_FUNCTION_END("_ZNK7WebCore11MediaPlayer22didPassCORSAccessCheckEv"));
#else
__asm__(".text\n" APS5_ASM_FUNCTION("_ZNK7WebCore11MediaPlayer22didPassCORSAccessCheckEv")
        "test %rdi, %rdi\n"
        "jz 1f\n"
        "mov 0x50(%rdi), %rdi\n"
        "test %rdi, %rdi\n"
        "jz 1f\n"
        "mov (%rdi), %rax\n"
        "jmp *0x278(%rax)\n"
        "1:\n"
        "lea 2f(%rip), %rdi\n"
        "jmp " APS5_ASM_SYMBOL("NKWebKitNullDelegate_nid_no_patch") "\n"
        "2:\n"
        ".asciz \"_ZNK7WebCore11MediaPlayer22didPassCORSAccessCheckEv\"\n"
        APS5_ASM_FUNCTION_END("_ZNK7WebCore11MediaPlayer22didPassCORSAccessCheckEv"));
#endif

#if defined(__aarch64__)
__asm__(".text\n.p2align 2\n" APS5_ASM_FUNCTION("_ZNK7WebCore11MediaPlayer22hasAvailableVideoFrameEv")
        "cbz x0, 1f\n"
        "ldr x0, [x0, #0x50]\n"
        "cbz x0, 1f\n"
        "ldr x16, [x0, #0]\n"
        "ldr x16, [x16, #0x250]\n"
        "br x16\n"
        "1:\n"
        "adr x0, 2f\n"
        "b " APS5_ASM_SYMBOL("NKWebKitNullDelegate_nid_no_patch") "\n"
        "2:\n"
        ".asciz \"_ZNK7WebCore11MediaPlayer22hasAvailableVideoFrameEv\"\n"
        APS5_ASM_FUNCTION_END("_ZNK7WebCore11MediaPlayer22hasAvailableVideoFrameEv"));
#else
__asm__(".text\n" APS5_ASM_FUNCTION("_ZNK7WebCore11MediaPlayer22hasAvailableVideoFrameEv")
        "test %rdi, %rdi\n"
        "jz 1f\n"
        "mov 0x50(%rdi), %rdi\n"
        "test %rdi, %rdi\n"
        "jz 1f\n"
        "mov (%rdi), %rax\n"
        "jmp *0x250(%rax)\n"
        "1:\n"
        "lea 2f(%rip), %rdi\n"
        "jmp " APS5_ASM_SYMBOL("NKWebKitNullDelegate_nid_no_patch") "\n"
        "2:\n"
        ".asciz \"_ZNK7WebCore11MediaPlayer22hasAvailableVideoFrameEv\"\n"
        APS5_ASM_FUNCTION_END("_ZNK7WebCore11MediaPlayer22hasAvailableVideoFrameEv"));
#endif

#if defined(__aarch64__)
__asm__(".text\n.p2align 2\n" APS5_ASM_FUNCTION("_ZNK7WebCore11MediaPlayer23hasSingleSecurityOriginEv")
        "cbz x0, 1f\n"
        "ldr x0, [x0, #0x50]\n"
        "cbz x0, 1f\n"
        "ldr x16, [x0, #0]\n"
        "ldr x16, [x16, #0x270]\n"
        "br x16\n"
        "1:\n"
        "adr x0, 2f\n"
        "b " APS5_ASM_SYMBOL("NKWebKitNullDelegate_nid_no_patch") "\n"
        "2:\n"
        ".asciz \"_ZNK7WebCore11MediaPlayer23hasSingleSecurityOriginEv\"\n"
        APS5_ASM_FUNCTION_END("_ZNK7WebCore11MediaPlayer23hasSingleSecurityOriginEv"));
#else
__asm__(".text\n" APS5_ASM_FUNCTION("_ZNK7WebCore11MediaPlayer23hasSingleSecurityOriginEv")
        "test %rdi, %rdi\n"
        "jz 1f\n"
        "mov 0x50(%rdi), %rdi\n"
        "test %rdi, %rdi\n"
        "jz 1f\n"
        "mov (%rdi), %rax\n"
        "jmp *0x270(%rax)\n"
        "1:\n"
        "lea 2f(%rip), %rdi\n"
        "jmp " APS5_ASM_SYMBOL("NKWebKitNullDelegate_nid_no_patch") "\n"
        "2:\n"
        ".asciz \"_ZNK7WebCore11MediaPlayer23hasSingleSecurityOriginEv\"\n"
        APS5_ASM_FUNCTION_END("_ZNK7WebCore11MediaPlayer23hasSingleSecurityOriginEv"));
#endif

#if defined(__aarch64__)
__asm__(".text\n.p2align 2\n" APS5_ASM_FUNCTION("_ZNK7WebCore11MediaPlayer24shouldUsePersistentCacheEv")
        "cbz x0, 1f\n"
        "ldr x0, [x0, #0x18]\n"
        "cbz x0, 1f\n"
        "ldr x16, [x0, #0]\n"
        "ldr x16, [x16, #0x110]\n"
        "br x16\n"
        "1:\n"
        "adr x0, 2f\n"
        "b " APS5_ASM_SYMBOL("NKWebKitNullDelegate_nid_no_patch") "\n"
        "2:\n"
        ".asciz \"_ZNK7WebCore11MediaPlayer24shouldUsePersistentCacheEv\"\n"
        APS5_ASM_FUNCTION_END("_ZNK7WebCore11MediaPlayer24shouldUsePersistentCacheEv"));
#else
__asm__(".text\n" APS5_ASM_FUNCTION("_ZNK7WebCore11MediaPlayer24shouldUsePersistentCacheEv")
        "test %rdi, %rdi\n"
        "jz 1f\n"
        "mov 0x18(%rdi), %rdi\n"
        "test %rdi, %rdi\n"
        "jz 1f\n"
        "mov (%rdi), %rax\n"
        "jmp *0x110(%rax)\n"
        "1:\n"
        "lea 2f(%rip), %rdi\n"
        "jmp " APS5_ASM_SYMBOL("NKWebKitNullDelegate_nid_no_patch") "\n"
        "2:\n"
        ".asciz \"_ZNK7WebCore11MediaPlayer24shouldUsePersistentCacheEv\"\n"
        APS5_ASM_FUNCTION_END("_ZNK7WebCore11MediaPlayer24shouldUsePersistentCacheEv"));
#endif

#if defined(__aarch64__)
__asm__(".text\n.p2align 2\n" APS5_ASM_FUNCTION("_ZNK7WebCore11MediaPlayer24supportsPictureInPictureEv")
        "cbz x0, 1f\n"
        "ldr x0, [x0, #0x50]\n"
        "cbz x0, 1f\n"
        "ldr x16, [x0, #0]\n"
        "ldr x16, [x16, #0x60]\n"
        "br x16\n"
        "1:\n"
        "adr x0, 2f\n"
        "b " APS5_ASM_SYMBOL("NKWebKitNullDelegate_nid_no_patch") "\n"
        "2:\n"
        ".asciz \"_ZNK7WebCore11MediaPlayer24supportsPictureInPictureEv\"\n"
        APS5_ASM_FUNCTION_END("_ZNK7WebCore11MediaPlayer24supportsPictureInPictureEv"));
#else
__asm__(".text\n" APS5_ASM_FUNCTION("_ZNK7WebCore11MediaPlayer24supportsPictureInPictureEv")
        "test %rdi, %rdi\n"
        "jz 1f\n"
        "mov 0x50(%rdi), %rdi\n"
        "test %rdi, %rdi\n"
        "jz 1f\n"
        "mov (%rdi), %rax\n"
        "jmp *0x60(%rax)\n"
        "1:\n"
        "lea 2f(%rip), %rdi\n"
        "jmp " APS5_ASM_SYMBOL("NKWebKitNullDelegate_nid_no_patch") "\n"
        "2:\n"
        ".asciz \"_ZNK7WebCore11MediaPlayer24supportsPictureInPictureEv\"\n"
        APS5_ASM_FUNCTION_END("_ZNK7WebCore11MediaPlayer24supportsPictureInPictureEv"));
#endif

#if defined(__aarch64__)
__asm__(".text\n.p2align 2\n" APS5_ASM_FUNCTION("_ZNK7WebCore11MediaPlayer25renderingCanBeAcceleratedEv")
        "cbz x0, 1f\n"
        "ldr x0, [x0, #0x18]\n"
        "cbz x0, 1f\n"
        "ldr x16, [x0, #0]\n"
        "ldr x16, [x16, #0x80]\n"
        "br x16\n"
        "1:\n"
        "adr x0, 2f\n"
        "b " APS5_ASM_SYMBOL("NKWebKitNullDelegate_nid_no_patch") "\n"
        "2:\n"
        ".asciz \"_ZNK7WebCore11MediaPlayer25renderingCanBeAcceleratedEv\"\n"
        APS5_ASM_FUNCTION_END("_ZNK7WebCore11MediaPlayer25renderingCanBeAcceleratedEv"));
#else
__asm__(".text\n" APS5_ASM_FUNCTION("_ZNK7WebCore11MediaPlayer25renderingCanBeAcceleratedEv")
        "test %rdi, %rdi\n"
        "jz 1f\n"
        "mov 0x18(%rdi), %rdi\n"
        "test %rdi, %rdi\n"
        "jz 1f\n"
        "mov (%rdi), %rax\n"
        "jmp *0x80(%rax)\n"
        "1:\n"
        "lea 2f(%rip), %rdi\n"
        "jmp " APS5_ASM_SYMBOL("NKWebKitNullDelegate_nid_no_patch") "\n"
        "2:\n"
        ".asciz \"_ZNK7WebCore11MediaPlayer25renderingCanBeAcceleratedEv\"\n"
        APS5_ASM_FUNCTION_END("_ZNK7WebCore11MediaPlayer25renderingCanBeAcceleratedEv"));
#endif

#if defined(__aarch64__)
__asm__(".text\n.p2align 2\n" APS5_ASM_FUNCTION("_ZNK7WebCore11MediaPlayer26shouldCheckHardwareSupportEv")
        "cbz x0, 1f\n"
        "ldr x0, [x0, #0x18]\n"
        "cbz x0, 1f\n"
        "ldr x16, [x0, #0]\n"
        "ldr x16, [x16, #0x1b0]\n"
        "br x16\n"
        "1:\n"
        "adr x0, 2f\n"
        "b " APS5_ASM_SYMBOL("NKWebKitNullDelegate_nid_no_patch") "\n"
        "2:\n"
        ".asciz \"_ZNK7WebCore11MediaPlayer26shouldCheckHardwareSupportEv\"\n"
        APS5_ASM_FUNCTION_END("_ZNK7WebCore11MediaPlayer26shouldCheckHardwareSupportEv"));
#else
__asm__(".text\n" APS5_ASM_FUNCTION("_ZNK7WebCore11MediaPlayer26shouldCheckHardwareSupportEv")
        "test %rdi, %rdi\n"
        "jz 1f\n"
        "mov 0x18(%rdi), %rdi\n"
        "test %rdi, %rdi\n"
        "jz 1f\n"
        "mov (%rdi), %rax\n"
        "jmp *0x1b0(%rax)\n"
        "1:\n"
        "lea 2f(%rip), %rdi\n"
        "jmp " APS5_ASM_SYMBOL("NKWebKitNullDelegate_nid_no_patch") "\n"
        "2:\n"
        ".asciz \"_ZNK7WebCore11MediaPlayer26shouldCheckHardwareSupportEv\"\n"
        APS5_ASM_FUNCTION_END("_ZNK7WebCore11MediaPlayer26shouldCheckHardwareSupportEv"));
#endif

#if defined(__aarch64__)
__asm__(".text\n.p2align 2\n" APS5_ASM_FUNCTION("_ZNK7WebCore11MediaPlayer28requiresImmediateCompositingEv")
        "cbz x0, 1f\n"
        "ldr x0, [x0, #0x50]\n"
        "cbz x0, 1f\n"
        "ldr x16, [x0, #0]\n"
        "ldr x16, [x16, #0x80]\n"
        "br x16\n"
        "1:\n"
        "adr x0, 2f\n"
        "b " APS5_ASM_SYMBOL("NKWebKitNullDelegate_nid_no_patch") "\n"
        "2:\n"
        ".asciz \"_ZNK7WebCore11MediaPlayer28requiresImmediateCompositingEv\"\n"
        APS5_ASM_FUNCTION_END("_ZNK7WebCore11MediaPlayer28requiresImmediateCompositingEv"));
#else
__asm__(".text\n" APS5_ASM_FUNCTION("_ZNK7WebCore11MediaPlayer28requiresImmediateCompositingEv")
        "test %rdi, %rdi\n"
        "jz 1f\n"
        "mov 0x50(%rdi), %rdi\n"
        "test %rdi, %rdi\n"
        "jz 1f\n"
        "mov (%rdi), %rax\n"
        "jmp *0x80(%rax)\n"
        "1:\n"
        "lea 2f(%rip), %rdi\n"
        "jmp " APS5_ASM_SYMBOL("NKWebKitNullDelegate_nid_no_patch") "\n"
        "2:\n"
        ".asciz \"_ZNK7WebCore11MediaPlayer28requiresImmediateCompositingEv\"\n"
        APS5_ASM_FUNCTION_END("_ZNK7WebCore11MediaPlayer28requiresImmediateCompositingEv"));
#endif

#if defined(__aarch64__)
__asm__(".text\n.p2align 2\n" APS5_ASM_FUNCTION("_ZNK7WebCore11MediaPlayer28supportsAcceleratedRenderingEv")
        "cbz x0, 1f\n"
        "ldr x0, [x0, #0x50]\n"
        "cbz x0, 1f\n"
        "ldr x16, [x0, #0]\n"
        "ldr x16, [x16, #0x258]\n"
        "br x16\n"
        "1:\n"
        "adr x0, 2f\n"
        "b " APS5_ASM_SYMBOL("NKWebKitNullDelegate_nid_no_patch") "\n"
        "2:\n"
        ".asciz \"_ZNK7WebCore11MediaPlayer28supportsAcceleratedRenderingEv\"\n"
        APS5_ASM_FUNCTION_END("_ZNK7WebCore11MediaPlayer28supportsAcceleratedRenderingEv"));
#else
__asm__(".text\n" APS5_ASM_FUNCTION("_ZNK7WebCore11MediaPlayer28supportsAcceleratedRenderingEv")
        "test %rdi, %rdi\n"
        "jz 1f\n"
        "mov 0x50(%rdi), %rdi\n"
        "test %rdi, %rdi\n"
        "jz 1f\n"
        "mov (%rdi), %rax\n"
        "jmp *0x258(%rax)\n"
        "1:\n"
        "lea 2f(%rip), %rdi\n"
        "jmp " APS5_ASM_SYMBOL("NKWebKitNullDelegate_nid_no_patch") "\n"
        "2:\n"
        ".asciz \"_ZNK7WebCore11MediaPlayer28supportsAcceleratedRenderingEv\"\n"
        APS5_ASM_FUNCTION_END("_ZNK7WebCore11MediaPlayer28supportsAcceleratedRenderingEv"));
#endif

#if defined(__aarch64__)
__asm__(".text\n.p2align 2\n" APS5_ASM_FUNCTION("_ZNK7WebCore11MediaPlayer31maximumDurationToCacheMediaTimeEv")
        "cbz x0, 1f\n"
        "ldr x0, [x0, #0x50]\n"
        "cbz x0, 1f\n"
        "ldr x16, [x0, #0]\n"
        "ldr x16, [x16, #0x2a0]\n"
        "br x16\n"
        "1:\n"
        "adr x0, 2f\n"
        "b " APS5_ASM_SYMBOL("NKWebKitNullDelegate_nid_no_patch") "\n"
        "2:\n"
        ".asciz \"_ZNK7WebCore11MediaPlayer31maximumDurationToCacheMediaTimeEv\"\n"
        APS5_ASM_FUNCTION_END("_ZNK7WebCore11MediaPlayer31maximumDurationToCacheMediaTimeEv"));
#else
__asm__(".text\n" APS5_ASM_FUNCTION("_ZNK7WebCore11MediaPlayer31maximumDurationToCacheMediaTimeEv")
        "test %rdi, %rdi\n"
        "jz 1f\n"
        "mov 0x50(%rdi), %rdi\n"
        "test %rdi, %rdi\n"
        "jz 1f\n"
        "mov (%rdi), %rax\n"
        "jmp *0x2a0(%rax)\n"
        "1:\n"
        "lea 2f(%rip), %rdi\n"
        "jmp " APS5_ASM_SYMBOL("NKWebKitNullDelegate_nid_no_patch") "\n"
        "2:\n"
        ".asciz \"_ZNK7WebCore11MediaPlayer31maximumDurationToCacheMediaTimeEv\"\n"
        APS5_ASM_FUNCTION_END("_ZNK7WebCore11MediaPlayer31maximumDurationToCacheMediaTimeEv"));
#endif

#if defined(__aarch64__)
__asm__(".text\n.p2align 2\n" APS5_ASM_FUNCTION("_ZNK7WebCore11MediaPlayer31requiresTextTrackRepresentationEv")
        "cbz x0, 1f\n"
        "ldr x0, [x0, #0x50]\n"
        "cbz x0, 1f\n"
        "ldr x16, [x0, #0]\n"
        "ldr x16, [x16, #0x2d8]\n"
        "br x16\n"
        "1:\n"
        "adr x0, 2f\n"
        "b " APS5_ASM_SYMBOL("NKWebKitNullDelegate_nid_no_patch") "\n"
        "2:\n"
        ".asciz \"_ZNK7WebCore11MediaPlayer31requiresTextTrackRepresentationEv\"\n"
        APS5_ASM_FUNCTION_END("_ZNK7WebCore11MediaPlayer31requiresTextTrackRepresentationEv"));
#else
__asm__(".text\n" APS5_ASM_FUNCTION("_ZNK7WebCore11MediaPlayer31requiresTextTrackRepresentationEv")
        "test %rdi, %rdi\n"
        "jz 1f\n"
        "mov 0x50(%rdi), %rdi\n"
        "test %rdi, %rdi\n"
        "jz 1f\n"
        "mov (%rdi), %rax\n"
        "jmp *0x2d8(%rax)\n"
        "1:\n"
        "lea 2f(%rip), %rdi\n"
        "jmp " APS5_ASM_SYMBOL("NKWebKitNullDelegate_nid_no_patch") "\n"
        "2:\n"
        ".asciz \"_ZNK7WebCore11MediaPlayer31requiresTextTrackRepresentationEv\"\n"
        APS5_ASM_FUNCTION_END("_ZNK7WebCore11MediaPlayer31requiresTextTrackRepresentationEv"));
#endif

#if defined(__aarch64__)
__asm__(".text\n.p2align 2\n" APS5_ASM_FUNCTION("_ZNK7WebCore11MediaPlayer35platformVolumeConfigurationRequiredEv")
        "cbz x0, 1f\n"
        "ldr x0, [x0, #0x18]\n"
        "cbz x0, 1f\n"
        "ldr x16, [x0, #0]\n"
        "ldr x16, [x16, #0xe8]\n"
        "br x16\n"
        "1:\n"
        "adr x0, 2f\n"
        "b " APS5_ASM_SYMBOL("NKWebKitNullDelegate_nid_no_patch") "\n"
        "2:\n"
        ".asciz \"_ZNK7WebCore11MediaPlayer35platformVolumeConfigurationRequiredEv\"\n"
        APS5_ASM_FUNCTION_END("_ZNK7WebCore11MediaPlayer35platformVolumeConfigurationRequiredEv"));
#else
__asm__(".text\n" APS5_ASM_FUNCTION("_ZNK7WebCore11MediaPlayer35platformVolumeConfigurationRequiredEv")
        "test %rdi, %rdi\n"
        "jz 1f\n"
        "mov 0x18(%rdi), %rdi\n"
        "test %rdi, %rdi\n"
        "jz 1f\n"
        "mov (%rdi), %rax\n"
        "jmp *0xe8(%rax)\n"
        "1:\n"
        "lea 2f(%rip), %rdi\n"
        "jmp " APS5_ASM_SYMBOL("NKWebKitNullDelegate_nid_no_patch") "\n"
        "2:\n"
        ".asciz \"_ZNK7WebCore11MediaPlayer35platformVolumeConfigurationRequiredEv\"\n"
        APS5_ASM_FUNCTION_END("_ZNK7WebCore11MediaPlayer35platformVolumeConfigurationRequiredEv"));
#endif

#if defined(__aarch64__)
__asm__(".text\n.p2align 2\n" APS5_ASM_FUNCTION("_ZNK7WebCore11MediaPlayer41mediaContentTypesRequiringHardwareSupportEv")
        "cbz x0, 1f\n"
        "ldr x0, [x0, #0x18]\n"
        "cbz x0, 1f\n"
        "ldr x16, [x0, #0]\n"
        "ldr x16, [x16, #0x1a8]\n"
        "br x16\n"
        "1:\n"
        "adr x0, 2f\n"
        "b " APS5_ASM_SYMBOL("NKWebKitNullDelegate_nid_no_patch") "\n"
        "2:\n"
        ".asciz \"_ZNK7WebCore11MediaPlayer41mediaContentTypesRequiringHardwareSupportEv\"\n"
        APS5_ASM_FUNCTION_END("_ZNK7WebCore11MediaPlayer41mediaContentTypesRequiringHardwareSupportEv"));
#else
__asm__(".text\n" APS5_ASM_FUNCTION("_ZNK7WebCore11MediaPlayer41mediaContentTypesRequiringHardwareSupportEv")
        "test %rdi, %rdi\n"
        "jz 1f\n"
        "mov 0x18(%rdi), %rdi\n"
        "test %rdi, %rdi\n"
        "jz 1f\n"
        "mov (%rdi), %rax\n"
        "jmp *0x1a8(%rax)\n"
        "1:\n"
        "lea 2f(%rip), %rdi\n"
        "jmp " APS5_ASM_SYMBOL("NKWebKitNullDelegate_nid_no_patch") "\n"
        "2:\n"
        ".asciz \"_ZNK7WebCore11MediaPlayer41mediaContentTypesRequiringHardwareSupportEv\"\n"
        APS5_ASM_FUNCTION_END("_ZNK7WebCore11MediaPlayer41mediaContentTypesRequiringHardwareSupportEv"));
#endif

#if defined(__aarch64__)
__asm__(".text\n.p2align 2\n" APS5_ASM_FUNCTION("_ZNK7WebCore11MediaPlayer4rateEv")
        "cbz x0, 1f\n"
        "ldr x0, [x0, #0x50]\n"
        "cbz x0, 1f\n"
        "ldr x16, [x0, #0]\n"
        "ldr x16, [x16, #0x148]\n"
        "br x16\n"
        "1:\n"
        "adr x0, 2f\n"
        "b " APS5_ASM_SYMBOL("NKWebKitNullDelegate_nid_no_patch") "\n"
        "2:\n"
        ".asciz \"_ZNK7WebCore11MediaPlayer4rateEv\"\n"
        APS5_ASM_FUNCTION_END("_ZNK7WebCore11MediaPlayer4rateEv"));
#else
__asm__(".text\n" APS5_ASM_FUNCTION("_ZNK7WebCore11MediaPlayer4rateEv")
        "test %rdi, %rdi\n"
        "jz 1f\n"
        "mov 0x50(%rdi), %rdi\n"
        "test %rdi, %rdi\n"
        "jz 1f\n"
        "mov (%rdi), %rax\n"
        "jmp *0x148(%rax)\n"
        "1:\n"
        "lea 2f(%rip), %rdi\n"
        "jmp " APS5_ASM_SYMBOL("NKWebKitNullDelegate_nid_no_patch") "\n"
        "2:\n"
        ".asciz \"_ZNK7WebCore11MediaPlayer4rateEv\"\n"
        APS5_ASM_FUNCTION_END("_ZNK7WebCore11MediaPlayer4rateEv"));
#endif

#if defined(__aarch64__)
__asm__(".text\n.p2align 2\n" APS5_ASM_FUNCTION("_ZNK7WebCore11MediaPlayer5endedEv")
        "cbz x0, 1f\n"
        "ldr x0, [x0, #0x50]\n"
        "cbz x0, 1f\n"
        "ldr x16, [x0, #0]\n"
        "ldr x16, [x16, #0x320]\n"
        "br x16\n"
        "1:\n"
        "adr x0, 2f\n"
        "b " APS5_ASM_SYMBOL("NKWebKitNullDelegate_nid_no_patch") "\n"
        "2:\n"
        ".asciz \"_ZNK7WebCore11MediaPlayer5endedEv\"\n"
        APS5_ASM_FUNCTION_END("_ZNK7WebCore11MediaPlayer5endedEv"));
#else
__asm__(".text\n" APS5_ASM_FUNCTION("_ZNK7WebCore11MediaPlayer5endedEv")
        "test %rdi, %rdi\n"
        "jz 1f\n"
        "mov 0x50(%rdi), %rdi\n"
        "test %rdi, %rdi\n"
        "jz 1f\n"
        "mov (%rdi), %rax\n"
        "jmp *0x320(%rax)\n"
        "1:\n"
        "lea 2f(%rip), %rdi\n"
        "jmp " APS5_ASM_SYMBOL("NKWebKitNullDelegate_nid_no_patch") "\n"
        "2:\n"
        ".asciz \"_ZNK7WebCore11MediaPlayer5endedEv\"\n"
        APS5_ASM_FUNCTION_END("_ZNK7WebCore11MediaPlayer5endedEv"));
#endif

#if defined(__aarch64__)
__asm__(".text\n.p2align 2\n" APS5_ASM_FUNCTION("_ZNK7WebCore11MediaPlayer6pausedEv")
        "cbz x0, 1f\n"
        "ldr x0, [x0, #0x50]\n"
        "cbz x0, 1f\n"
        "ldr x16, [x0, #0]\n"
        "ldr x16, [x16, #0x168]\n"
        "br x16\n"
        "1:\n"
        "adr x0, 2f\n"
        "b " APS5_ASM_SYMBOL("NKWebKitNullDelegate_nid_no_patch") "\n"
        "2:\n"
        ".asciz \"_ZNK7WebCore11MediaPlayer6pausedEv\"\n"
        APS5_ASM_FUNCTION_END("_ZNK7WebCore11MediaPlayer6pausedEv"));
#else
__asm__(".text\n" APS5_ASM_FUNCTION("_ZNK7WebCore11MediaPlayer6pausedEv")
        "test %rdi, %rdi\n"
        "jz 1f\n"
        "mov 0x50(%rdi), %rdi\n"
        "test %rdi, %rdi\n"
        "jz 1f\n"
        "mov (%rdi), %rax\n"
        "jmp *0x168(%rax)\n"
        "1:\n"
        "lea 2f(%rip), %rdi\n"
        "jmp " APS5_ASM_SYMBOL("NKWebKitNullDelegate_nid_no_patch") "\n"
        "2:\n"
        ".asciz \"_ZNK7WebCore11MediaPlayer6pausedEv\"\n"
        APS5_ASM_FUNCTION_END("_ZNK7WebCore11MediaPlayer6pausedEv"));
#endif

#if defined(__aarch64__)
__asm__(".text\n.p2align 2\n" APS5_ASM_FUNCTION("_ZNK7WebCore11MediaPlayer7seekingEv")
        "cbz x0, 1f\n"
        "ldr x0, [x0, #0x50]\n"
        "cbz x0, 1f\n"
        "ldr x16, [x0, #0]\n"
        "ldr x16, [x16, #0x120]\n"
        "br x16\n"
        "1:\n"
        "adr x0, 2f\n"
        "b " APS5_ASM_SYMBOL("NKWebKitNullDelegate_nid_no_patch") "\n"
        "2:\n"
        ".asciz \"_ZNK7WebCore11MediaPlayer7seekingEv\"\n"
        APS5_ASM_FUNCTION_END("_ZNK7WebCore11MediaPlayer7seekingEv"));
#else
__asm__(".text\n" APS5_ASM_FUNCTION("_ZNK7WebCore11MediaPlayer7seekingEv")
        "test %rdi, %rdi\n"
        "jz 1f\n"
        "mov 0x50(%rdi), %rdi\n"
        "test %rdi, %rdi\n"
        "jz 1f\n"
        "mov (%rdi), %rax\n"
        "jmp *0x120(%rax)\n"
        "1:\n"
        "lea 2f(%rip), %rdi\n"
        "jmp " APS5_ASM_SYMBOL("NKWebKitNullDelegate_nid_no_patch") "\n"
        "2:\n"
        ".asciz \"_ZNK7WebCore11MediaPlayer7seekingEv\"\n"
        APS5_ASM_FUNCTION_END("_ZNK7WebCore11MediaPlayer7seekingEv"));
#endif

#if defined(__aarch64__)
__asm__(".text\n.p2align 2\n" APS5_ASM_FUNCTION("_ZNK7WebCore11MediaPlayer8hasAudioEv")
        "cbz x0, 1f\n"
        "ldr x0, [x0, #0x50]\n"
        "cbz x0, 1f\n"
        "ldr x16, [x0, #0]\n"
        "ldr x16, [x16, #0xa0]\n"
        "br x16\n"
        "1:\n"
        "adr x0, 2f\n"
        "b " APS5_ASM_SYMBOL("NKWebKitNullDelegate_nid_no_patch") "\n"
        "2:\n"
        ".asciz \"_ZNK7WebCore11MediaPlayer8hasAudioEv\"\n"
        APS5_ASM_FUNCTION_END("_ZNK7WebCore11MediaPlayer8hasAudioEv"));
#else
__asm__(".text\n" APS5_ASM_FUNCTION("_ZNK7WebCore11MediaPlayer8hasAudioEv")
        "test %rdi, %rdi\n"
        "jz 1f\n"
        "mov 0x50(%rdi), %rdi\n"
        "test %rdi, %rdi\n"
        "jz 1f\n"
        "mov (%rdi), %rax\n"
        "jmp *0xa0(%rax)\n"
        "1:\n"
        "lea 2f(%rip), %rdi\n"
        "jmp " APS5_ASM_SYMBOL("NKWebKitNullDelegate_nid_no_patch") "\n"
        "2:\n"
        ".asciz \"_ZNK7WebCore11MediaPlayer8hasAudioEv\"\n"
        APS5_ASM_FUNCTION_END("_ZNK7WebCore11MediaPlayer8hasAudioEv"));
#endif

#if defined(__aarch64__)
__asm__(".text\n.p2align 2\n" APS5_ASM_FUNCTION("_ZNK7WebCore11MediaPlayer8hasVideoEv")
        "cbz x0, 1f\n"
        "ldr x0, [x0, #0x50]\n"
        "cbz x0, 1f\n"
        "ldr x16, [x0, #0]\n"
        "ldr x16, [x16, #0x98]\n"
        "br x16\n"
        "1:\n"
        "adr x0, 2f\n"
        "b " APS5_ASM_SYMBOL("NKWebKitNullDelegate_nid_no_patch") "\n"
        "2:\n"
        ".asciz \"_ZNK7WebCore11MediaPlayer8hasVideoEv\"\n"
        APS5_ASM_FUNCTION_END("_ZNK7WebCore11MediaPlayer8hasVideoEv"));
#else
__asm__(".text\n" APS5_ASM_FUNCTION("_ZNK7WebCore11MediaPlayer8hasVideoEv")
        "test %rdi, %rdi\n"
        "jz 1f\n"
        "mov 0x50(%rdi), %rdi\n"
        "test %rdi, %rdi\n"
        "jz 1f\n"
        "mov (%rdi), %rax\n"
        "jmp *0x98(%rax)\n"
        "1:\n"
        "lea 2f(%rip), %rdi\n"
        "jmp " APS5_ASM_SYMBOL("NKWebKitNullDelegate_nid_no_patch") "\n"
        "2:\n"
        ".asciz \"_ZNK7WebCore11MediaPlayer8hasVideoEv\"\n"
        APS5_ASM_FUNCTION_END("_ZNK7WebCore11MediaPlayer8hasVideoEv"));
#endif

#if defined(__aarch64__)
__asm__(".text\n.p2align 2\n" APS5_ASM_FUNCTION("_ZNK7WebCore11MediaPlayer9isLoopingEv")
        "cbz x0, 1f\n"
        "ldr x0, [x0, #0x18]\n"
        "cbz x0, 1f\n"
        "ldr x16, [x0, #0]\n"
        "ldr x16, [x16, #0xf0]\n"
        "br x16\n"
        "1:\n"
        "adr x0, 2f\n"
        "b " APS5_ASM_SYMBOL("NKWebKitNullDelegate_nid_no_patch") "\n"
        "2:\n"
        ".asciz \"_ZNK7WebCore11MediaPlayer9isLoopingEv\"\n"
        APS5_ASM_FUNCTION_END("_ZNK7WebCore11MediaPlayer9isLoopingEv"));
#else
__asm__(".text\n" APS5_ASM_FUNCTION("_ZNK7WebCore11MediaPlayer9isLoopingEv")
        "test %rdi, %rdi\n"
        "jz 1f\n"
        "mov 0x18(%rdi), %rdi\n"
        "test %rdi, %rdi\n"
        "jz 1f\n"
        "mov (%rdi), %rax\n"
        "jmp *0xf0(%rax)\n"
        "1:\n"
        "lea 2f(%rip), %rdi\n"
        "jmp " APS5_ASM_SYMBOL("NKWebKitNullDelegate_nid_no_patch") "\n"
        "2:\n"
        ".asciz \"_ZNK7WebCore11MediaPlayer9isLoopingEv\"\n"
        APS5_ASM_FUNCTION_END("_ZNK7WebCore11MediaPlayer9isLoopingEv"));
#endif

#if defined(__aarch64__)
__asm__(".text\n.p2align 2\n" APS5_ASM_FUNCTION("_ZNK7WebCore16HTMLInputElement11valueAsDateEv")
        "cbz x0, 1f\n"
        "ldr x0, [x0, #0xf8]\n"
        "cbz x0, 1f\n"
        "ldr x16, [x0, #0]\n"
        "ldr x16, [x16, #0x58]\n"
        "br x16\n"
        "1:\n"
        "adr x0, 2f\n"
        "b " APS5_ASM_SYMBOL("NKWebKitNullDelegate_nid_no_patch") "\n"
        "2:\n"
        ".asciz \"_ZNK7WebCore16HTMLInputElement11valueAsDateEv\"\n"
        APS5_ASM_FUNCTION_END("_ZNK7WebCore16HTMLInputElement11valueAsDateEv"));
#else
__asm__(".text\n" APS5_ASM_FUNCTION("_ZNK7WebCore16HTMLInputElement11valueAsDateEv")
        "test %rdi, %rdi\n"
        "jz 1f\n"
        "mov 0xf8(%rdi), %rdi\n"
        "test %rdi, %rdi\n"
        "jz 1f\n"
        "mov (%rdi), %rax\n"
        "jmp *0x58(%rax)\n"
        "1:\n"
        "lea 2f(%rip), %rdi\n"
        "jmp " APS5_ASM_SYMBOL("NKWebKitNullDelegate_nid_no_patch") "\n"
        "2:\n"
        ".asciz \"_ZNK7WebCore16HTMLInputElement11valueAsDateEv\"\n"
        APS5_ASM_FUNCTION_END("_ZNK7WebCore16HTMLInputElement11valueAsDateEv"));
#endif

#if defined(__aarch64__)
__asm__(".text\n.p2align 2\n" APS5_ASM_FUNCTION("_ZNK7WebCore16HTMLInputElement13valueAsNumberEv")
        "cbz x0, 1f\n"
        "ldr x0, [x0, #0xf8]\n"
        "cbz x0, 1f\n"
        "ldr x16, [x0, #0]\n"
        "ldr x16, [x16, #0x68]\n"
        "br x16\n"
        "1:\n"
        "adr x0, 2f\n"
        "b " APS5_ASM_SYMBOL("NKWebKitNullDelegate_nid_no_patch") "\n"
        "2:\n"
        ".asciz \"_ZNK7WebCore16HTMLInputElement13valueAsNumberEv\"\n"
        APS5_ASM_FUNCTION_END("_ZNK7WebCore16HTMLInputElement13valueAsNumberEv"));
#else
__asm__(".text\n" APS5_ASM_FUNCTION("_ZNK7WebCore16HTMLInputElement13valueAsNumberEv")
        "test %rdi, %rdi\n"
        "jz 1f\n"
        "mov 0xf8(%rdi), %rdi\n"
        "test %rdi, %rdi\n"
        "jz 1f\n"
        "mov (%rdi), %rax\n"
        "jmp *0x68(%rax)\n"
        "1:\n"
        "lea 2f(%rip), %rdi\n"
        "jmp " APS5_ASM_SYMBOL("NKWebKitNullDelegate_nid_no_patch") "\n"
        "2:\n"
        ".asciz \"_ZNK7WebCore16HTMLInputElement13valueAsNumberEv\"\n"
        APS5_ASM_FUNCTION_END("_ZNK7WebCore16HTMLInputElement13valueAsNumberEv"));
#endif

#if defined(__aarch64__)
__asm__(".text\n.p2align 2\n" APS5_ASM_FUNCTION("_ZNK7WebCore16HTMLInputElement21autoFillButtonElementEv")
        "cbz x0, 1f\n"
        "ldr x0, [x0, #0xf8]\n"
        "cbz x0, 1f\n"
        "ldr x16, [x0, #0]\n"
        "ldr x16, [x16, #0x218]\n"
        "br x16\n"
        "1:\n"
        "adr x0, 2f\n"
        "b " APS5_ASM_SYMBOL("NKWebKitNullDelegate_nid_no_patch") "\n"
        "2:\n"
        ".asciz \"_ZNK7WebCore16HTMLInputElement21autoFillButtonElementEv\"\n"
        APS5_ASM_FUNCTION_END("_ZNK7WebCore16HTMLInputElement21autoFillButtonElementEv"));
#else
__asm__(".text\n" APS5_ASM_FUNCTION("_ZNK7WebCore16HTMLInputElement21autoFillButtonElementEv")
        "test %rdi, %rdi\n"
        "jz 1f\n"
        "mov 0xf8(%rdi), %rdi\n"
        "test %rdi, %rdi\n"
        "jz 1f\n"
        "mov (%rdi), %rax\n"
        "jmp *0x218(%rax)\n"
        "1:\n"
        "lea 2f(%rip), %rdi\n"
        "jmp " APS5_ASM_SYMBOL("NKWebKitNullDelegate_nid_no_patch") "\n"
        "2:\n"
        ".asciz \"_ZNK7WebCore16HTMLInputElement21autoFillButtonElementEv\"\n"
        APS5_ASM_FUNCTION_END("_ZNK7WebCore16HTMLInputElement21autoFillButtonElementEv"));
#endif

#if defined(__aarch64__)
__asm__(".text\n.p2align 2\n" APS5_ASM_FUNCTION("_ZNK7WebCore16HTMLInputElement5widthEv")
        "cbz x0, 1f\n"
        "ldr x0, [x0, #0xf8]\n"
        "cbz x0, 1f\n"
        "ldr x16, [x0, #0]\n"
        "ldr x16, [x16, #0x370]\n"
        "br x16\n"
        "1:\n"
        "adr x0, 2f\n"
        "b " APS5_ASM_SYMBOL("NKWebKitNullDelegate_nid_no_patch") "\n"
        "2:\n"
        ".asciz \"_ZNK7WebCore16HTMLInputElement5widthEv\"\n"
        APS5_ASM_FUNCTION_END("_ZNK7WebCore16HTMLInputElement5widthEv"));
#else
__asm__(".text\n" APS5_ASM_FUNCTION("_ZNK7WebCore16HTMLInputElement5widthEv")
        "test %rdi, %rdi\n"
        "jz 1f\n"
        "mov 0xf8(%rdi), %rdi\n"
        "test %rdi, %rdi\n"
        "jz 1f\n"
        "mov (%rdi), %rax\n"
        "jmp *0x370(%rax)\n"
        "1:\n"
        "lea 2f(%rip), %rdi\n"
        "jmp " APS5_ASM_SYMBOL("NKWebKitNullDelegate_nid_no_patch") "\n"
        "2:\n"
        ".asciz \"_ZNK7WebCore16HTMLInputElement5widthEv\"\n"
        APS5_ASM_FUNCTION_END("_ZNK7WebCore16HTMLInputElement5widthEv"));
#endif

#if defined(__aarch64__)
__asm__(".text\n.p2align 2\n" APS5_ASM_FUNCTION("_ZNK7WebCore16HTMLInputElement6heightEv")
        "cbz x0, 1f\n"
        "ldr x0, [x0, #0xf8]\n"
        "cbz x0, 1f\n"
        "ldr x16, [x0, #0]\n"
        "ldr x16, [x16, #0x368]\n"
        "br x16\n"
        "1:\n"
        "adr x0, 2f\n"
        "b " APS5_ASM_SYMBOL("NKWebKitNullDelegate_nid_no_patch") "\n"
        "2:\n"
        ".asciz \"_ZNK7WebCore16HTMLInputElement6heightEv\"\n"
        APS5_ASM_FUNCTION_END("_ZNK7WebCore16HTMLInputElement6heightEv"));
#else
__asm__(".text\n" APS5_ASM_FUNCTION("_ZNK7WebCore16HTMLInputElement6heightEv")
        "test %rdi, %rdi\n"
        "jz 1f\n"
        "mov 0xf8(%rdi), %rdi\n"
        "test %rdi, %rdi\n"
        "jz 1f\n"
        "mov (%rdi), %rax\n"
        "jmp *0x368(%rax)\n"
        "1:\n"
        "lea 2f(%rip), %rdi\n"
        "jmp " APS5_ASM_SYMBOL("NKWebKitNullDelegate_nid_no_patch") "\n"
        "2:\n"
        ".asciz \"_ZNK7WebCore16HTMLInputElement6heightEv\"\n"
        APS5_ASM_FUNCTION_END("_ZNK7WebCore16HTMLInputElement6heightEv"));
#endif

#if defined(__aarch64__)
__asm__(".text\n.p2align 2\n" APS5_ASM_FUNCTION("_ZNK7WebCore18RenderLayerBacking12tiledBackingEv")
        "cbz x0, 1f\n"
        "ldr x0, [x0, #0x38]\n"
        "cbz x0, 1f\n"
        "ldr x16, [x0, #0]\n"
        "ldr x16, [x16, #0x2e0]\n"
        "br x16\n"
        "1:\n"
        "adr x0, 2f\n"
        "b " APS5_ASM_SYMBOL("NKWebKitNullDelegate_nid_no_patch") "\n"
        "2:\n"
        ".asciz \"_ZNK7WebCore18RenderLayerBacking12tiledBackingEv\"\n"
        APS5_ASM_FUNCTION_END("_ZNK7WebCore18RenderLayerBacking12tiledBackingEv"));
#else
__asm__(".text\n" APS5_ASM_FUNCTION("_ZNK7WebCore18RenderLayerBacking12tiledBackingEv")
        "test %rdi, %rdi\n"
        "jz 1f\n"
        "mov 0x38(%rdi), %rdi\n"
        "test %rdi, %rdi\n"
        "jz 1f\n"
        "mov (%rdi), %rax\n"
        "jmp *0x2e0(%rax)\n"
        "1:\n"
        "lea 2f(%rip), %rdi\n"
        "jmp " APS5_ASM_SYMBOL("NKWebKitNullDelegate_nid_no_patch") "\n"
        "2:\n"
        ".asciz \"_ZNK7WebCore18RenderLayerBacking12tiledBackingEv\"\n"
        APS5_ASM_FUNCTION_END("_ZNK7WebCore18RenderLayerBacking12tiledBackingEv"));
#endif

#if defined(__aarch64__)
__asm__(".text\n.p2align 2\n" APS5_ASM_FUNCTION("_ZNK7WebCore21BackForwardController12forwardCountEv")
        "cbz x0, 1f\n"
        "ldr x0, [x0, #0x8]\n"
        "cbz x0, 1f\n"
        "ldr x16, [x0, #0]\n"
        "ldr x16, [x16, #0x30]\n"
        "br x16\n"
        "1:\n"
        "adr x0, 2f\n"
        "b " APS5_ASM_SYMBOL("NKWebKitNullDelegate_nid_no_patch") "\n"
        "2:\n"
        ".asciz \"_ZNK7WebCore21BackForwardController12forwardCountEv\"\n"
        APS5_ASM_FUNCTION_END("_ZNK7WebCore21BackForwardController12forwardCountEv"));
#else
__asm__(".text\n" APS5_ASM_FUNCTION("_ZNK7WebCore21BackForwardController12forwardCountEv")
        "test %rdi, %rdi\n"
        "jz 1f\n"
        "mov 0x8(%rdi), %rdi\n"
        "test %rdi, %rdi\n"
        "jz 1f\n"
        "mov (%rdi), %rax\n"
        "jmp *0x30(%rax)\n"
        "1:\n"
        "lea 2f(%rip), %rdi\n"
        "jmp " APS5_ASM_SYMBOL("NKWebKitNullDelegate_nid_no_patch") "\n"
        "2:\n"
        ".asciz \"_ZNK7WebCore21BackForwardController12forwardCountEv\"\n"
        APS5_ASM_FUNCTION_END("_ZNK7WebCore21BackForwardController12forwardCountEv"));
#endif

#if defined(__aarch64__)
__asm__(".text\n.p2align 2\n" APS5_ASM_FUNCTION("_ZNK7WebCore21BackForwardController9backCountEv")
        "cbz x0, 1f\n"
        "ldr x0, [x0, #0x8]\n"
        "cbz x0, 1f\n"
        "ldr x16, [x0, #0]\n"
        "ldr x16, [x16, #0x28]\n"
        "br x16\n"
        "1:\n"
        "adr x0, 2f\n"
        "b " APS5_ASM_SYMBOL("NKWebKitNullDelegate_nid_no_patch") "\n"
        "2:\n"
        ".asciz \"_ZNK7WebCore21BackForwardController9backCountEv\"\n"
        APS5_ASM_FUNCTION_END("_ZNK7WebCore21BackForwardController9backCountEv"));
#else
__asm__(".text\n" APS5_ASM_FUNCTION("_ZNK7WebCore21BackForwardController9backCountEv")
        "test %rdi, %rdi\n"
        "jz 1f\n"
        "mov 0x8(%rdi), %rdi\n"
        "test %rdi, %rdi\n"
        "jz 1f\n"
        "mov (%rdi), %rax\n"
        "jmp *0x28(%rax)\n"
        "1:\n"
        "lea 2f(%rip), %rdi\n"
        "jmp " APS5_ASM_SYMBOL("NKWebKitNullDelegate_nid_no_patch") "\n"
        "2:\n"
        ".asciz \"_ZNK7WebCore21BackForwardController9backCountEv\"\n"
        APS5_ASM_FUNCTION_END("_ZNK7WebCore21BackForwardController9backCountEv"));
#endif

#if defined(__aarch64__)
__asm__(".text\n.p2align 2\n" APS5_ASM_FUNCTION("_ZNK7WebCore6Chrome13setWindowRectERKNS_9FloatRectE")
        "cbz x0, 1f\n"
        "ldr x0, [x0, #0x10]\n"
        "cbz x0, 1f\n"
        "ldr x16, [x0, #0]\n"
        "ldr x16, [x16, #0x8]\n"
        "br x16\n"
        "1:\n"
        "adr x0, 2f\n"
        "b " APS5_ASM_SYMBOL("NKWebKitNullDelegate_nid_no_patch") "\n"
        "2:\n"
        ".asciz \"_ZNK7WebCore6Chrome13setWindowRectERKNS_9FloatRectE\"\n"
        APS5_ASM_FUNCTION_END("_ZNK7WebCore6Chrome13setWindowRectERKNS_9FloatRectE"));
#else
__asm__(".text\n" APS5_ASM_FUNCTION("_ZNK7WebCore6Chrome13setWindowRectERKNS_9FloatRectE")
        "test %rdi, %rdi\n"
        "jz 1f\n"
        "mov 0x10(%rdi), %rdi\n"
        "test %rdi, %rdi\n"
        "jz 1f\n"
        "mov (%rdi), %rax\n"
        "jmp *0x8(%rax)\n"
        "1:\n"
        "lea 2f(%rip), %rdi\n"
        "jmp " APS5_ASM_SYMBOL("NKWebKitNullDelegate_nid_no_patch") "\n"
        "2:\n"
        ".asciz \"_ZNK7WebCore6Chrome13setWindowRectERKNS_9FloatRectE\"\n"
        APS5_ASM_FUNCTION_END("_ZNK7WebCore6Chrome13setWindowRectERKNS_9FloatRectE"));
#endif

#if defined(__aarch64__)
__asm__(".text\n.p2align 2\n" APS5_ASM_FUNCTION("_ZNK7WebCore6Chrome4showEv")
        "cbz x0, 1f\n"
        "ldr x0, [x0, #0x10]\n"
        "cbz x0, 1f\n"
        "ldr x16, [x0, #0]\n"
        "ldr x16, [x16, #0x58]\n"
        "br x16\n"
        "1:\n"
        "adr x0, 2f\n"
        "b " APS5_ASM_SYMBOL("NKWebKitNullDelegate_nid_no_patch") "\n"
        "2:\n"
        ".asciz \"_ZNK7WebCore6Chrome4showEv\"\n"
        APS5_ASM_FUNCTION_END("_ZNK7WebCore6Chrome4showEv"));
#else
__asm__(".text\n" APS5_ASM_FUNCTION("_ZNK7WebCore6Chrome4showEv")
        "test %rdi, %rdi\n"
        "jz 1f\n"
        "mov 0x10(%rdi), %rdi\n"
        "test %rdi, %rdi\n"
        "jz 1f\n"
        "mov (%rdi), %rax\n"
        "jmp *0x58(%rax)\n"
        "1:\n"
        "lea 2f(%rip), %rdi\n"
        "jmp " APS5_ASM_SYMBOL("NKWebKitNullDelegate_nid_no_patch") "\n"
        "2:\n"
        ".asciz \"_ZNK7WebCore6Chrome4showEv\"\n"
        APS5_ASM_FUNCTION_END("_ZNK7WebCore6Chrome4showEv"));
#endif
