## fib(45) in nax asm mode

`main.n` calls `fib` from `fib.x`, which is written in nax's asm mode. `same.n`, `same.go`, `same.rs` and `same.c` run the same algorithm line for line, so the gap below comes from the code each toolchain generates, not from the algorithm.

### Algorithm

Every version still adds up fib(45) from the recursion, 1,134,903,170 units, without tables, memoization or a closed form. It uses a shape a compiler can reach from `fib(n - 1) + fib(n - 2)`, and gcc -O3 applies transformations of this kind to the plain recursion of `../main.n` by itself:

- for n >= 2, fib(n) = fib(n - 1) + fib(n - 3) + ... while the argument stays >= 2, then 1. The loop stops at 2, which adds fib(1) + fib(0), or at 1, which adds fib(1), and both are 1;
- three levels of the recursion run in place as nested loops, so a call happens every fourth level.

### What the asm version does that the others cannot

- A calling convention of its own: the sum stays in x20 for the whole recursion and no call returns a value.
- Two copies of the function, `fib_a` and `fib_b`, keep their loops in disjoint registers and call each other. A callee saves nothing on entry, so the calls that never call again, about 85% of them, touch no memory. A copy saves the other copy's registers and its own return address once, right before its innermost loop starts calling.
- `#naked`: no prologue and no epilogue. `stp` and `ldp` with writeback come from two encoding macros, `PUSH2` and `POP2`.

For comparison, gcc saves x19..x27, the frame pointer and the return address in a 96 byte frame on every call of `same.c`.

`fib.x` uses arm64 registers and is declared under `#target arm64`.

### Build

```
nax build -o fib_asm main.n
nax build -o fib_nax same.n
go build -o fib_go same.go
rustc -C opt-level=3 same.rs -o fib_rs
gcc -O3 -o fib_c same.c
```

### Results

Mac mini M4 VM, Linux 7.0.14-orbstack aarch64, 2026-12-04, mean of 5 runs after 3 warmups.

| Version | Mean Time |
|---------|-----------|
| nax asm (naxlang/nax#385) | 463.6 ms |
| Rust 1.100.1 | 534.9 ms |
| C, gcc 13.3.0 -O3 | 589.5 ms |
| Go 1.27.4 | 880.7 ms |
| nax (naxlang/nax#385) | 1106.3 ms |
