/**
 * @file test_memory.c
 * @brief Adversarial unit tests for overflow-safe memory growth and array
 * reallocation utilities.
 */

#include "bootlib.h"
#include "munit.h"
#include "utils/memory.h"

#include <stdint.h>
#include <stdlib.h>

/**
 * @brief Test mem_grow_capacity across small, normal, boundary, and overflow
 * inputs.
 */
munit_case(
    RUN,
    test_mem_grow_capacity_boundaries,
    {
        assert_size(mem_grow_capacity(0), ==, 8, "0 grows to MIN_CAPACITY");
        assert_size(mem_grow_capacity(1), ==, 8, "1 grows to MIN_CAPACITY");
        assert_size(mem_grow_capacity(7), ==, 8, "7 grows to MIN_CAPACITY");
        assert_size(mem_grow_capacity(8), ==, 16, "8 doubles to 16");
        assert_size(mem_grow_capacity(16), ==, 32, "16 doubles to 32");

        size_t max_safe = SIZE_MAX / 2;
        assert_size(
            mem_grow_capacity(max_safe), ==, max_safe * 2,
            "SIZE_MAX / 2 doubles cleanly without overflow"
        );
        assert_size(
            mem_grow_capacity(max_safe + 1), ==, 0,
            "SIZE_MAX / 2 + 1 overflows and returns 0"
        );
        assert_size(
            mem_grow_capacity(SIZE_MAX), ==, 0, "SIZE_MAX overflows and returns 0"
        );
    }
);

/**
 * @brief Test mem_realloc_array initial allocation from NULL and data-preserving
 * growth.
 */
munit_case(
    RUN,
    test_mem_realloc_array_alloc_and_grow,
    {
        int *arr = mem_realloc_array(NULL, 4, sizeof(int));
        assert_ptr_not_null(arr, "NULL ptr acts like malloc");

        for (int i = 0; i < 4; i++)
        {
            arr[i] = i * 10;
        }

        int *grown = mem_realloc_array(arr, 16, sizeof(int));
        assert_ptr_not_null(grown, "must grow existing buffer");
        for (int i = 0; i < 4; i++)
        {
            assert_int(grown[i], ==, i * 10, "existing elements must be preserved");
        }

        free(grown);
        assert(boot_all_freed());
    }
);

/**
 * @brief Adversarial test: mem_realloc_array rejects zero elem_size, zero count,
 * multiplication overflow, and OOM without freeing or corrupting the original
 * buffer.
 */
munit_case(
    RUN,
    test_mem_realloc_array_guards_and_oom,
    {
        int *arr = mem_realloc_array(NULL, 4, sizeof(int));
        assert_ptr_not_null(arr, "initial allocation must succeed");
        arr[0] = 12345;

        // Zero element size must return NULL without dividing by zero
        assert_null(mem_realloc_array(arr, 4, 0));
        assert_int(arr[0], ==, 12345, "original buffer remains intact");

        // Zero count must return NULL without freeing the original buffer
        assert_null(mem_realloc_array(arr, 0, sizeof(int)));
        assert_int(
            arr[0], ==, 12345, "original buffer must not be freed on count == 0"
        );

        // Multiplication overflow must return NULL without touching allocator
        size_t overflow_count = (SIZE_MAX / sizeof(int)) + 1;
        assert_null(mem_realloc_array(arr, overflow_count, sizeof(int)));
        assert_null(mem_realloc_array(arr, SIZE_MAX, sizeof(void *)));
        assert_int(arr[0], ==, 12345, "original buffer survives overflow check");

        // Simulated OOM must return NULL and keep original buffer valid
        boot_set_fail_alloc_after(0);
        assert_null(mem_realloc_array(arr, 32, sizeof(int)));
        assert_true(boot_fail_alloc_triggered());
        boot_set_fail_alloc_after(-1);
        assert_int(arr[0], ==, 12345, "original buffer survives OOM");

        free(arr);
        assert(boot_all_freed());
    }
);

MunitTest memory_tests[] = {
    munit_test("/grow_capacity_boundaries", test_mem_grow_capacity_boundaries),
    munit_test("/realloc_array_alloc_and_grow", test_mem_realloc_array_alloc_and_grow),
    munit_test("/realloc_array_guards_and_oom", test_mem_realloc_array_guards_and_oom),
    munit_null_test,
};
