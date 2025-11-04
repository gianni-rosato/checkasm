// Copyright © 2025, Halide Compression, LLC
// All rights reserved.
//
// Redistribution and use in source and binary forms, with or without
// modification, are permitted provided that the following conditions are met:
//
// 1. Redistributions of source code must retain the above copyright notice, this
//    list of conditions and the following disclaimer.
//
// 2. Redistributions in binary form must reproduce the above copyright notice,
//    this list of conditions and the following disclaimer in the documentation
//    and/or other materials provided with the distribution.
//
// THIS SOFTWARE IS PROVIDED BY THE COPYRIGHT HOLDERS AND CONTRIBUTORS "AS IS" AND
// ANY EXPRESS OR IMPLIED WARRANTIES, INCLUDING, BUT NOT LIMITED TO, THE IMPLIED
// WARRANTIES OF MERCHANTABILITY AND FITNESS FOR A PARTICULAR PURPOSE ARE
// DISCLAIMED. IN NO EVENT SHALL THE COPYRIGHT OWNER OR CONTRIBUTORS BE LIABLE FOR
// ANY DIRECT, INDIRECT, INCIDENTAL, SPECIAL, EXEMPLARY, OR CONSEQUENTIAL DAMAGES
// (INCLUDING, BUT NOT LIMITED TO, PROCUREMENT OF SUBSTITUTE GOODS OR SERVICES;
// LOSS OF USE, DATA, OR PROFITS; OR BUSINESS INTERRUPTION) HOWEVER CAUSED AND
// ON ANY THEORY OF LIABILITY, WHETHER IN CONTRACT, STRICT LIABILITY, OR TORT
// (INCLUDING NEGLIGENCE OR OTHERWISE) ARISING IN ANY WAY OUT OF THE USE OF THIS
// SOFTWARE, EVEN IF ADVISED OF THE POSSIBILITY OF SUCH DAMAGE.

const std = @import("std");

pub fn build(b: *std.Build) void {
    const target = b.standardTargetOptions(.{});
    const optimize = b.standardOptimizeOption(.{});
    const t = target.result;

    // Check for memory sanitizer
    if (b.option(bool, "memory_sanitizer", "Enable memory sanitizer") orelse false)
        @panic("asm causes false positives with the memory sanitizer.");

    const common_config = .{
        .ARCH_AARCH64 = t.cpu.arch.isAARCH64(),
        .ARCH_ALPHA = false,
        .ARCH_ARM = t.cpu.arch.isArm() and !t.cpu.arch.isAARCH64(),
        .ARCH_AVR32 = false,
        .ARCH_AVR32_AP = false,
        .ARCH_AVR32_UC = false,
        .ARCH_BFIN = false,
        .ARCH_IA64 = false,
        .ARCH_LOONGARCH = t.cpu.arch == .loongarch32 or t.cpu.arch == .loongarch64,
        .ARCH_LOONGARCH32 = t.cpu.arch == .loongarch32,
        .ARCH_LOONGARCH64 = t.cpu.arch == .loongarch64,
        .ARCH_M68K = t.cpu.arch == .m68k,
        .ARCH_MIPS = t.cpu.arch.isMIPS(),
        .ARCH_MIPS64 = t.cpu.arch.isMIPS64(),
        .ARCH_PARISC = false,
        .ARCH_PPC = t.cpu.arch.isPowerPC(),
        .ARCH_PPC64 = t.cpu.arch.isPowerPC64(),
        .ARCH_RISCV = t.cpu.arch.isRISCV(),
        .ARCH_S390 = t.cpu.arch == .s390x,
        .ARCH_SH4 = false,
        .ARCH_SPARC = t.cpu.arch.isSPARC(),
        .ARCH_SPARC64 = t.cpu.arch == .sparc64,
        .ARCH_TILEGX = false,
        .ARCH_TILEPRO = false,
        .ARCH_X86 = t.cpu.arch.isX86(),
        .ARCH_X86_32 = t.cpu.arch == .x86,
        .ARCH_X86_64 = t.cpu.arch == .x86_64,

        .HAVE_ARMV5TE = t.cpu.arch.isArm() and std.Target.arm.featureSetHas(t.cpu.features, .has_v5te),
        .HAVE_ARMV6 = t.cpu.arch.isArm() and std.Target.arm.featureSetHas(t.cpu.features, .has_v6),
        .HAVE_ARMV6T2 = t.cpu.arch.isArm() and std.Target.arm.featureSetHas(t.cpu.features, .has_v6t2),
        .HAVE_ARMV8 = t.cpu.arch.isArm() and std.Target.arm.featureSetHas(t.cpu.features, .has_v8),
        .HAVE_DOTPROD = (t.cpu.arch.isArm() and std.Target.arm.featureSetHas(t.cpu.features, .dotprod)) or (t.cpu.arch.isAARCH64() and std.Target.aarch64.featureSetHas(t.cpu.features, .dotprod)),
        .HAVE_I8MM = (t.cpu.arch.isArm() and std.Target.arm.featureSetHas(t.cpu.features, .i8mm)) or (t.cpu.arch.isAARCH64() and std.Target.aarch64.featureSetHas(t.cpu.features, .i8mm)),
        .HAVE_NEON = (t.cpu.arch.isArm() and std.Target.arm.featureSetHas(t.cpu.features, .neon)) or (t.cpu.arch.isAARCH64() and std.Target.aarch64.featureSetHas(t.cpu.features, .neon)),
        .HAVE_VFP = t.cpu.arch.isArm() and std.Target.arm.featureSetHas(t.cpu.features, .vfp2),
        .HAVE_VFPV3 = t.cpu.arch.isArm() and std.Target.arm.featureSetHas(t.cpu.features, .vfp3),
        .HAVE_SETEND = false,
        .HAVE_ALTIVEC = t.cpu.arch.isPowerPC() and std.Target.powerpc.featureSetHas(t.cpu.features, .altivec),
        .HAVE_DCBZL = false,
        .HAVE_LDBRX = t.cpu.arch.isPowerPC() and std.Target.powerpc.featureSetHas(t.cpu.features, .ldbrx),
        .HAVE_POWER8 = t.cpu.arch.isPowerPC() and std.Target.powerpc.featureSetHas(t.cpu.features, .power8_vector),
        .HAVE_PPC4XX = t.cpu.arch.isPowerPC() and std.Target.powerpc.featureSetHas(t.cpu.features, .ppc4xx),
        .HAVE_VSX = t.cpu.arch.isPowerPC() and std.Target.powerpc.featureSetHas(t.cpu.features, .vsx),
        .HAVE_RV = false,
        .HAVE_RVV = false,
        .HAVE_AESNI = t.cpu.arch.isX86() and std.Target.x86.featureSetHas(t.cpu.features, .aes),
        .HAVE_AMD3DNOW = t.cpu.arch.isX86() and std.Target.x86.featureSetHas(t.cpu.features, .@"3dnow"),
        .HAVE_AMD3DNOWEXT = t.cpu.arch.isX86() and std.Target.x86.featureSetHas(t.cpu.features, .@"3dnow"),
        .HAVE_AVX = t.cpu.arch.isX86() and std.Target.x86.featureSetHas(t.cpu.features, .avx),
        .HAVE_AVX2 = t.cpu.arch.isX86() and std.Target.x86.featureSetHas(t.cpu.features, .avx2),
        .HAVE_AVX512 = t.cpu.arch.isX86() and std.Target.x86.featureSetHas(t.cpu.features, .avx512f),
        .HAVE_AVX512ICL = t.cpu.arch.isX86() and std.Target.x86.featureSetHas(t.cpu.features, .avx512f),
        .HAVE_FMA3 = t.cpu.arch.isX86() and std.Target.x86.featureSetHas(t.cpu.features, .fma),
        .HAVE_FMA4 = t.cpu.arch.isX86() and std.Target.x86.featureSetHas(t.cpu.features, .fma4),
        .HAVE_MMX = t.cpu.arch.isX86() and std.Target.x86.featureSetHas(t.cpu.features, .mmx),
        .HAVE_MMXEXT = t.cpu.arch.isX86() and std.Target.x86.featureSetHas(t.cpu.features, .mmx),
        .HAVE_SSE = t.cpu.arch.isX86() and std.Target.x86.featureSetHas(t.cpu.features, .sse),
        .HAVE_SSE2 = t.cpu.arch.isX86() and std.Target.x86.featureSetHas(t.cpu.features, .sse2),
        .HAVE_SSE3 = t.cpu.arch.isX86() and std.Target.x86.featureSetHas(t.cpu.features, .sse3),
        .HAVE_SSE4 = t.cpu.arch.isX86() and std.Target.x86.featureSetHas(t.cpu.features, .sse4_1),
        .HAVE_SSE42 = t.cpu.arch.isX86() and std.Target.x86.featureSetHas(t.cpu.features, .sse4_2),
        .HAVE_SSSE3 = t.cpu.arch.isX86() and std.Target.x86.featureSetHas(t.cpu.features, .ssse3),
        .HAVE_XOP = t.cpu.arch.isX86() and std.Target.x86.featureSetHas(t.cpu.features, .xop),
        .HAVE_I686 = t.cpu.arch.isX86() and std.Target.x86.featureSetHas(t.cpu.features, .cmov) and std.Target.x86.featureSetHas(t.cpu.features, .cx8) and std.Target.x86.featureSetHas(t.cpu.features, .vzeroupper) and std.Target.x86.featureSetHas(t.cpu.features, .x87),
        .HAVE_MIPSFPU = t.cpu.arch.isMIPS() and !std.Target.mips.featureSetHas(t.cpu.features, .soft_float),
        .HAVE_MIPS32R2 = t.cpu.arch.isMIPS() and std.Target.mips.featureSetHas(t.cpu.features, .mips32r2),
        .HAVE_MIPS32R5 = t.cpu.arch.isMIPS() and std.Target.mips.featureSetHas(t.cpu.features, .mips32r5),
        .HAVE_MIPS64R2 = t.cpu.arch.isMIPS64() and std.Target.mips.featureSetHas(t.cpu.features, .mips64r2),
        .HAVE_MIPS32R6 = t.cpu.arch.isMIPS() and std.Target.mips.featureSetHas(t.cpu.features, .mips32r6),
        .HAVE_MIPS64R6 = t.cpu.arch.isMIPS64() and std.Target.mips.featureSetHas(t.cpu.features, .mips64r6),
        .HAVE_MIPSDSP = t.cpu.arch.isMIPS() and std.Target.mips.featureSetHas(t.cpu.features, .dsp),
        .HAVE_MIPSDSPR2 = t.cpu.arch.isMIPS() and std.Target.mips.featureSetHas(t.cpu.features, .dspr2),
        .HAVE_MSA = t.cpu.arch.isMIPS() and std.Target.mips.featureSetHas(t.cpu.features, .msa),
        .HAVE_LOONGSON2 = false,
        .HAVE_LOONGSON3 = false,
        .HAVE_MMI = false,
        .HAVE_LSX = false,
        .HAVE_LASX = false,

        .HAVE_ARMV5TE_EXTERNAL = t.cpu.arch.isArm() and std.Target.arm.featureSetHas(t.cpu.features, .has_v5te),
        .HAVE_ARMV6_EXTERNAL = t.cpu.arch.isArm() and std.Target.arm.featureSetHas(t.cpu.features, .has_v6),
        .HAVE_ARMV6T2_EXTERNAL = t.cpu.arch.isArm() and std.Target.arm.featureSetHas(t.cpu.features, .has_v6t2),
        .HAVE_ARMV8_EXTERNAL = t.cpu.arch.isArm() and std.Target.arm.featureSetHas(t.cpu.features, .has_v8),
        .HAVE_DOTPROD_EXTERNAL = (t.cpu.arch.isArm() and std.Target.arm.featureSetHas(t.cpu.features, .dotprod)) or (t.cpu.arch.isAARCH64() and std.Target.aarch64.featureSetHas(t.cpu.features, .dotprod)),
        .HAVE_I8MM_EXTERNAL = (t.cpu.arch.isArm() and std.Target.arm.featureSetHas(t.cpu.features, .i8mm)) or (t.cpu.arch.isAARCH64() and std.Target.aarch64.featureSetHas(t.cpu.features, .i8mm)),
        .HAVE_NEON_EXTERNAL = (t.cpu.arch.isArm() and std.Target.arm.featureSetHas(t.cpu.features, .neon)) or (t.cpu.arch.isAARCH64() and std.Target.aarch64.featureSetHas(t.cpu.features, .neon)),
        .HAVE_VFP_EXTERNAL = t.cpu.arch.isArm() and std.Target.arm.featureSetHas(t.cpu.features, .vfp2),
        .HAVE_VFPV3_EXTERNAL = t.cpu.arch.isArm() and std.Target.arm.featureSetHas(t.cpu.features, .vfp3),
        .HAVE_SETEND_EXTERNAL = false,
        .HAVE_ALTIVEC_EXTERNAL = t.cpu.arch.isPowerPC() and std.Target.powerpc.featureSetHas(t.cpu.features, .altivec),
        .HAVE_DCBZL_EXTERNAL = false,
        .HAVE_LDBRX_EXTERNAL = t.cpu.arch.isPowerPC() and std.Target.powerpc.featureSetHas(t.cpu.features, .ldbrx),
        .HAVE_POWER8_EXTERNAL = t.cpu.arch.isPowerPC() and std.Target.powerpc.featureSetHas(t.cpu.features, .power8_vector),
        .HAVE_PPC4XX_EXTERNAL = t.cpu.arch.isPowerPC() and std.Target.powerpc.featureSetHas(t.cpu.features, .ppc4xx),
        .HAVE_VSX_EXTERNAL = t.cpu.arch.isPowerPC() and std.Target.powerpc.featureSetHas(t.cpu.features, .vsx),
        .HAVE_RV_EXTERNAL = false,
        .HAVE_RVV_EXTERNAL = false,
        .HAVE_AESNI_EXTERNAL = t.cpu.arch.isX86() and std.Target.x86.featureSetHas(t.cpu.features, .aes),
        .HAVE_AMD3DNOW_EXTERNAL = false,
        .HAVE_AMD3DNOWEXT_EXTERNAL = false,
        .HAVE_AVX_EXTERNAL = t.cpu.arch.isX86() and std.Target.x86.featureSetHas(t.cpu.features, .avx),
        .HAVE_AVX2_EXTERNAL = t.cpu.arch.isX86() and std.Target.x86.featureSetHas(t.cpu.features, .avx2),
        .HAVE_AVX512_EXTERNAL = t.cpu.arch.isX86() and std.Target.x86.featureSetHas(t.cpu.features, .avx512f),
        .HAVE_AVX512ICL_EXTERNAL = t.cpu.arch.isX86() and std.Target.x86.featureSetHas(t.cpu.features, .avx512f),
        .HAVE_FMA3_EXTERNAL = t.cpu.arch.isX86() and std.Target.x86.featureSetHas(t.cpu.features, .fma),
        .HAVE_FMA4_EXTERNAL = t.cpu.arch.isX86() and std.Target.x86.featureSetHas(t.cpu.features, .fma4),
        .HAVE_MMX_EXTERNAL = t.cpu.arch.isX86() and std.Target.x86.featureSetHas(t.cpu.features, .mmx),
        .HAVE_MMXEXT_EXTERNAL = t.cpu.arch.isX86() and std.Target.x86.featureSetHas(t.cpu.features, .mmx),
        .HAVE_SSE_EXTERNAL = t.cpu.arch.isX86() and std.Target.x86.featureSetHas(t.cpu.features, .sse),
        .HAVE_SSE2_EXTERNAL = t.cpu.arch.isX86() and std.Target.x86.featureSetHas(t.cpu.features, .sse2),
        .HAVE_SSE3_EXTERNAL = t.cpu.arch.isX86() and std.Target.x86.featureSetHas(t.cpu.features, .sse3),
        .HAVE_SSE4_EXTERNAL = t.cpu.arch.isX86() and std.Target.x86.featureSetHas(t.cpu.features, .sse4_1),
        .HAVE_SSE42_EXTERNAL = t.cpu.arch.isX86() and std.Target.x86.featureSetHas(t.cpu.features, .sse4_2),
        .HAVE_SSSE3_EXTERNAL = t.cpu.arch.isX86() and std.Target.x86.featureSetHas(t.cpu.features, .ssse3),
        .HAVE_XOP_EXTERNAL = t.cpu.arch.isX86() and std.Target.x86.featureSetHas(t.cpu.features, .xop),
        .HAVE_I686_EXTERNAL = t.cpu.arch.isX86() and std.Target.x86.featureSetHas(t.cpu.features, .cmov) and std.Target.x86.featureSetHas(t.cpu.features, .cx8) and std.Target.x86.featureSetHas(t.cpu.features, .vzeroupper) and std.Target.x86.featureSetHas(t.cpu.features, .x87),
        .HAVE_MIPSFPU_EXTERNAL = t.cpu.arch.isMIPS() and !std.Target.mips.featureSetHas(t.cpu.features, .soft_float),
        .HAVE_MIPS32R2_EXTERNAL = t.cpu.arch.isMIPS() and std.Target.mips.featureSetHas(t.cpu.features, .mips32r2),
        .HAVE_MIPS32R5_EXTERNAL = t.cpu.arch.isMIPS() and std.Target.mips.featureSetHas(t.cpu.features, .mips32r5),
        .HAVE_MIPS64R2_EXTERNAL = t.cpu.arch.isMIPS64() and std.Target.mips.featureSetHas(t.cpu.features, .mips64r2),
        .HAVE_MIPS32R6_EXTERNAL = t.cpu.arch.isMIPS() and std.Target.mips.featureSetHas(t.cpu.features, .mips32r6),
        .HAVE_MIPS64R6_EXTERNAL = t.cpu.arch.isMIPS64() and std.Target.mips.featureSetHas(t.cpu.features, .mips64r6),
        .HAVE_MIPSDSP_EXTERNAL = t.cpu.arch.isMIPS() and std.Target.mips.featureSetHas(t.cpu.features, .dsp),
        .HAVE_MIPSDSPR2_EXTERNAL = t.cpu.arch.isMIPS() and std.Target.mips.featureSetHas(t.cpu.features, .dspr2),
        .HAVE_MSA_EXTERNAL = t.cpu.arch.isMIPS() and std.Target.mips.featureSetHas(t.cpu.features, .msa),
        .HAVE_LOONGSON2_EXTERNAL = false,
        .HAVE_LOONGSON3_EXTERNAL = false,
        .HAVE_MMI_EXTERNAL = false,
        .HAVE_LSX_EXTERNAL = false,
        .HAVE_LASX_EXTERNAL = false,

        .HAVE_ARMV5TE_INLINE = t.cpu.arch.isArm() and std.Target.arm.featureSetHas(t.cpu.features, .has_v5te),
        .HAVE_ARMV6_INLINE = t.cpu.arch.isArm() and std.Target.arm.featureSetHas(t.cpu.features, .has_v6),
        .HAVE_ARMV6T2_INLINE = t.cpu.arch.isArm() and std.Target.arm.featureSetHas(t.cpu.features, .has_v6t2),
        .HAVE_ARMV8_INLINE = t.cpu.arch.isArm() and std.Target.arm.featureSetHas(t.cpu.features, .has_v8),
        .HAVE_DOTPROD_INLINE = (t.cpu.arch.isArm() and std.Target.arm.featureSetHas(t.cpu.features, .dotprod)) or (t.cpu.arch.isAARCH64() and std.Target.aarch64.featureSetHas(t.cpu.features, .dotprod)),
        .HAVE_I8MM_INLINE = (t.cpu.arch.isArm() and std.Target.arm.featureSetHas(t.cpu.features, .i8mm)) or (t.cpu.arch.isAARCH64() and std.Target.aarch64.featureSetHas(t.cpu.features, .i8mm)),
        .HAVE_NEON_INLINE = (t.cpu.arch.isArm() and std.Target.arm.featureSetHas(t.cpu.features, .neon)) or (t.cpu.arch.isAARCH64() and std.Target.aarch64.featureSetHas(t.cpu.features, .neon)),
        .HAVE_VFP_INLINE = t.cpu.arch.isArm() and std.Target.arm.featureSetHas(t.cpu.features, .vfp2),
        .HAVE_VFPV3_INLINE = t.cpu.arch.isArm() and std.Target.arm.featureSetHas(t.cpu.features, .vfp3),
        .HAVE_SETEND_INLINE = false,
        .HAVE_ALTIVEC_INLINE = t.cpu.arch.isPowerPC() and std.Target.powerpc.featureSetHas(t.cpu.features, .altivec),
        .HAVE_DCBZL_INLINE = false,
        .HAVE_LDBRX_INLINE = t.cpu.arch.isPowerPC() and std.Target.powerpc.featureSetHas(t.cpu.features, .ldbrx),
        .HAVE_POWER8_INLINE = t.cpu.arch.isPowerPC() and std.Target.powerpc.featureSetHas(t.cpu.features, .power8_vector),
        .HAVE_PPC4XX_INLINE = t.cpu.arch.isPowerPC() and std.Target.powerpc.featureSetHas(t.cpu.features, .ppc4xx),
        .HAVE_VSX_INLINE = t.cpu.arch.isPowerPC() and std.Target.powerpc.featureSetHas(t.cpu.features, .vsx),
        .HAVE_RV_INLINE = false,
        .HAVE_RVV_INLINE = false,
        .HAVE_AESNI_INLINE = t.cpu.arch.isX86() and std.Target.x86.featureSetHas(t.cpu.features, .aes),
        .HAVE_AMD3DNOW_INLINE = true,
        .HAVE_AMD3DNOWEXT_INLINE = true,
        .HAVE_AVX_INLINE = t.cpu.arch.isX86() and std.Target.x86.featureSetHas(t.cpu.features, .avx),
        .HAVE_AVX2_INLINE = t.cpu.arch.isX86() and std.Target.x86.featureSetHas(t.cpu.features, .avx2),
        .HAVE_AVX512_INLINE = t.cpu.arch.isX86() and std.Target.x86.featureSetHas(t.cpu.features, .avx512f),
        .HAVE_AVX512ICL_INLINE = t.cpu.arch.isX86() and std.Target.x86.featureSetHas(t.cpu.features, .avx512f),
        .HAVE_FMA3_INLINE = t.cpu.arch.isX86() and std.Target.x86.featureSetHas(t.cpu.features, .fma),
        .HAVE_FMA4_INLINE = t.cpu.arch.isX86() and std.Target.x86.featureSetHas(t.cpu.features, .fma4),
        .HAVE_MMX_INLINE = t.cpu.arch.isX86() and std.Target.x86.featureSetHas(t.cpu.features, .mmx),
        .HAVE_MMXEXT_INLINE = t.cpu.arch.isX86() and std.Target.x86.featureSetHas(t.cpu.features, .mmx),
        .HAVE_SSE_INLINE = t.cpu.arch.isX86() and std.Target.x86.featureSetHas(t.cpu.features, .sse),
        .HAVE_SSE2_INLINE = t.cpu.arch.isX86() and std.Target.x86.featureSetHas(t.cpu.features, .sse2),
        .HAVE_SSE3_INLINE = t.cpu.arch.isX86() and std.Target.x86.featureSetHas(t.cpu.features, .sse3),
        .HAVE_SSE4_INLINE = t.cpu.arch.isX86() and std.Target.x86.featureSetHas(t.cpu.features, .sse4_1),
        .HAVE_SSE42_INLINE = t.cpu.arch.isX86() and std.Target.x86.featureSetHas(t.cpu.features, .sse4_2),
        .HAVE_SSSE3_INLINE = t.cpu.arch.isX86() and std.Target.x86.featureSetHas(t.cpu.features, .ssse3),
        .HAVE_XOP_INLINE = t.cpu.arch.isX86() and std.Target.x86.featureSetHas(t.cpu.features, .xop),
        .HAVE_I686_INLINE = t.cpu.arch.isX86() and std.Target.x86.featureSetHas(t.cpu.features, .cmov) and std.Target.x86.featureSetHas(t.cpu.features, .cx8) and std.Target.x86.featureSetHas(t.cpu.features, .vzeroupper) and std.Target.x86.featureSetHas(t.cpu.features, .x87),
        .HAVE_MIPSFPU_INLINE = t.cpu.arch.isMIPS() and !std.Target.mips.featureSetHas(t.cpu.features, .soft_float),
        .HAVE_MIPS32R2_INLINE = t.cpu.arch.isMIPS() and std.Target.mips.featureSetHas(t.cpu.features, .mips32r2),
        .HAVE_MIPS32R5_INLINE = t.cpu.arch.isMIPS() and std.Target.mips.featureSetHas(t.cpu.features, .mips32r5),
        .HAVE_MIPS64R2_INLINE = t.cpu.arch.isMIPS64() and std.Target.mips.featureSetHas(t.cpu.features, .mips64r2),
        .HAVE_MIPS32R6_INLINE = t.cpu.arch.isMIPS() and std.Target.mips.featureSetHas(t.cpu.features, .mips32r6),
        .HAVE_MIPS64R6_INLINE = t.cpu.arch.isMIPS64() and std.Target.mips.featureSetHas(t.cpu.features, .mips64r6),
        .HAVE_MIPSDSP_INLINE = t.cpu.arch.isMIPS() and std.Target.mips.featureSetHas(t.cpu.features, .dsp),
        .HAVE_MIPSDSPR2_INLINE = t.cpu.arch.isMIPS() and std.Target.mips.featureSetHas(t.cpu.features, .dspr2),
        .HAVE_MSA_INLINE = t.cpu.arch.isMIPS() and std.Target.mips.featureSetHas(t.cpu.features, .msa),
        .HAVE_LOONGSON2_INLINE = false,
        .HAVE_LOONGSON3_INLINE = false,
        .HAVE_MMI_INLINE = false,
        .HAVE_LSX_INLINE = false,
        .HAVE_LASX_INLINE = false,

        .HAVE_ALIGNED_STACK = true,
        .HAVE_FAST_64BIT = true,
        .HAVE_FAST_CLZ = true,
        .HAVE_FAST_CMOV = true,
        .HAVE_FAST_FLOAT16 = false,
        .HAVE_LOCAL_ALIGNED = true,
        .HAVE_SIMD_ALIGN_16 = true,
        .HAVE_SIMD_ALIGN_32 = true,
        .HAVE_SIMD_ALIGN_64 = true,
        .HAVE_ATOMIC_CAS_PTR = false,
        .HAVE_MACHINE_RW_BARRIER = false,
        .HAVE_MEMORYBARRIER = false,
        .HAVE_MM_EMPTY = true,
        .HAVE_RDTSC = false,
        .HAVE_SEM_TIMEDWAIT = true,
        .HAVE_SYNC_VAL_COMPARE_AND_SWAP = true,
        .HAVE_INLINE_ASM = true,
        .HAVE_SYMVER = true,
        .HAVE_X86ASM = t.cpu.arch.isX86(),
        .HAVE_BIGENDIAN = t.cpu.arch.endian() == .big,
        .HAVE_FAST_UNALIGNED = true, // Simplified
        .HAVE_ARPA_INET_H = true,
        .HAVE_ASM_TYPES_H = true,
        .HAVE_CDIO_PARANOIA_H = false,
        .HAVE_CDIO_PARANOIA_PARANOIA_H = false,
        .HAVE_CUDA_H = false,
        .HAVE_DISPATCH_DISPATCH_H = false,
        .HAVE_DEV_BKTR_IOCTL_BT848_H = false,
        .HAVE_DEV_BKTR_IOCTL_METEOR_H = false,
        .HAVE_DEV_IC_BT8XX_H = false,
        .HAVE_DEV_VIDEO_BKTR_IOCTL_BT848_H = false,
        .HAVE_DEV_VIDEO_METEOR_IOCTL_METEOR_H = false,
        .HAVE_DIRECT_H = false,
        .HAVE_DIRENT_H = true,
        .HAVE_DXGIDEBUG_H = false,
        .HAVE_DXVA_H = false,
        .HAVE_ES2_GL_H = false,
        .HAVE_GSM_H = false,
        .HAVE_IO_H = false,
        .HAVE_LINUX_DMA_BUF_H = t.os.tag == .linux,
        .HAVE_LINUX_PERF_EVENT_H = t.os.tag == .linux,
        .HAVE_MACHINE_IOCTL_BT848_H = false,
        .HAVE_MACHINE_IOCTL_METEOR_H = false,
        .HAVE_MALLOC_H = t.os.tag == .linux,
        .HAVE_OPENCV2_CORE_CORE_C_H = false,
        .HAVE_OPENGL_GL3_H = false,
        .HAVE_POLL_H = true,
        .HAVE_PTHREAD_NP_H = t.os.tag == .freebsd or t.os.tag == .netbsd or t.os.tag == .dragonfly,
        .HAVE_SYS_PARAM_H = true,
        .HAVE_SYS_RESOURCE_H = true,
        .HAVE_SYS_SELECT_H = true,
        .HAVE_SYS_SOUNDCARD_H = t.os.tag == .linux,
        .HAVE_SYS_TIME_H = true,
        .HAVE_SYS_UN_H = true,
        .HAVE_SYS_VIDEOIO_H = false,
        .HAVE_TERMIOS_H = true,
        .HAVE_UDPLITE_H = false,
        .HAVE_UNISTD_H = true,
        .HAVE_VALGRIND_VALGRIND_H = false,
        .HAVE_WINDOWS_H = t.os.tag == .windows,
        .HAVE_WINSOCK2_H = t.os.tag == .windows,
        .HAVE_INTRINSICS_NEON = (t.cpu.arch.isArm() and std.Target.arm.featureSetHas(t.cpu.features, .neon)) or (t.cpu.arch.isAARCH64() and std.Target.aarch64.featureSetHas(t.cpu.features, .neon)),
        .HAVE_ATANF = true,
        .HAVE_ATAN2F = true,
        .HAVE_CBRT = true,
        .HAVE_CBRTF = true,
        .HAVE_COPYSIGN = true,
        .HAVE_COSF = true,
        .HAVE_ERF = true,
        .HAVE_EXP2 = true,
        .HAVE_EXP2F = true,
        .HAVE_EXPF = true,
        .HAVE_HYPOT = true,
        .HAVE_ISFINITE = true,
        .HAVE_ISINF = true,
        .HAVE_ISNAN = true,
        .HAVE_LDEXPF = true,
        .HAVE_LLRINT = true,
        .HAVE_LLRINTF = true,
        .HAVE_LOG2 = true,
        .HAVE_LOG2F = true,
        .HAVE_LOG10F = true,
        .HAVE_LRINT = true,
        .HAVE_LRINTF = true,
        .HAVE_POWF = true,
        .HAVE_RINT = true,
        .HAVE_ROUND = true,
        .HAVE_ROUNDF = true,
        .HAVE_SINF = true,
        .HAVE_TRUNC = true,
        .HAVE_TRUNCF = true,
        .HAVE_DOS_PATHS = false,
        .HAVE_LIBC_MSVCRT = false,
        .HAVE_MMAL_PARAMETER_VIDEO_MAX_NUM_CALLBACKS = false,
        .HAVE_SECTION_DATA_REL_RO = t.os.tag == .linux,
        .HAVE_THREADS = true,
        .HAVE_UWP = false,
        .HAVE_WINRT = false,
        .HAVE_ACCESS = true,
        .HAVE_ALIGNED_MALLOC = false,
        .HAVE_ARC4RANDOM_BUF = false,
        .HAVE_CLOCK_GETTIME = true,
        .HAVE_CLOSESOCKET = false,
        .HAVE_COMMANDLINETOARGVW = false,
        .HAVE_FCNTL = true,
        .HAVE_GETADDRINFO = true,
        .HAVE_GETAUXVAL = (t.cpu.arch.isAARCH64() or t.cpu.arch.isArm() or t.cpu.arch == .loongarch32 or t.cpu.arch == .loongarch64 or t.cpu.arch == .powerpc64le or t.cpu.arch.isRISCV()) and t.os.tag == .linux,
        .HAVE_GETHRTIME = false,
        .HAVE_GETOPT = true,
        .HAVE_GETMODULEHANDLE = false,
        .HAVE_GETPROCESSAFFINITYMASK = false,
        .HAVE_GETPROCESSMEMORYINFO = false,
        .HAVE_GETPROCESSTIMES = false,
        .HAVE_GETRUSAGE = true,
        .HAVE_GETSTDHANDLE = false,
        .HAVE_GETSYSTEMTIMEASFILETIME = false,
        .HAVE_GETTIMEOFDAY = true,
        .HAVE_GLOB = true,
        .HAVE_GLXGETPROCADDRESS = false,
        .HAVE_GMTIME_R = true,
        .HAVE_INET_ATON = true,
        .HAVE_ISATTY = true,
        .HAVE_KBHIT = false,
        .HAVE_LOCALTIME_R = true,
        .HAVE_LSTAT = true,
        .HAVE_LZO1X_999_COMPRESS = false,
        .HAVE_MACH_ABSOLUTE_TIME = false,
        .HAVE_MAPVIEWOFFILE = false,
        .HAVE_MEMALIGN = true,
        .HAVE_MKSTEMP = true,
        .HAVE_MMAP = true,
        .HAVE_MPROTECT = true,
        .HAVE_NANOSLEEP = true,
        .HAVE_PEEKNAMEDPIPE = false,
        .HAVE_POSIX_MEMALIGN = true,
        .HAVE_PRCTL = true,
        .HAVE_PTHREAD_CANCEL = true,
        .HAVE_PTHREAD_SET_NAME_NP = false,
        .HAVE_PTHREAD_SETNAME_NP = false,
        .HAVE_SCHED_GETAFFINITY = true,
        .HAVE_SECITEMIMPORT = false,
        .HAVE_SETCONSOLETEXTATTRIBUTE = false,
        .HAVE_SETCONSOLECTRLHANDLER = false,
        .HAVE_SETDLLDIRECTORY = false,
        .HAVE_SETMODE = false,
        .HAVE_SETRLIMIT = true,
        .HAVE_SLEEP = false,
        .HAVE_STRERROR_R = true,
        .HAVE_SYSCONF = true,
        .HAVE_SYSCTL = false,
        .HAVE_SYSCTLBYNAME = false,
        .HAVE_USLEEP = true,
        .HAVE_UTGETOSTYPEFROMSTRING = false,
        .HAVE_VIRTUALALLOC = false,
        .HAVE_WGLGETPROCADDRESS = false,
        .HAVE_BCRYPT = false,
        .HAVE_VAAPI_DRM = false,
        .HAVE_VAAPI_X11 = false,
        .HAVE_VAAPI_WIN32 = false,
        .HAVE_VDPAU_X11 = false,
        .HAVE_PTHREADS = true,
        .HAVE_OS2THREADS = false,
        .HAVE_W32THREADS = false,
        .HAVE_AS_ARCH_DIRECTIVE = false,
        .HAVE_AS_ARCHEXT_DOTPROD_DIRECTIVE = false,
        .HAVE_AS_ARCHEXT_I8MM_DIRECTIVE = false,
        .HAVE_AS_DN_DIRECTIVE = false,
        .HAVE_AS_FPU_DIRECTIVE = false,
        .HAVE_AS_FUNC = false,
        .HAVE_AS_OBJECT_ARCH = false,
        .HAVE_ASM_MOD_Q = false,
        .HAVE_BLOCKS_EXTENSION = false,
        .HAVE_EBP_AVAILABLE = true,
        .HAVE_EBX_AVAILABLE = true,
        .HAVE_GNU_AS = false,
        .HAVE_GNU_WINDRES = false,
        .HAVE_IBM_ASM = false,
        .HAVE_INLINE_ASM_DIRECT_SYMBOL_REFS = true,
        .HAVE_INLINE_ASM_LABELS = true,
        .HAVE_INLINE_ASM_NONLOCAL_LABELS = true,
        .HAVE_PRAGMA_DEPRECATED = true,
        .HAVE_RSYNC_CONTIMEOUT = true,
        .HAVE_SYMVER_ASM_LABEL = false,
        .HAVE_SYMVER_GNU_ASM = true,
        .HAVE_VFP_ARGS = false,
        .HAVE_XFORM_ASM = false,
        .HAVE_XMM_CLOBBERS = true,
        .HAVE_DPI_AWARENESS_CONTEXT = false,
        .HAVE_IDXGIOUTPUT5 = false,
        .HAVE_KCMVIDEOCODECTYPE_HEVC = false,
        .HAVE_KCMVIDEOCODECTYPE_HEVCWITHALPHA = false,
        .HAVE_KCMVIDEOCODECTYPE_VP9 = false,
        .HAVE_KCVPIXELFORMATTYPE_420YPCBCR10BIPLANARVIDEORANGE = false,
        .HAVE_KCVPIXELFORMATTYPE_422YPCBCR8BIPLANARVIDEORANGE = false,
        .HAVE_KCVPIXELFORMATTYPE_422YPCBCR10BIPLANARVIDEORANGE = false,
        .HAVE_KCVPIXELFORMATTYPE_422YPCBCR16BIPLANARVIDEORANGE = false,
        .HAVE_KCVPIXELFORMATTYPE_444YPCBCR8BIPLANARVIDEORANGE = false,
        .HAVE_KCVPIXELFORMATTYPE_444YPCBCR10BIPLANARVIDEORANGE = false,
        .HAVE_KCVPIXELFORMATTYPE_444YPCBCR16BIPLANARVIDEORANGE = false,
        .HAVE_KCVIMAGEBUFFERTRANSFERFUNCTION_SMPTE_ST_2084_PQ = false,
        .HAVE_KCVIMAGEBUFFERTRANSFERFUNCTION_ITU_R_2100_HLG = false,
        .HAVE_KCVIMAGEBUFFERTRANSFERFUNCTION_LINEAR = false,
        .HAVE_KCVIMAGEBUFFERYCBCRMATRIX_ITU_R_2020 = false,
        .HAVE_KCVIMAGEBUFFERCOLORPRIMARIES_ITU_R_2020 = false,
        .HAVE_KCVIMAGEBUFFERTRANSFERFUNCTION_ITU_R_2020 = false,
        .HAVE_KCVIMAGEBUFFERTRANSFERFUNCTION_SMPTE_ST_428_1 = false,
        .HAVE_SOCKLEN_T = true,
        .HAVE_STRUCT_ADDRINFO = true,
        .HAVE_STRUCT_GROUP_SOURCE_REQ = true,
        .HAVE_STRUCT_IP_MREQ_SOURCE = true,
        .HAVE_STRUCT_IPV6_MREQ = true,
        .HAVE_STRUCT_MSGHDR_MSG_FLAGS = true,
        .HAVE_STRUCT_POLLFD = true,
        .HAVE_STRUCT_RUSAGE_RU_MAXRSS = true,
        .HAVE_STRUCT_SCTP_EVENT_SUBSCRIBE = false,
        .HAVE_STRUCT_SOCKADDR_IN6 = true,
        .HAVE_STRUCT_SOCKADDR_SA_LEN = false,
        .HAVE_STRUCT_SOCKADDR_STORAGE = true,
        .HAVE_STRUCT_STAT_ST_MTIM_TV_NSEC = t.os.tag == .linux,
        .HAVE_STRUCT_V4L2_FRMIVALENUM_DISCRETE = t.os.tag == .linux,
        .HAVE_GZIP = true,
        .HAVE_LIBDRM_GETFB2 = false,
        .HAVE_MAKEINFO = true,
        .HAVE_MAKEINFO_HTML = true,
        .HAVE_OPENCL_D3D11 = false,
        .HAVE_OPENCL_DRM_ARM = false,
        .HAVE_OPENCL_DRM_BEIGNET = false,
        .HAVE_OPENCL_DXVA2 = false,
        .HAVE_OPENCL_VAAPI_BEIGNET = false,
        .HAVE_OPENCL_VAAPI_INTEL_MEDIA = false,
        .HAVE_OPENCL_VIDEOTOOLBOX = false,
        .HAVE_PERL = false,
        .HAVE_POD2MAN = false,
        .HAVE_TEXI2HTML = false,
        .HAVE_XMLLINT = false,
        .HAVE_ZLIB_GZIP = true,
        .HAVE_OPENVINO2 = false,
        .CONFIG_DOC = false,
        .CONFIG_HTMLPAGES = false,
        .CONFIG_MANPAGES = false,
        .CONFIG_PODPAGES = false,
        .CONFIG_TXTPAGES = false,

        .CONFIG_AVIO_HTTP_SERVE_FILES_EXAMPLE = false,
        .CONFIG_AVIO_LIST_DIR_EXAMPLE = false,
        .CONFIG_AVIO_READ_CALLBACK_EXAMPLE = false,
        .CONFIG_DECODE_AUDIO_EXAMPLE = false,
        .CONFIG_DECODE_FILTER_AUDIO_EXAMPLE = false,
        .CONFIG_DECODE_FILTER_VIDEO_EXAMPLE = false,
        .CONFIG_DECODE_VIDEO_EXAMPLE = false,
        .CONFIG_DEMUX_DECODE_EXAMPLE = false,
        .CONFIG_ENCODE_AUDIO_EXAMPLE = false,
        .CONFIG_ENCODE_VIDEO_EXAMPLE = false,
        .CONFIG_EXTRACT_MVS_EXAMPLE = false,
        .CONFIG_FILTER_AUDIO_EXAMPLE = false,
        .CONFIG_HW_DECODE_EXAMPLE = false,
        .CONFIG_MUX_EXAMPLE = false,
        .CONFIG_QSV_DECODE_EXAMPLE = false,
        .CONFIG_REMUX_EXAMPLE = false,
        .CONFIG_RESAMPLE_AUDIO_EXAMPLE = false,
        .CONFIG_SCALE_VIDEO_EXAMPLE = false,
        .CONFIG_SHOW_METADATA_EXAMPLE = false,
        .CONFIG_TRANSCODE_AAC_EXAMPLE = false,
        .CONFIG_TRANSCODE_EXAMPLE = false,
        .CONFIG_VAAPI_ENCODE_EXAMPLE = false,
        .CONFIG_VAAPI_TRANSCODE_EXAMPLE = false,
        .CONFIG_QSV_TRANSCODE_EXAMPLE = false,

        .CONFIG_AVISYNTH = false,
        .CONFIG_FREI0R = false,
        .CONFIG_LIBCDIO = false,
        .CONFIG_LIBDAVS2 = false,
        .CONFIG_LIBDVDNAV = false,
        .CONFIG_LIBDVDREAD = false,
        .CONFIG_LIBRUBBERBAND = false,
        .CONFIG_LIBVIDSTAB = false,
        .CONFIG_LIBX264 = false,
        .CONFIG_LIBX265 = false,
        .CONFIG_LIBXAVS = false,
        .CONFIG_LIBXAVS2 = false,
        .CONFIG_LIBXVID = false,
        .CONFIG_DECKLINK = false,
        .CONFIG_LIBFDK_AAC = false,
        .CONFIG_GMP = false,
        .CONFIG_LIBARIBB24 = false,
        .CONFIG_LIBLENSFUN = false,
        .CONFIG_LIBOPENCORE_AMRNB = false,
        .CONFIG_LIBOPENCORE_AMRWB = false,
        .CONFIG_LIBVO_AMRWBENC = false,
        .CONFIG_MBEDTLS = false,
        .CONFIG_RKMPP = false,
        .CONFIG_LIBSMBCLIENT = false,
        .CONFIG_CHROMAPRINT = false,
        .CONFIG_GCRYPT = false,
        .CONFIG_GNUTLS = false,
        .CONFIG_JNI = false,
        .CONFIG_LADSPA = false,
        .CONFIG_LCMS2 = false,
        .CONFIG_LIBAOM = false,
        .CONFIG_LIBARIBCAPTION = false,
        .CONFIG_LIBASS = false,
        .CONFIG_LIBBLURAY = false,
        .CONFIG_LIBBS2B = false,
        .CONFIG_LIBCACA = false,
        .CONFIG_LIBCELT = false,
        .CONFIG_LIBCODEC2 = false,
        .CONFIG_LIBDAV1D = false,
        .CONFIG_LIBDC1394 = false,
        .CONFIG_LIBFLITE = false,
        .CONFIG_LIBFONTCONFIG = false,
        .CONFIG_LIBFREETYPE = false,
        .CONFIG_LIBFRIBIDI = false,
        .CONFIG_LIBHARFBUZZ = false,
        .CONFIG_LIBGLSLANG = false,
        .CONFIG_LIBGME = false,
        .CONFIG_LIBGSM = false,
        .CONFIG_LIBIEC61883 = false,
        .CONFIG_LIBILBC = false,
        .CONFIG_LIBJACK = false,
        .CONFIG_LIBJXL = false,
        .CONFIG_LIBKLVANC = false,
        .CONFIG_LIBKVAZAAR = false,
        .CONFIG_LIBMODPLUG = false,
        .CONFIG_LIBMP3LAME = true,
        .CONFIG_LIBMYSOFA = false,
        .CONFIG_LIBOPENCV = false,
        .CONFIG_LIBOPENH264 = false,
        .CONFIG_LIBOPENJPEG = false,
        .CONFIG_LIBOPENMPT = false,
        .CONFIG_LIBOPENVINO = false,
        .CONFIG_LIBOPUS = false,
        .CONFIG_LIBPLACEBO = false,
        .CONFIG_LIBPULSE = false,
        .CONFIG_LIBQRENCODE = false,
        .CONFIG_LIBQUIRC = false,
        .CONFIG_LIBRABBITMQ = false,
        .CONFIG_LIBRAV1E = false,
        .CONFIG_LIBRIST = false,
        .CONFIG_LIBRSVG = false,
        .CONFIG_LIBRTMP = false,
        .CONFIG_LIBSHADERC = false,
        .CONFIG_LIBSHINE = false,
        .CONFIG_LIBSNAPPY = false,
        .CONFIG_LIBSOXR = false,
        .CONFIG_LIBSPEEX = false,
        .CONFIG_LIBSRT = false,
        .CONFIG_LIBSSH = false,
        .CONFIG_LIBSVTAV1 = false,
        .CONFIG_LIBTENSORFLOW = false,
        .CONFIG_LIBTESSERACT = false,
        .CONFIG_LIBTHEORA = false,
        .CONFIG_LIBTORCH = false,
        .CONFIG_LIBTWOLAME = false,
        .CONFIG_LIBUAVS3D = false,
        .CONFIG_LIBV4L2 = false,
        .CONFIG_LIBVMAF = false,
        .CONFIG_LIBVORBIS = true,
        .CONFIG_LIBVPX = false,
        .CONFIG_LIBWEBP = false,
        .CONFIG_LIBXEVD = false,
        .CONFIG_LIBXEVE = false,
        .CONFIG_LIBXML2 = false,
        .CONFIG_LIBZIMG = false,
        .CONFIG_LIBZMQ = false,
        .CONFIG_LIBZVBI = false,
        .CONFIG_LV2 = false,
        .CONFIG_MEDIACODEC = false,
        .CONFIG_OPENAL = false,
        .CONFIG_OPENGL = false,
        .CONFIG_OPENSSL = false,
        .CONFIG_POCKETSPHINX = false,
        .CONFIG_VAPOURSYNTH = false,
        .CONFIG_ALSA = false,
        .CONFIG_APPKIT = false,
        .CONFIG_AVFOUNDATION = false,
        .CONFIG_BZLIB = false,
        .CONFIG_COREIMAGE = false,
        .CONFIG_ICONV = false,
        .CONFIG_LIBXCB = false,
        .CONFIG_LIBXCB_SHM = false,
        .CONFIG_LIBXCB_SHAPE = false,
        .CONFIG_LIBXCB_XFIXES = false,
        .CONFIG_LZMA = false,
        .CONFIG_MEDIAFOUNDATION = false,
        .CONFIG_METAL = false,
        .CONFIG_SCHANNEL = false,
        .CONFIG_SDL2 = false,
        .CONFIG_SECURETRANSPORT = false,
        .CONFIG_SNDIO = false,
        .CONFIG_XLIB = false,
        .CONFIG_ZLIB = true,
        .CONFIG_CUDA_NVCC = false,
        .CONFIG_CUDA_SDK = false,
        .CONFIG_LIBNPP = false,
        .CONFIG_LIBMFX = false,
        .CONFIG_LIBVPL = false,
        .CONFIG_MMAL = false,
        .CONFIG_OMX = false,
        .CONFIG_OPENCL = false,
        .CONFIG_AMF = false,
        .CONFIG_AUDIOTOOLBOX = false,
        .CONFIG_CUDA = false,
        .CONFIG_CUDA_LLVM = true,
        .CONFIG_CUVID = false,
        .CONFIG_D3D11VA = false,
        .CONFIG_D3D12VA = false,
        .CONFIG_DXVA2 = false,
        .CONFIG_FFNVCODEC = false,
        .CONFIG_LIBDRM = false,
        .CONFIG_NVDEC = false,
        .CONFIG_NVENC = false,
        .CONFIG_VAAPI = false,
        .CONFIG_VDPAU = false,
        .CONFIG_VIDEOTOOLBOX = false,
        .CONFIG_VULKAN = false,
        .CONFIG_V4L2_M2M = t.os.tag == .linux,
        .CONFIG_FTRAPV = false,
        .CONFIG_GRAY = false,
        .CONFIG_HARDCODED_TABLES = false,
        .CONFIG_OMX_RPI = false,
        .CONFIG_RUNTIME_CPUDETECT = !target.query.isNativeCpu(),
        .CONFIG_SAFE_BITSTREAM_READER = true,
        .CONFIG_SHARED = false,
        .CONFIG_SMALL = optimize == .ReleaseSmall,
        .CONFIG_STATIC = true,
        .CONFIG_SWSCALE_ALPHA = true,
        .CONFIG_GPL = false,
        .CONFIG_NONFREE = false,
        .CONFIG_VERSION3 = false,
        .CONFIG_AVDEVICE = true,
        .CONFIG_AVFILTER = true,
        .CONFIG_SWSCALE = true,
        .CONFIG_POSTPROC = false,
        .CONFIG_AVFORMAT = true,
        .CONFIG_AVCODEC = true,
        .CONFIG_SWRESAMPLE = true,
        .CONFIG_AVUTIL = true,
        .CONFIG_FFPLAY = false,
        .CONFIG_FFPROBE = false,
        .CONFIG_FFMPEG = false,
        .CONFIG_DWT = true,
        .CONFIG_ERROR_RESILIENCE = true,
        .CONFIG_FAAN = true,
        .CONFIG_FAST_UNALIGNED = true,
        .CONFIG_LSP = true,
        .CONFIG_PIXELUTILS = true,
        .CONFIG_NETWORK = true,
        .CONFIG_AUTODETECT = false,
        .CONFIG_FONTCONFIG = false,
        .CONFIG_LARGE_TESTS = true,
        .CONFIG_LINUX_PERF = false,
        .CONFIG_MACOS_KPERF = false,
        .CONFIG_MEMORY_POISONING = false,
        .CONFIG_NEON_CLOBBER_TEST = false,
        .CONFIG_OSSFUZZ = false,
        .CONFIG_PIC = false,
        .CONFIG_PTX_COMPRESSION = true,
        .CONFIG_THUMB = false,
        .CONFIG_VALGRIND_BACKTRACE = false,
        .CONFIG_XMM_CLOBBER_TEST = false,
        .CONFIG_BSFS = true,
        .CONFIG_DECODERS = true,
        .CONFIG_ENCODERS = true,
        .CONFIG_HWACCELS = false,
        .CONFIG_PARSERS = true,
        .CONFIG_INDEVS = true,
        .CONFIG_OUTDEVS = true,
        .CONFIG_FILTERS = true,
        .CONFIG_DEMUXERS = true,
        .CONFIG_MUXERS = true,
        .CONFIG_PROTOCOLS = true,
        .CONFIG_AANDCTTABLES = true,
        .CONFIG_AC3DSP = true,
        .CONFIG_ADTS_HEADER = true,
        .CONFIG_ATSC_A53 = true,
        .CONFIG_AUDIO_FRAME_QUEUE = true,
        .CONFIG_AUDIODSP = true,
        .CONFIG_BLOCKDSP = true,
        .CONFIG_BSWAPDSP = true,
        .CONFIG_CABAC = true,
        .CONFIG_CBS = true,
        .CONFIG_CBS_AV1 = true,
        .CONFIG_CBS_H264 = true,
        .CONFIG_CBS_H265 = true,
        .CONFIG_CBS_H266 = true,
        .CONFIG_CBS_JPEG = false,
        .CONFIG_CBS_MPEG2 = true,
        .CONFIG_CBS_VP8 = true,
        .CONFIG_CBS_VP9 = true,
        .CONFIG_DEFLATE_WRAPPER = true,
        .CONFIG_DIRAC_PARSE = true,
        .CONFIG_DNN = true,
        .CONFIG_DOVI_RPU = true,
        .CONFIG_DVPROFILE = true,
        .CONFIG_EVCPARSE = true,
        .CONFIG_EXIF = true,
        .CONFIG_FAANDCT = true,
        .CONFIG_FAANIDCT = true,
        .CONFIG_FDCTDSP = true,
        .CONFIG_FMTCONVERT = true,
        .CONFIG_FRAME_THREAD_ENCODER = true,
        .CONFIG_G722DSP = true,
        .CONFIG_GOLOMB = true,
        .CONFIG_GPLV3 = false,
        .CONFIG_H263DSP = true,
        .CONFIG_H264CHROMA = true,
        .CONFIG_H264DSP = true,
        .CONFIG_H264PARSE = true,
        .CONFIG_H264PRED = true,
        .CONFIG_H264QPEL = true,
        .CONFIG_H264_SEI = true,
        .CONFIG_HEVCPARSE = true,
        .CONFIG_HEVC_SEI = true,
        .CONFIG_HPELDSP = true,
        .CONFIG_HUFFMAN = true,
        .CONFIG_HUFFYUVDSP = true,
        .CONFIG_HUFFYUVENCDSP = true,
        .CONFIG_IAMFDEC = true,
        .CONFIG_IAMFENC = true,
        .CONFIG_IDCTDSP = true,
        .CONFIG_IIRFILTER = true,
        .CONFIG_INFLATE_WRAPPER = true,
        .CONFIG_INTRAX8 = true,
        .CONFIG_ISO_MEDIA = true,
        .CONFIG_IVIDSP = true,
        .CONFIG_JPEGTABLES = true,
        .CONFIG_LGPLV3 = false,
        .CONFIG_LIBX262 = false,
        .CONFIG_LIBX264_HDR10 = false,
        .CONFIG_LLAUDDSP = true,
        .CONFIG_LLVIDDSP = true,
        .CONFIG_LLVIDENCDSP = true,
        .CONFIG_LPC = true,
        .CONFIG_LZF = true,
        .CONFIG_ME_CMP = true,
        .CONFIG_MPEG_ER = true,
        .CONFIG_MPEGAUDIO = true,
        .CONFIG_MPEGAUDIODSP = true,
        .CONFIG_MPEGAUDIOHEADER = true,
        .CONFIG_MPEG4AUDIO = true,
        .CONFIG_MPEGVIDEO = true,
        .CONFIG_MPEGVIDEODEC = true,
        .CONFIG_MPEGVIDEOENC = true,
        .CONFIG_MSMPEG4DEC = true,
        .CONFIG_MSMPEG4ENC = true,
        .CONFIG_MSS34DSP = true,
        .CONFIG_PIXBLOCKDSP = true,
        .CONFIG_QPELDSP = true,
        .CONFIG_QSV = false,
        .CONFIG_QSVDEC = false,
        .CONFIG_QSVENC = false,
        .CONFIG_QSVVPP = false,
        .CONFIG_RANGECODER = true,
        .CONFIG_RIFFDEC = true,
        .CONFIG_RIFFENC = true,
        .CONFIG_RTPDEC = true,
        .CONFIG_RTPENC_CHAIN = true,
        .CONFIG_RV34DSP = true,
        .CONFIG_SCENE_SAD = true,
        .CONFIG_SINEWIN = true,
        .CONFIG_SNAPPY = true,
        .CONFIG_SRTP = true,
        .CONFIG_STARTCODE = true,
        .CONFIG_TEXTUREDSP = true,
        .CONFIG_TEXTUREDSPENC = true,
        .CONFIG_TPELDSP = true,
        .CONFIG_VAAPI_1 = false,
        .CONFIG_VAAPI_ENCODE = false,
        .CONFIG_VC1DSP = true,
        .CONFIG_VIDEODSP = true,
        .CONFIG_VP3DSP = true,
        .CONFIG_VP56DSP = true,
        .CONFIG_VP8DSP = true,
        .CONFIG_WMA_FREQS = true,
        .CONFIG_WMV2DSP = true,
    };

    // Library
    const lib = b.addLibrary(.{
        .name = "checkasm",
        .linkage = .static,
        .root_module = b.createModule(.{
            .target = target,
            .optimize = optimize,
        }),
    });

    // C flags
    var cflags = std.ArrayList([]const u8).initCapacity(b.allocator, 0) catch @panic("OOM");
    defer cflags.deinit(b.allocator);

    cflags.appendSlice(b.allocator, &.{
        "-std=c11",
        "-fvisibility=hidden",
    }) catch @panic("OOM");

    if (t.os.tag == .linux) {
        cflags.append(b.allocator, "-D_GNU_SOURCE") catch @panic("OOM");
    }

    // MSVC specific
    if (t.abi == .msvc) {
        cflags.appendSlice(b.allocator, &.{
            "-wd4028", // parameter different from declaration
            "-wd4244", // conversion from 'double' to 'uint64_t', possible loss of data
        }) catch @panic("OOM");
    }

    // Include paths
    lib.addIncludePath(b.path("."));
    lib.addIncludePath(b.path("include"));
    lib.addIncludePath(b.path("src"));
    lib.addIncludePath(b.path(b.cache_root.path.?));

    // Config header
    const config_h = b.addConfigHeader(.{
        .style = .blank,
        .include_path = "config.h",
    }, .{
        .PREFIX = t.cpu.arch.isX86() and t.os.tag == .windows, // Assuming underscore prefix for x86 Windows
        .ARCH_AARCH64 = t.cpu.arch.isAARCH64(),
        .ARCH_ARM = t.cpu.arch.isArm() and !t.cpu.arch.isAARCH64(),
        .ARCH_X86 = t.cpu.arch.isX86(),
        .ARCH_X86_64 = t.cpu.arch == .x86_64,
        .ARCH_X86_32 = t.cpu.arch == .x86,
        .ARCH_PPC64LE = t.cpu.arch == .powerpc64le,
        .ARCH_RISCV = t.cpu.arch.isRISCV(),
        .ARCH_RV32 = t.cpu.arch == .riscv32,
        .ARCH_RV64 = t.cpu.arch == .riscv64,
        .ARCH_LOONGARCH = t.cpu.arch == .loongarch32 or t.cpu.arch == .loongarch64,
        .ARCH_LOONGARCH32 = t.cpu.arch == .loongarch32,
        .ARCH_LOONGARCH64 = t.cpu.arch == .loongarch64,
        .HAVE_UNISTD_H = true, // Assume available
        .HAVE_PTHREAD_NP_H = t.os.tag == .freebsd or t.os.tag == .netbsd or t.os.tag == .dragonfly,
        .HAVE_PTHREAD_SETAFFINITY_NP = true, // Assume available on supported platforms
        .HAVE_GETAUXVAL = (t.cpu.arch.isAARCH64() or t.cpu.arch.isArm() or t.cpu.arch == .loongarch32 or t.cpu.arch == .loongarch64 or t.cpu.arch == .powerpc64le or t.cpu.arch.isRISCV()) and t.os.tag == .linux,
        .HAVE_ELF_AUX_INFO = (t.cpu.arch.isAARCH64() or t.cpu.arch.isArm() or t.cpu.arch == .loongarch32 or t.cpu.arch == .loongarch64 or t.cpu.arch == .powerpc64le or t.cpu.arch.isRISCV()) and t.os.tag == .freebsd,
        .HAVE_LINUX_PERF = t.os.tag == .linux,
        .HAVE_MACOS_KPERF = t.os.tag == .macos and t.cpu.arch.isAARCH64(),
        .PIC = t.cpu.arch.isX86(),
        .FORCE_VEX_ENCODING = false, // Not sure, set to false
    });
    lib.addConfigHeader(config_h);

    // Common sources
    var sources = std.ArrayList([]const u8).initCapacity(b.allocator, 0) catch @panic("OOM");
    defer sources.deinit(b.allocator);

    sources.appendSlice(b.allocator, &.{
        "src/checkasm.c",
        "src/cpu.c",
        "src/perf.c",
        "src/signal.c",
        "src/stats.c",
        "src/utils.c",
    }) catch @panic("OOM");

    // Conditional sources
    if (t.os.tag == .linux) {
        sources.append(b.allocator, "src/perf/linux.c") catch @panic("OOM");
    }
    if (t.os.tag == .macos and t.cpu.arch.isAARCH64()) {
        sources.append(b.allocator, "src/perf/macos_kperf.c") catch @panic("OOM");
    }

    // Assembly sources
    if (t.cpu.arch.isAARCH64()) {
        sources.append(b.allocator, "src/arm/checkasm_64.S") catch @panic("OOM");
    } else if (t.cpu.arch.isArm()) {
        sources.append(b.allocator, "src/arm/checkasm_32.S") catch @panic("OOM");
    } else if (t.cpu.arch == .riscv64) {
        sources.append(b.allocator, "src/riscv/checkasm_64.S") catch @panic("OOM");
    } else if (t.cpu.arch == .loongarch32 or t.cpu.arch == .loongarch64) {
        sources.append(b.allocator, "src/loongarch/checkasm.S") catch @panic("OOM");
    } else if (t.cpu.arch.isX86()) {
        const nasm_exe = b.findProgram(&.{"nasm"}, &.{}) catch @panic("nasm not found");

        const config_asm = b.addConfigHeader(.{
            .style = .nasm,
            .include_path = "checkasm_config.asm",
        }, common_config);

        const checkasm_run = b.addSystemCommand(&.{ nasm_exe, "-f", if (t.os.tag == .windows) "win64" else "elf64", "-g", "-F", "dwarf", "-I.", "-Isrc", "--include" });
        checkasm_run.addFileArg(config_asm.getOutput());
        checkasm_run.addArgs(&.{"-o"});
        const checkasm_obj = checkasm_run.addOutputFileArg("checkasm.o");
        checkasm_run.addFileArg(b.path("src/x86/checkasm.asm"));

        lib.addObjectFile(checkasm_obj);

        sources.append(b.allocator, "src/x86/cpu.c") catch @panic("OOM");
    }

    lib.addCSourceFiles(.{
        .files = sources.items,
        .flags = cflags.items,
    });

    lib.linkLibC();

    // Install headers
    lib.installHeader(b.path("include/checkasm/attributes.h"), "checkasm/attributes.h");
    lib.installHeader(b.path("include/checkasm/checkasm.h"), "checkasm/checkasm.h");
    lib.installHeader(b.path("include/checkasm/test.h"), "checkasm/test.h");
    lib.installHeader(b.path("include/checkasm/utils.h"), "checkasm/utils.h");

    // Platform header
    var platform_header: []const u8 = undefined;
    if (t.cpu.arch == .x86_64) {
        platform_header = "include/checkasm/platform/x86_64.h";
    } else if (t.cpu.arch == .x86) {
        platform_header = "include/checkasm/platform/x86_32.h";
    } else if (t.cpu.arch.isArm() and !t.cpu.arch.isAARCH64()) {
        platform_header = "include/checkasm/platform/arm.h";
    } else if (t.cpu.arch.isAARCH64()) {
        platform_header = "include/checkasm/platform/aarch64.h";
    } else if (t.cpu.arch == .powerpc64le) {
        platform_header = "include/checkasm/platform/ppc64le.h";
    } else if (t.cpu.arch.isRISCV()) {
        platform_header = "include/checkasm/platform/riscv.h";
    } else if (t.cpu.arch == .loongarch32 or t.cpu.arch == .loongarch64) {
        platform_header = "include/checkasm/platform/loongarch.h";
    } else {
        platform_header = "include/checkasm/platform/generic.h";
    }
    const platform_rel = platform_header[("include/checkasm/".len)..];
    const platform_content = std.fmt.allocPrint(b.allocator, "#include \"checkasm/{s}\"\n", .{platform_rel}) catch @panic("OOM");

    // Perf header
    var perf_header: []const u8 = undefined;
    if (t.cpu.arch.isX86()) {
        perf_header = "include/checkasm/perf/x86.h";
    } else if (t.cpu.arch.isAARCH64()) {
        perf_header = "include/checkasm/perf/aarch64.h";
    } else if (t.cpu.arch.isArm()) {
        perf_header = "include/checkasm/perf/arm.h";
    } else if (t.cpu.arch == .powerpc64le) {
        perf_header = "include/checkasm/perf/ppc64le.h";
    } else if (t.cpu.arch == .loongarch64) {
        perf_header = "include/checkasm/perf/loongarch64.h";
    } else if (t.cpu.arch == .loongarch32) {
        perf_header = "include/checkasm/perf/loongarch32.h";
    } else {
        perf_header = "include/checkasm/perf/dummy.h";
    }
    const perf_rel = perf_header[("include/checkasm/".len)..];
    const perf_content = std.fmt.allocPrint(b.allocator, "#include \"checkasm/{s}\"\n", .{perf_rel}) catch @panic("OOM");

    // Longjmp header
    var longjmp_header: []const u8 = undefined;
    if (t.os.tag == .windows) {
        if (t.cpu.arch == .x86) {
            longjmp_header = "include/checkasm/longjmp/win32.h";
        } else {
            longjmp_header = "include/checkasm/longjmp/win64.h";
        }
    } else {
        longjmp_header = "include/checkasm/longjmp/posix.h";
    }
    const longjmp_rel = longjmp_header[("include/checkasm/".len)..];
    const longjmp_content = std.fmt.allocPrint(b.allocator, "#include \"checkasm/{s}\"\n", .{longjmp_rel}) catch @panic("OOM");

    // Generate all three headers in a single WriteFileStep
    const generated_headers = b.addWriteFiles();
    _ = generated_headers.add("checkasm/platform.h", platform_content);
    _ = generated_headers.add("checkasm/perf.h", perf_content);
    _ = generated_headers.add("checkasm/longjmp.h", longjmp_content);

    lib.addIncludePath(generated_headers.getDirectory());
    lib.installHeader(b.path(platform_header), "checkasm/platform.h");
    lib.installHeader(b.path(perf_header), "checkasm/perf.h");
    lib.installHeader(b.path(longjmp_header), "checkasm/longjmp.h");

    b.installArtifact(lib);

    // Tests
    const test_exe = b.addExecutable(.{
        .name = "checkasm_test",
        .root_module = b.createModule(.{
            .target = target,
            .optimize = optimize,
        }),
    });

    test_exe.addIncludePath(b.path("."));
    test_exe.addIncludePath(b.path("include"));
    test_exe.addIncludePath(b.path("src"));
    test_exe.addIncludePath(b.path(b.cache_root.path.?));
    test_exe.addIncludePath(generated_headers.getDirectory());
    test_exe.addConfigHeader(config_h);

    var test_sources = std.ArrayList([]const u8).initCapacity(b.allocator, 0) catch @panic("OOM");
    defer test_sources.deinit(b.allocator);

    test_sources.appendSlice(b.allocator, &.{
        "tests/checkasm.c",
        "tests/generic.c",
    }) catch @panic("OOM");

    if (t.cpu.arch.isX86()) {
        const nasm_exe = b.findProgram(&.{"nasm"}, &.{}) catch @panic("nasm not found");

        const config_test_asm = b.addConfigHeader(.{
            .style = .nasm,
            .include_path = "config_test.asm",
        }, common_config);

        const tests_run = b.addSystemCommand(&.{ nasm_exe, "-f", if (t.os.tag == .windows) "win64" else "elf64", "-g", "-F", "dwarf", "-I.", "-Itests", "--include" });
        tests_run.addFileArg(config_test_asm.getOutput());
        tests_run.addArgs(&.{"-o"});
        const tests_obj = tests_run.addOutputFileArg("tests.o");
        tests_run.addFileArg(b.path("tests/x86/tests.asm"));

        test_exe.addObjectFile(tests_obj);

        test_sources.append(b.allocator, "tests/x86/tests.c") catch @panic("OOM");
    } else if (t.cpu.arch == .riscv64) {
        test_sources.appendSlice(b.allocator, &.{
            "tests/riscv/tests.S",
            "tests/riscv/tests.c",
        }) catch @panic("OOM");
    }

    test_exe.addCSourceFiles(.{
        .files = test_sources.items,
        .flags = cflags.items,
    });

    test_exe.linkLibrary(lib);
    test_exe.linkLibC();

    b.installArtifact(test_exe);

    // Run test
    const run_test = b.addRunArtifact(test_exe);
    if (b.args) |args| {
        run_test.addArgs(args);
    }

    const test_step = b.step("test", "Run checkasm tests");
    test_step.dependOn(&run_test.step);
}
