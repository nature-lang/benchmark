# Binarytrees::Arena

This benchmark adapts LangArena's `Binarytrees::Arena` at revision
`d16f6f6902c7e3064a16eedd2acac7f4ca04a2fd`. Each program builds the same full
binary tree in pre-order, with three 32-bit integers per node. A traversal
follows the child indices and sums every node's item plus one with unsigned
32-bit arithmetic.
[LangArena workloads](https://github.com/kostya/LangArena/blob/d16f6f6902c7e3064a16eedd2acac7f4ca04a2fd/run.js)

Upstream's Go implementation reuses its arena, while its C and Rust implementations
reallocate storage. This comparison gives all four programs a fixed-capacity
arena allocated once before warmup. Each tree starts at arena index zero. The
measured region includes construction and traversal. The checksum includes
warmup, as in LangArena.

The Nax entry point is [main.x](./main.x). The assembly builder passes the arena
cursor as a recursive argument. Each call advances the cursor, and the value
returned by the left subtree is the right child's index. The builder inlines
the two depth-zero calls at a depth-one parent and writes back the cursor after
the full tree is built. The traversal reads both stored child indices
independently, inlines the immediate left child, and continues with the right
child in the current frame. Both routines check each index they access. The Nax
smoke run verifies every node against a recursive reference.

| Depth | Warmup trees | Timed trees | Expected checksum |
|---:|---:|---:|---:|
| 4 | 1 | 3 | 124 |
| 20 | 6 | 30 | 75,497,436 |

## Run

Run this from the benchmark directory on Linux or macOS with Nax, a C compiler,
`rustc`, and `go` available. The Nax compiler needs to support `asm` in `.x` files.

```sh
python3 run.py
```

Set `NAX` and `NAX_ROOT` to use a Nax compiler from a source checkout.
Use `--check-only` for the depth-4 correctness check, and `--samples` to set
the number of full samples per implementation. The runner rotates the starting
implementation, verifies the checksum on every run, and reports the median
and range for 30 trees.

## Results

Measured on 2026-12-05 on a Mac mini M4 running an OrbStack Linux arm64 VM.
All programs ran on vCPU 0. Eight samples per executable were interleaved in the
same run, including two earlier Nax executables. Each sample measured 30 trees
and returned checksum `75497436`.

| Implementation | Toolchain | Median (ms) | Min–max (ms) |
|---|---|---:|---:|
| Nax `.x` with `asm` | `151e8c32` | 158.949 | 157.661–160.140 |
| Earlier Nax `asm` with a shared cursor pointer | `151e8c32` | 188.903 | 188.522–189.634 |
| C | GCC 13.3.0, `-O3` | 200.567 | 199.810–204.033 |
| Rust | rustc 1.100.1, `-O` | 210.287 | 209.887–210.903 |
| Go | Go 1.26.1 | 213.910 | 213.270–215.331 |
| Nax `.x` before optimization | `151e8c32` | 286.232 | 285.607–286.650 |

The current Nax implementation spent 15.9% less time than the earlier assembly
version and 44.5% less time than the original `.x` version.

The reference implementations are adapted from LangArena. Its MIT license is
included in [LANGARENA-LICENSE](./LANGARENA-LICENSE).
