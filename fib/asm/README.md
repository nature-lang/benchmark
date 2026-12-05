# Fibonacci in portable Nax assembly

[main.x](./main.x) contains the assembly routine and executable entry point.
It uses Nax's generic saved registers for the accumulator and loop counters.
The compiler assigns registers and generates calls for the target ABI.

The C, Rust, Go and Nax implementations evaluate the same recurrence, with
three levels expanded into nested loops. The final recursive call of each
innermost loop has argument 2 or 3. The Nax assembly inlines the additions from
those base cases. Every implementation prints `1134903170` for `fib(45)`.

## Build

```sh
nax build -o fib_asm main.x
./fib_asm

gcc -O3 -o fib_c same.c
rustc -C opt-level=3 same.rs -o fib_rs
go build -o fib_go same.go
```

Nax was verified on macOS arm64 and amd64, and on Linux arm64, amd64 and
riscv64. The macOS amd64 build ran under Rosetta and the Linux riscv64 build
ran under QEMU with a locally rebuilt target runtime.

## Results

Measured on 2026-12-05 on a Mac mini M4 running an OrbStack Linux arm64 VM.
All executables ran on vCPU 0. Five timed runs per executable were interleaved
after one warmup per executable. The earlier ARM64-specific Nax source was
rebuilt with the same compiler for this comparison.

| Implementation | Toolchain | Median (ms) | Min–max (ms) |
|---|---|---:|---:|
| Nax portable `asm` | `151e8c32` | 359.017 | 353.026–360.954 |
| Earlier Nax ARM64-specific `asm` | `151e8c32` | 470.394 | 467.296–472.805 |
| Rust | rustc 1.100.1, `-C opt-level=3` | 540.034 | 531.874–561.939 |
| C | GCC 13.3.0, `-O3` | 590.105 | 583.655–595.703 |
| Go | Go 1.26.1 | 823.941 | 819.988–825.982 |
