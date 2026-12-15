---
name: verify-performance
description: >-
  Guidelines, workload patterns, and analysis runbooks for creating and maintaining Google Benchmark
  microbenchmarks in bench/ (e.g., bench/bench_gc.cpp). Use whenever evaluating runtime performance,
  allocation throughput, GC pause times, or pointer traversal latency.
---

# Performance Benchmarking Skill (`verify-performance`)

This skill defines the methodology, workload profiles, and best practices for creating, maintaining, and analyzing microbenchmarks in `trash-gather` using Google Benchmark.

As an AI agent, you are explicitly authorized to create and maintain benchmarks in `bench/` to provide empirical data on architectural trade-offs.

______

## 🎯 Core Objectives

1. **Quantify Trade-offs**: Measure allocation throughput, GC pause durations, memory fragmentation, and graph traversal overhead.
1. **Isolate Measurements Carefully**: Avoid calling `state.PauseTiming()` and `state.ResumeTiming()` inside sub-microsecond inner loops (each pause/resume pair adds hundreds of nanoseconds of timer overhead in Google Benchmark). Batch $N$ operations per iteration or reserve pause/resume strictly for coarse per-iteration setup/teardown (such as pre-allocating a full heap before measuring a single `vm_collect_garbage()` sweep).
1. **Realistic Workloads**: Design benchmarks reflecting real-world access patterns (transient churn, deep trees, cyclic clusters, varying retention ratios).
1. **Zero Compiler Tricks**: Prevent dead-code elimination using `benchmark::DoNotOptimize`.

______

## 📐 Benchmark Architecture & C/C++ Integration

Benchmarks are written in C++17 utilizing Google Benchmark, linking against the C runtime objects compiled with `-DBOOTLIB_NO_OVERRIDE`.

### Structure of a Benchmark File (`bench/bench_gc.cpp`)

Benchmark suites must follow the standard Google Benchmark structure defined in the external template:

- **Template Path**: [resources/benchmark_template.cpp](./resources/benchmark_template.cpp)
- **Key Constraints**:
  - Encapsulate C headers within `extern "C" { ... }`.
  - Batch $N$ operations per iteration for fast ops, or reserve `state.PauseTiming()` / `state.ResumeTiming()` strictly for coarse per-iteration setup (`vm_new()`) and teardown (`vm_free()`).
  - Register benchmarks using the `BENCHMARK(...)` macro and conclude with `BENCHMARK_MAIN()`.

______

## 🔬 Standard Benchmark Workload Profiles

When benchmarking the runtime or evaluating new data structures, implement across these standard profiles:

### 1. Pure Allocation Throughput

- **Goal**: Measures raw object creation and allocator speed without garbage collection pauses.
- **Pattern**: Allocate $N$ objects in a tight loop (`integer_new`, `list_new`, `tuple_new`).
- **Optimization Guard**: Use `benchmark::DoNotOptimize(obj)` to prevent the compiler from optimizing away unused returned pointers.

### 2. Full Sweep (0% Retention — Pure Garbage)

- **Goal**: Measures maximum reclamation throughput when 100% of objects are unreachable.
- **Pattern**: Pre-allocate $N$ unreferenced objects, start timing, trigger `vm_collect_garbage()`, and record time to reclaim all headers and buffers.

### 3. Partial Root Retention (e.g., 50% Live / 50% Dead)

- **Goal**: Simulates standard application execution where long-lived state coexists with transient allocations.
- **Pattern**: Allocate $N$ objects, registering every $k$-th object into active call frames (`frame_push` / frame root registration). Measure `vm_collect_garbage()` pause time during mixed live/dead sweeps.

### 4. Deep Graph Traversal (Stack Depth & Cache Locality)

- **Goal**: Measures pointer traversal overhead and CPU L1/L2 cache locality during tracing.
- **Pattern**: Construct deep linear or binary hierarchies (e.g., 500-level deep nested `tuple` or `list` chains). Measure trace duration from root to leaf.

### 5. Cyclic Cluster Reclamation (Hybrid GC Specific)

- **Goal**: Quantifies cycle collector pause latency when resolving isolated multi-node cyclic meshes vs. linear objects.
- **Pattern**: Construct rings of lists ($A \rightarrow B \rightarrow C \rightarrow A$) unrooted, measure cycle detection and sweep latency.

### 6. Algorithmic Scaling & Asymptotic Verification (DSA Workloads)

- **Goal**: Empirically compare asymptotic complexity and constant-factor cache locality across growing input sizes (e.g., linear scan vs. binary search, naive vs. KMP vs. CPython-style Horspool substring search, insertion sort vs. bottom-up merge sort, open-addressed hash table vs. AVL ordered map, $2\times$ vs. CPython $1.125\times$ growth, or standard vs. Floyd sift-down).
- **Pattern**: Parameterize input size with `->Range(64, 1 << 14)` and annotate with `state.SetComplexityN(n)` / `->Complexity()` to measure both scaling behavior and crossover points where simpler $O(n)$ or $O(n^2)$ structures beat asymptotic winners due to L1 cache locality.

______

## 🛠️ Execution & Profiling Workflow

All benchmarks are orchestrated via `just`:

| Command                                           | Action                                                              |
| :------------------------------------------------ | :------------------------------------------------------------------ |
| `just bench-build`                                | Compile the benchmark runner (`bin/bench_runner`) without executing |
| `just bench`                                      | Build and run all benchmarks                                        |
| `./bin/bench_runner --benchmark_filter=<regex>`   | Run only benchmarks matching a regex pattern                        |
| `./bin/bench_runner --benchmark_repetitions=5`    | Run multiple iterations for statistical significance                |
| `./bin/bench_runner --benchmark_out=results.json` | Export results to JSON for comparison                               |

______

## 📊 Analyzing Benchmark Results

When reporting benchmark comparisons to the user:

- **Baseline vs. Candidate**: Always compare before/after numbers side-by-side.
- **Identify the Bottleneck**: Distinguish allocator latency (`malloc`/`free`) from runtime pointer traversal or tracker compaction.
- **Empirical Guidance**: Use benchmark data to guide architectural decisions (e.g., proving whether untracking primitive types significantly accelerates GC pause times).
