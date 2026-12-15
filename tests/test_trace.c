/**
 * @file test_trace.c
 * @brief Unit tests for garbage collector pointer graph tracing phase across
 * vectors, lists, nested graphs, and unreachable cycles.
 */

#include "bootlib.h"
#include "munit.h"
#include "vm/gc.h"
#include "vm/vm.h"
#include "vm_objects/object.h"

#include <stdio.h>
#include <stdlib.h>

/**
 * @brief Test pointer graph tracing through 3D vector object references.
 */
munit_case(
    RUN,
    test_trace_vector,
    {
        vm_new();
        frame_t *frame = vm_new_frame();

        object_t *x = integer_new(5);
        object_t *y = integer_new(5);
        object_t *z = integer_new(5);
        object_t *vector = tuple_new_3(x, y, z);

        // nothing is marked
        assert_false(x->is_marked);
        assert_false(y->is_marked);
        assert_false(z->is_marked);
        assert_false(vector->is_marked);

        // After referencing and marking, the
        // vector should be marked, but not the contents
        frame_reference_object(frame, vector);
        gc_mark();
        assert_true(vector->is_marked);
        assert_false(x->is_marked);
        assert_false(y->is_marked);
        assert_false(z->is_marked);

        // After tracing, the contents should be marked
        gc_trace();
        assert_true(vector->is_marked);
        assert_true(x->is_marked);
        assert_true(y->is_marked);
        assert_true(z->is_marked);

        vm_free();
        assert(boot_all_freed());
    }
);

/**
 * @brief Test pointer graph tracing through deeply nested tuples.
 */
munit_case(
    RUN,
    test_trace_nested_tuples,
    {
        vm_new();
        frame_t *frame = vm_new_frame();

        object_t *val1 = integer_new(100);
        object_t *val2 = string_new("nested");
        object_t *inner = tuple_new_2(val1, val2);

        object_t *val3 = float_new(3.14f);
        object_t *outer = tuple_new_2(inner, val3);

        frame_reference_object(frame, outer);
        gc_mark();
        assert_true(outer->is_marked);
        assert_false(inner->is_marked);
        assert_false(val1->is_marked);
        assert_false(val2->is_marked);
        assert_false(val3->is_marked);

        gc_trace();
        assert_true(outer->is_marked);
        assert_true(inner->is_marked);
        assert_true(val1->is_marked);
        assert_true(val2->is_marked);
        assert_true(val3->is_marked);

        vm_free();
        assert(boot_all_freed());
    }
);

/**
 * @brief Test pointer graph tracing through list element object references.
 */
munit_case(
    SUBMIT,
    test_trace_list,
    {
        vm_new();
        frame_t *frame = vm_new_frame();

        object_t *devs = list_new();
        object_t *lane = string_new("Lane");
        object_t *teej = string_new("Teej");
        assert_true(list_append(devs, lane));
        assert_true(list_append(devs, teej));

        // nothing is marked
        assert_false(devs->is_marked);
        assert_false(lane->is_marked);
        assert_false(teej->is_marked);

        // After referencing and marking, the
        // list should be marked, but not the contents
        frame_reference_object(frame, devs);
        gc_mark();
        assert_true(devs->is_marked);
        assert_false(lane->is_marked);
        assert_false(teej->is_marked);

        // After tracing, the contents should be marked
        gc_trace();
        assert_true(devs->is_marked);
        assert_true(lane->is_marked);
        assert_true(teej->is_marked);

        vm_free();
        assert(boot_all_freed());
    }
);

/**
 * @brief Test pointer graph tracing through deeply nested lists of lists.
 */
munit_case(
    SUBMIT,
    test_trace_nested,
    {
        vm_new();
        frame_t *frame = vm_new_frame();

        object_t *bootdevs = list_new();
        object_t *lane = string_new("Lane");
        object_t *hunter = string_new("Hunter");
        assert_true(list_append(bootdevs, lane));
        assert_true(list_append(bootdevs, hunter));

        object_t *terminaldevs = list_new();
        object_t *prime = string_new("Prime");
        object_t *teej = string_new("Teej");
        object_t *dax = string_new("Dax");
        object_t *adam = string_new("Adam");
        assert_true(list_append(terminaldevs, prime));
        assert_true(list_append(terminaldevs, teej));
        assert_true(list_append(terminaldevs, dax));
        assert_true(list_append(terminaldevs, adam));

        object_t *alldevs = list_new();
        assert_true(list_append(alldevs, bootdevs));
        assert_true(list_append(alldevs, terminaldevs));

        frame_reference_object(frame, alldevs);
        gc_mark();
        gc_trace();

        assert_true(bootdevs->is_marked);
        assert_true(lane->is_marked);
        assert_true(hunter->is_marked);
        assert_true(terminaldevs->is_marked);
        assert_true(prime->is_marked);
        assert_true(teej->is_marked);
        assert_true(dax->is_marked);
        assert_true(adam->is_marked);
        assert_true(alldevs->is_marked);

        vm_free();
        assert(boot_all_freed());
    }
);

/**
 * @brief Test that tracing handles already-marked shared nodes and reachable
 * cycles without re-queuing or looping infinitely.
 */
munit_case(
    SUBMIT,
    test_trace_shared_and_cyclic_reachable,
    {
        vm_new();
        frame_t *frame = vm_new_frame();

        object_t *shared = integer_new(7);
        object_t *branch_a = list_new();
        object_t *branch_b = list_new();
        assert_true(list_append(branch_a, shared));
        assert_true(list_append(branch_a, branch_b));
        assert_true(list_append(branch_b, shared));
        assert_true(list_append(branch_b, branch_a));

        frame_reference_object(frame, branch_a);
        gc_mark();
        gc_trace();

        assert_true(branch_a->is_marked);
        assert_true(branch_b->is_marked);
        assert_true(shared->is_marked);

        vm_free();
        assert(boot_all_freed());
    }
);

/**
 * @brief Test that unreachable self-referential cyclic structures remain
 * unmarked after tracing.
 */
munit_case(
    SUBMIT,
    test_trace_unreachable_cycle,
    {
        vm_new();
        object_t *unreachable = list_new();

        assert_true(list_append(unreachable, unreachable));

        gc_mark();
        gc_trace();

        assert_false(unreachable->is_marked);

        vm_free();
        assert(boot_all_freed());
    }
);

/**
 * @brief Test pointer graph tracing through containers referencing None and
 * empty tuple singletons.
 */
munit_case(
    RUN,
    test_trace_immortals,
    {
        vm_new();
        frame_t *frame = vm_new_frame();

        object_t *none = none_get();
        object_t *t0 = tuple_new_0();
        object_t *container = tuple_new_2(none, t0);

        assert_false(none->is_marked);
        assert_false(t0->is_marked);
        assert_false(container->is_marked);

        frame_reference_object(frame, container);
        gc_mark();
        assert_true(container->is_marked);
        assert_false(none->is_marked);
        assert_false(t0->is_marked);

        gc_trace();
        assert_true(container->is_marked);
        assert_false(none->is_marked);
        assert_false(t0->is_marked);

        vm_free();
        assert(boot_all_freed());
    }
);

/**
 * @brief Adversarial test: gc_trace safely handles NULL child slots inside a
 * rooted sparse list while marking populated siblings.
 */
munit_case(
    RUN,
    test_trace_sparse_list_null_slots,
    {
        vm_new();
        frame_t *frame = vm_new_frame();

        object_t *sparse = list_new();
        object_t *val = integer_new(42);
        assert_true(list_append(sparse, val));
        assert_true(list_append(sparse, val));
        assert_true(list_append(sparse, val));
        // Simulate corrupted/NULL internal slots directly to verify gc_trace NULL guard
        object_refcount_dec(val);
        object_refcount_dec(val);
        sparse->data.v_list.elements[0] = NULL;
        sparse->data.v_list.elements[2] = NULL;

        frame_reference_object(frame, sparse);
        gc_mark();
        gc_trace();

        assert_true(sparse->is_marked);
        assert_true(val->is_marked);

        vm_free();
        assert(boot_all_freed());
    }
);

/**
 * @brief Adversarial test: gc_trace grows the internal gray_objects stack past
 * its initial capacity (8) across both wide fan-out and deep nesting.
 */
munit_case(
    RUN,
    test_trace_gray_stack_growth,
    {
        vm_new();
        frame_t *frame = vm_new_frame();

        const size_t wide_count = 20;
        object_t *wide = list_new();
        object_t *leaves[20];
        for (size_t i = 0; i < wide_count; i++)
        {
            leaves[i] = integer_new((int)i);
            assert_true(list_append(wide, leaves[i]));
        }

        // Deep chain of 20 nested lists anchored at the last leaf
        object_t *chain = leaves[0];
        for (size_t i = 0; i < 20; i++)
        {
            object_t *node = list_new();
            assert_true(list_append(node, chain));
            chain = node;
        }

        frame_reference_object(frame, wide);
        frame_reference_object(frame, chain);

        gc_mark();
        gc_trace();

        assert_true(wide->is_marked);
        for (size_t i = 0; i < wide_count; i++)
        {
            assert_true(leaves[i]->is_marked);
        }
        assert_true(chain->is_marked);

        vm_free();
        assert(boot_all_freed());
    }
);

MunitTest trace_tests[] = {
    munit_test("/vector", test_trace_vector),
    munit_test("/nested_tuples", test_trace_nested_tuples),
    munit_test("/list", test_trace_list),
    munit_test("/nested", test_trace_nested),
    munit_test("/shared_and_cyclic_reachable", test_trace_shared_and_cyclic_reachable),
    munit_test("/unreachable_cycle", test_trace_unreachable_cycle),
    munit_test("/immortals", test_trace_immortals),
    munit_test("/sparse_list_null_slots", test_trace_sparse_list_null_slots),
    munit_test("/gray_stack_growth", test_trace_gray_stack_growth),
    munit_null_test,
};
