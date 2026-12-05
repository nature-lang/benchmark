#!/usr/bin/env python3
"""Build, verify, and time the four Binarytrees::Arena implementations."""

import argparse
import os
from pathlib import Path
from statistics import median
import subprocess


HERE = Path(__file__).resolve().parent
OUT = HERE / "out"
LANGUAGES = ("nax", "rust", "c", "go")
SMOKE_CHECKSUM = 124
FULL_CHECKSUM = 75_497_436


def build(prebuilt):
    commands = {
        "nax": [os.environ.get("NAX", "nax"), "build", "-o", OUT / "nax", "main.x"],
        "rust": ["rustc", "--edition=2021", "-O", "main.rs", "-o", OUT / "rust"],
        "c": [os.environ.get("CC", "cc"), "-std=c11", "-O3", "main.c", "-o", OUT / "c"],
        "go": ["go", "build", "-o", OUT / "go", "main.go"],
    }
    OUT.mkdir(exist_ok=True)
    for language in LANGUAGES:
        if language not in prebuilt:
            subprocess.run(commands[language], cwd=HERE, check=True, timeout=180)
        if not (OUT / language).is_file():
            raise SystemExit(f"Missing binary: {OUT / language}")


def sample(language, smoke):
    env = os.environ.copy()
    env["GOMAXPROCS"] = "1"
    if smoke:
        env["LANGARENA_SMOKE"] = "1"
    else:
        env.pop("LANGARENA_SMOKE", None)
    process = subprocess.run(
        [OUT / language], cwd=HERE, env=env, capture_output=True, text=True, timeout=60
    )
    fields = process.stdout.split()
    if process.returncode != 0 or len(fields) != 2:
        raise SystemExit(f"{language}: {process.stderr or process.stdout or process.returncode}")
    try:
        checksum, elapsed_ns = map(int, fields)
    except ValueError:
        raise SystemExit(f"{language}: expected two integers, got {process.stdout!r}")
    expected = SMOKE_CHECKSUM if smoke else FULL_CHECKSUM
    if checksum != expected or elapsed_ns < 0 or (not smoke and elapsed_ns == 0):
        raise SystemExit(f"{language}: expected checksum {expected}, got {checksum} in {elapsed_ns} ns")
    return elapsed_ns / 1_000_000


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--samples", type=int, default=8)
    parser.add_argument("--prebuilt", nargs="*", choices=LANGUAGES, default=[])
    parser.add_argument("--check-only", action="store_true")
    args = parser.parse_args()
    if args.samples < 1:
        parser.error("--samples must be positive")
    build(args.prebuilt)
    for language in LANGUAGES:
        sample(language, smoke=True)
    print(f"Depth 4, 3 timed trees: all implementations returned {SMOKE_CHECKSUM}.", flush=True)
    if args.check_only:
        return

    timings = {language: [] for language in LANGUAGES}
    for i in range(args.samples):
        offset = i % len(LANGUAGES)
        for language in LANGUAGES[offset:] + LANGUAGES[:offset]:
            timings[language].append(sample(language, smoke=False))
        print(f"Full sample {i + 1}/{args.samples}: checksum {FULL_CHECKSUM}.", flush=True)

    print("\nDepth 20, 30 timed trees. All times are in milliseconds.")
    print("\n| Implementation | Median | Min | Max |")
    print("|---|---:|---:|---:|")
    for language, samples in sorted(timings.items(), key=lambda item: median(item[1])):
        print(f"| {language} | {median(samples):.3f} | {min(samples):.3f} | {max(samples):.3f} |")
    print()
    for language, samples in timings.items():
        print(f"{language}: {', '.join(f'{sample_ms:.3f}' for sample_ms in samples)}")


if __name__ == "__main__":
    main()
