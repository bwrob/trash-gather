/**
 * @file benchmark_template.cpp
 * @brief Template for Google Benchmark microbenchmarks in trash-gather.
 *
 * Links against C runtime objects compiled with -DBOOTLIB_NO_OVERRIDE.
 */

#include <benchmark/benchmark.h>

extern "C"
{
#include "list.h"
#include "object.h"
#include "stack.h"
#include "tuple.h"
#include "vm.h"
}

/**
 * @brief Example coarse-grained GC sweep benchmark workload.
 * @param state Google Benchmark state iterator.
 */
static void BM_ExampleWorkload(
    benchmark::State &state
)
{
    for (auto _ : state)
    {
        // 1. Coarse setup phase (paused timing; avoid inside sub-microsecond loops)
        state.PauseTiming();
        vm_new();
        for (int i = 0; i < 1000; ++i)
        {
            object_t *obj = integer_new(i);
            benchmark::DoNotOptimize(obj);
        }
        state.ResumeTiming();

        // 2. Measured phase (active timing)
        vm_collect_garbage();

        // 3. Teardown phase (paused timing)
        state.PauseTiming();
        vm_free();
        state.ResumeTiming();
    }
}
BENCHMARK(
    BM_ExampleWorkload
);

BENCHMARK_MAIN();
