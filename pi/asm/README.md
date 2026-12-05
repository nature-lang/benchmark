## π with 1 billion rounds in nax asm mode

`main.x` calls `leibniz8` from `pi.x`, which is written in nax's asm mode. `same.c`, `same.rs`, `same.zig` and `same.go` run the same algorithm with each language's own vectors (Go has none), and every one of them prints the same digits, so the gap is the code each toolchain generates. The SIMD programs of [niklas-heer/speed-comparison](https://github.com/niklas-heer/speed-comparison) at commit `eafa78c` run as well, built with the flags of its `pipeline/languages.py`. Like their C, Rust and Zig, every version sums the terms i = 2 .. rounds + 1.

### Algorithm

The terms are split into 8 contiguous chunks of even length. Each chunk is summed in order, -1/d then +1/(d + 2), and the 8 sums are added at the end; the few terms that do not fill a chunk are summed in `main.x`. Every one of the 1e9 terms is still a division and an addition.

### What the asm version does

- The 8 chunks are the 8 lanes of one `f64x8`. A vector wider than the hardware register is one instruction per register: a `VDIV` is four `fdiv` on arm64 (NEON) and two `vdivpd` with `--cpu x86-64-v3` (AVX2), all independent, so the divider never idles.
- The denominators stay floats and step by 4.0, the minus terms and the plus terms have registers of their own, so the second half of a round does not wait for the first. Rust and Zig compute every denominator from an integer index and convert it.
- The minus terms are subtracted, `a - 1/d` has the same bits as `a + -1/d` and needs no register for -1. With AVX2 every vector then stays in one of the 16 ymm registers for the whole loop.
- `main.x` is the entry, so the process starts without nax's `.n` runtime (GC, scheduler, libuv). It reads `rounds.txt` with libc and prints with C's `gcvt`: `%.17g` gives the digits of `%.16f` for a number between 1 and 10.

`pi.x` uses only generic vector instructions and no `#target`, it builds for arm64 and for amd64 at every `--cpu` level. nax has no vectors on riscv64.

### Build

```
nax build -o pi_asm main.x                    # arm64
nax build --cpu x86-64-v3 -o pi_asm main.x    # amd64 with AVX2
```

The same algorithm, with the optimization flags of speed-comparison but strict float math, so the digits stay those of every other version:

```
gcc -O3 -s -flto -march=native -mtune=native -fomit-frame-pointer -o pi_c same.c    # NEON intrinsics, arm64
RUSTC_BOOTSTRAP=1 rustc -C debuginfo=0 -C opt-level=3 -C target-cpu=native -C lto=fat -C codegen-units=1 -C panic=abort same.rs -o pi_rs
zig build-exe -OReleaseFast same.zig -fno-stack-check -femit-bin=pi_zig
go build -ldflags='-s -w' -o pi_go same.go
```

speed-comparison's programs, from its `src/`:

```
gcc -O3 -s -flto -march=native -mtune=native -fomit-frame-pointer -fno-signed-zeros -fno-trapping-math -fassociative-math -o c_leibniz leibniz.c -lm
g++ leibniz_avx2.cpp -o cpp_avx2 -O3 -s -flto -march=native -mtune=native -fomit-frame-pointer -fno-signed-zeros -fno-trapping-math -fassociative-math -std=c++17 -mavx2
RUSTC_BOOTSTRAP=1 rustc -C debuginfo=0 -C opt-level=3 -C target-cpu=native -C lto=fat -C codegen-units=1 -C panic=abort leibniz_nightly.rs -o rust_simd
zig build-exe -OReleaseFast leibniz-simd.zig -fno-stack-check -femit-bin=zig_simd
go build -ldflags='-s -w' -o go_leibniz leibniz.go
```

Its Rust SIMD program `leibniz_simd.rs` uses x86 AVX-512, so the portable `std::simd` program `leibniz_nightly.rs` stands for Rust; `RUSTC_BOOTSTRAP=1` lets the stable compiler build it. Its C program has no explicit SIMD, gcc vectorizes it under `-fassociative-math`. The C++ program uses AVX2 intrinsics and runs on x86 only. Go has no SIMD program there.

### Results

2026-12-05. Every program runs once per round in turn, 20 rounds after 2 warmup rounds, mean wall time. The exact sum of the terms is 3.14159265458979323...

Mac mini M4 VM, Linux 7.0.14-orbstack aarch64, the same algorithm:

| Version | Mean Time | Output |
|---------|-----------|--------|
| nax asm (naxlang/nax#385) | 139.3 ms | 3.1415926545897492 |
| C, gcc 13.3.0, NEON intrinsics | 203.7 ms | 3.1415926545897492 |
| Rust 1.100.1, `std::simd::f64x8` | 216.1 ms | 3.1415926545897492 |
| Zig 0.16.0, `@Vector(8, f64)` | 216.5 ms | 3.1415926545897492 |
| Go 1.27.4, no SIMD | 294.8 ms | 3.1415926545897492 |

Rust and Zig compile the loop to the same 8 `fdiv` and 16 additions per round as the asm version, but interleave the divisions with the additions; the asm version issues the 8 divisions back to back. Written with the divisions interleaved, the asm version takes 167 ms. With speed-comparison's `-fassociative-math`, gcc reorders the sums of `same.c`: 196.0 ms, printing 3.1415926546944393.

Mac mini M4 VM, speed-comparison's SIMD programs:

| Version | Mean Time | Output |
|---------|-----------|--------|
| Rust 1.100.1, portable SIMD | 222.2 ms | 3.1415926545942390 |
| Zig 0.16.0, SIMD | 237.5 ms | 3.1415926545956020 |
| C, gcc 13.3.0, auto-vectorized | 339.3 ms | 3.1415926545870398 |
| Go 1.27.4 | 1262.8 ms | 3.1415926525880504 |

Intel Core i5-10500 (AVX2), Linux 7.2.5, speed-comparison's SIMD programs:

| Version | Mean Time | Output |
|---------|-----------|--------|
| nax asm (naxlang/nax#385), `--cpu x86-64-v3` | 447.9 ms | 3.1415926545897492 |
| Rust 1.100.1, portable SIMD | 447.6 ms | 3.1415926545942390 |
| Zig 0.16.0, SIMD | 447.3 ms | 3.1415926545956020 |
| C++, g++ 16.2.1, AVX2 | 447.9 ms | 3.1415926545894202 |
| C, gcc 16.2.1, auto-vectorized | 447.3 ms | 3.1415926545963870 |
| Go 1.27.4 | 1126.3 ms | 3.1415926525880504 |

The i5-10500 has one divider, and it takes 2 cycles per f64 division at any vector width: 1e9 divisions are 2e9 cycles, 447 ms at its 4.5 GHz turbo. Every SIMD program keeps it busy from start to end, so they finish together.

Go's program sums one term more than the others, i = 2 .. rounds + 2.
