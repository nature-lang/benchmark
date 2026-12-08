# Nature Language Benchmark

This repository contains performance benchmarks comparing the Nature programming language with other mainstream languages.

## Test Environment

| Item | Configuration |
|------|---------------|
| **Device** | Mac mini M4 (VM) |
| **CPU** | Apple M4, 10 cores |
| **Memory** | 7.80 GB |
| **System** | Linux ubuntu 6.17.8-orbstack (aarch64) |

---

## Benchmark Results

### 1. HTTP Server

HTTP server performance using ApacheBench (`ab -n 100000 -c 1000`).

| Language | Version | QPS (req/sec) | Mean Response Time |
|----------|---------|---------------|---------------------|
| Nature | v0.7.2 | ~104,000 | 9.60 ms |
| Go | 1.25.5 | ~90,000 | 11.02 ms |
| Node.js | v25.2.0 | ~66,000 | 14.99 ms |

---

### 2. Fibonacci Recursion

Calculate `fib(45)`, testing recursion performance and function call overhead.

| Language | Version | Mean Time |
|----------|---------|-----------|
| Rust | 1.92.0 | ~1.758 s |
| Nature | v0.7.2 | ~2.453 s |
| Go | 1.25.5 | ~2.421 s |
| Node.js | v25.2.0 | ~6.198 s |

---

### 3. Pi Calculation

Calculate π using Leibniz series, testing floating-point arithmetic performance.

| Language | Version | Mean Time |
|----------|---------|-----------|
| Nature | v0.7.2 | ~512.9 ms |
| Go | 1.25.5 | ~512.3 ms |
| Rust | 1.92.0 | ~552.6 ms |
| Node.js | v25.2.0 | ~850.8 ms |

---

### 4. FFI Calls

Call C library function `sqrt()` 100 million times, testing FFI call overhead.

| Language | Version | Mean Time |
|----------|---------|-----------|
| Nature | v0.7.2 | ~73.9 ms |
| Go | 1.25.5 | ~2178 ms |

---

### 5. Coroutine

Create 1 million coroutines for concurrent execution, testing coroutine creation efficiency and memory usage.

| Language | Version | Creation Time | Completion Time | Peak Memory |
|----------|---------|---------------|-----------------|-------------|
| Nature | v0.7.2 | ~559 ms | ~589 ms | ~969 MB |
| Go | 1.25.5 | ~1035 ms | ~1047 ms | ~2580 MB |

---

## nax asm mode

nax `.x` files can hold `asm` functions, written in nax's portable assembly. The results are still summed term by term, with no tables, memoization or closed forms.

Measured on 2026-12-05 on a Mac mini running an OrbStack Linux 7.0.14 VM.

### Fibonacci, same algorithm

[`fib/asm/`](./fib/asm/) runs one algorithm line for line in every language: `fib(n)` is `fib(n - 1) + fib(n - 3) + ...` while the argument stays at least 2, plus 1, with four levels as nested loops and a call for every term of the innermost loop. The Nax asm version is one source for every target, with no abi between the calls: the sum stays in a register for the whole recursion and no call returns a value. Measured on 2026-12-07 on the same VM, the results below are medians of eleven interleaved runs.

| Language | Version | Median Time |
|----------|---------|-------------|
| Nax `asm` | 156c2047 | 482.1 ms |
| Rust | 1.100.1 | 538.8 ms |
| C | clang 19.1.7 `-O3` | 551.8 ms |
| Go | 1.26.1 | 824.6 ms |
| Nax `.n` | 156c2047 | 1111.2 ms |

### Pi Calculation, same algorithm

[`pi/asm/`](./pi/asm/) runs one algorithm in every language, each with its own vectors (Go has none), 1e9 rounds, and every version prints the same digits. The asm version is written once, with nax's 512 bit `f64x8`, and has an `.x` entry, so the process starts without nax's `.n` runtime.

| Language | Version | Mean Time |
|----------|---------|-----------|
| nax asm | naxlang/nax#385 | 139.3 ms |
| C (NEON intrinsics) | gcc 13.3.0 | 203.7 ms |
| Rust (`std::simd`) | 1.100.1 | 216.1 ms |
| Zig (`@Vector`) | 0.16.0 | 216.5 ms |
| Go | 1.27.4 | 294.8 ms |

On an Intel Core i5-10500 with AVX2 (`--cpu x86-64-v3`) nax asm and speed-comparison's SIMD programs all take 447-448 ms: the CPU's one divider is busy from start to end in every one of them, see [`pi/asm/`](./pi/asm/).

---

## Test Directories

Each test directory contains source code for each language and detailed test results:

- [`http_server/`](./http_server/) - HTTP server test
- [`fib/`](./fib/) - Fibonacci recursion test
- [`fib/asm/`](./fib/asm/) - Fibonacci in nax asm mode, with the same algorithm in nax, Go, Rust and C
- [`pi/`](./pi/) - Pi calculation test  
- [`pi/asm/`](./pi/asm/) - Pi in nax asm mode, with the same algorithm in C, Rust, Zig and Go
- [`binarytrees_arena/`](./binarytrees_arena/) - LangArena's arena-based binary trees in Nax `.x`, Rust, C and Go
- [`ffi/`](./ffi/) - FFI call test
- [`coroutine/`](./coroutine/) - Coroutine test
