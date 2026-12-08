# fib(45) in nax asm mode

[main.x](./main.x) holds the recursion, written in nax's asm mode, and the executable entry. `same.n`, `same.go`, `same.rs` and `same.c` run the same algorithm line for line, so the gap below comes from the code each toolchain generates, not from the algorithm.

## Algorithm

Every version adds up fib(45) from the recursion, 1,134,903,170 units, without tables, memoization or a closed form. For `n >= 2`, `fib(n)` is `fib(n - 1) + fib(n - 3) + ...` while the argument stays at least 2, plus 1. Four levels of this expansion run as nested loops, and the innermost loop calls the function for every term: 216.7 million calls, 85% of them with an argument of 3 or 5 (the arguments are odd), which never call again.

## What the asm version does

One source for every target, with no abi between the calls:

- `fib_rec` runs the loops of `same.c` and calls itself with `CALL`, which moves and saves nothing. The argument goes in `R1` and the sum stays in `R0` for the whole recursion, so no call returns a value.
- The compiler saves the return address and `S0`, which holds the innermost loop. The other loops are in `R1..R3`, caller-saved registers that a call overwrites, and they are saved once, right before the innermost loop starts calling.
- `fib_add` is the abi entry: it moves the argument into `R1` and the sum out of `R0`.

For comparison, clang -O3 saves the registers it uses on every call here: x19..x24, the frame pointer and the return address in a 64 byte frame on arm64, seven pushes on amd64. gcc saves x19..x27 in a 96 byte frame on arm64 and six registers on amd64.

The other languages can avoid that frame too: C, Rust and Go with a separate leaf function for the arguments of 5 or less, which never call again, run 3% to 13% faster than the single function of `same.*`. The programs here keep one function in every language.

## Build

```sh
nax build -o fib_asm main.x
nax build -o fib_nax same.n
clang -O3 -o fib_c same.c
rustc -C opt-level=3 same.rs -o fib_rs
go build -o fib_go same.go
```

Nax was verified on macOS arm64 and amd64, and on Linux arm64 and amd64. The macOS amd64 build ran under Rosetta. The Windows amd64 and Linux riscv64 builds compile.

## Results

Measured on 2026-12-07. All executables ran on vCPU 0. Eleven timed runs per executable were interleaved after one warmup, the cells are the median and the range of the runs. Nax was built with `156c2047`, C with clang (19.1.7 through zig 0.14.1, cross compiled, on arm64 and 22.1.8 on amd64) and Go was cross compiled with Go 1.26.1.

### Mac mini M4, OrbStack Linux arm64 VM

| Implementation | Toolchain | Time |
|---|---|---:|
| Nax `asm` | `156c2047` | 482.1 ms (471.7–485.6) |
| Rust | rustc 1.100.1, `-C opt-level=3` | 538.8 ms (530.0–548.2) |
| C | clang 19.1.7, `-O3` | 551.8 ms (543.5–580.4) |
| Go | Go 1.26.1 | 824.6 ms (817.7–855.3) |
| Nax `.n` | `156c2047` | 1111.2 ms (1105.6–1124.0) |

### Intel Core i5-10500, Linux x86_64

| Implementation | Toolchain | Time |
|---|---|---:|
| Nax `asm` | `156c2047` | 755.1 ms (754.5–755.6) |
| C | clang 22.1.8, `-O3` | 765.2 ms (765.1–767.1) |
| Rust | rustc 1.100.1, `-C opt-level=3` | 776.6 ms (775.8–778.1) |
| Nax `.n` | `156c2047` | 1344.3 ms (1342.6–1347.2) |
| Go | Go 1.26.1 | 1580.1 ms (1579.1–1582.1) |

gcc -O3 runs the same C source in 591.2 ms on arm64 (GCC 13.3.0) and in 728.4 ms on amd64 (GCC 16.2.1). Rust and clang use LLVM, gcc does not, which is why C by gcc and Rust differ.

The speed of Nax asm code on this CPU moves with the alignment of the code. Shifted by up to 13 bytes, it ran in 734–804 ms.
