/**
 * @file test_trace.c
 * @brief Unit tests for garbage collector pointer graph tracing phase across
 * vectors, lists, nested graphs, and unreachable cycles.
 */

#include "bootlib.h"
#include "munit.h"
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
        vm_mark();
        assert_true(vector->is_marked);
        assert_false(x->is_marked);
        assert_false(y->is_marked);
        assert_false(z->is_marked);

        // After tracing, the contents should be marked
        vm_trace();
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
        vm_mark();
        assert_true(outer->is_marked);
        assert_false(inner->is_marked);
        assert_false(val1->is_marked);
        assert_false(val2->is_marked);
        assert_false(val3->is_marked);

        vm_trace();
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

        object_t *devs = list_new(2);
        object_t *lane = string_new("Lane");
        object_t *teej = string_new("Teej");
        list_set(devs, 0, lane);
        list_set(devs, 1, teej);

        // nothing is marked
        assert_false(devs->is_marked);
        assert_false(lane->is_marked);
        assert_false(teej->is_marked);

        // After referencing and marking, the
        // list should be marked, but not the contents
        frame_reference_object(frame, devs);
        vm_mark();
        assert_true(devs->is_marked);
        assert_false(lane->is_marked);
        assert_false(teej->is_marked);

        // After tracing, the contents should be marked
        vm_trace();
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

        object_t *bootdevs = list_new(2);
        object_t *lane = string_new("Lane");
        object_t *hunter = string_new("Hunter");
        list_set(bootdevs, 0, lane);
        list_set(bootdevs, 1, hunter);

        object_t *terminaldevs = list_new(4);
        object_t *prime = string_new("Prime");
        object_t *teej = string_new("Teej");
        object_t *dax = string_new("Dax");
        object_t *adam = string_new("Adam");
        list_set(terminaldevs, 0, prime);
        list_set(terminaldevs, 1, teej);
        list_set(terminaldevs, 2, dax);
        list_set(terminaldevs, 3, adam);

        object_t *alldevs = list_new(2);
        list_set(alldevs, 0, bootdevs);
        list_set(alldevs, 1, terminaldevs);

        frame_reference_object(frame, alldevs);
        vm_mark();
        vm_trace();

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
 * @brief Test that trace_mark_object skips pushing objects that are already
 * marked.
 */
munit_case(
    SUBMIT,
    test_trace_mark_object_already_marked,
    {
        vm_new();
        ptr_stack_t *gray_objects = stack_new(8);
        object_t *obj = integer_new(7);

        assert_not_null(gray_objects, "must allocate gray object stack");
        assert_not_null(obj, "must allocate object");

        obj->is_marked = true;
        trace_mark_object(obj, gray_objects);

        assert_size(
            gray_objects->count, ==, 0, "already-marked objects must not be pushed"
        );

        stack_free(gray_objects);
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
        object_t *unreachable = list_new(1);

        list_set(unreachable, 0, unreachable);

        vm_mark();
        vm_trace();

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
        vm_mark();
        assert_true(container->is_marked);
        assert_false(none->is_marked);
        assert_false(t0->is_marked);

        vm_trace();
        assert_true(container->is_marked);
        assert_false(none->is_marked);
        assert_false(t0->is_marked);

        vm_free();
        assert(boot_all_freed());
    }
);

/**
 * @brief Adversarial test: trace_blacken_object and trace_mark_object safely
 * handle NULL pointers without crashing.
 */
munit_case(
    RUN,
    test_trace_null_safety,
    {
        vm_new();
        ptr_stack_t *gray_objects = stack_new(8);

        trace_blacken_object(NULL, gray_objects);
        trace_mark_object(NULL, gray_objects);
        assert_size(gray_objects->count, ==, 0);

        stack_free(gray_objects);
        vm_free();
        assert(boot_all_freed());
    }
);

MunitTest trace_tests[] = {
    munit_test("/vector", test_trace_vector),
    munit_test("/nested_tuples", test_trace_nested_tuples),
    munit_test("/list", test_trace_list),
    munit_test("/nested", test_trace_nested),
    munit_test("/mark_already_marked", test_trace_mark_object_already_marked),
    munit_test("/unreachable_cycle", test_trace_unreachable_cycle),
    munit_test("/immortals", test_trace_immortals),
    munit_test("/null_safety", test_trace_null_safety),
    munit_null_test,
};
