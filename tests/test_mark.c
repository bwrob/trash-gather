/**
 * @file test_mark.c
 * @brief Unit tests for garbage collector root marking phase across single and
 * multiple stack frames.
 */

#include "bootlib.h"
#include "munit.h"
#include "vm/gc.h"
#include "vm/vm.h"
#include "vm_objects/object.h"

#include <stdio.h>
#include <stdlib.h>

/**
 * @brief Test root marking behavior for objects referenced within a single
 * stack frame.
 */
munit_case(
    RUN,
    test_single_frame,
    {
        vm_new();
        frame_t *frame = vm_new_frame();

        object_t *teej_skill = integer_new(420);
        object_t *lane_skill = string_new("issues");

        gc_mark();
        // should not be marked because not in frame
        assert_false(teej_skill->is_marked);
        assert_false(lane_skill->is_marked);

        frame_reference_object(frame, teej_skill);
        frame_reference_object(frame, lane_skill);

        // after adding and marking, should be marked
        gc_mark();
        assert_true(teej_skill->is_marked);
        assert_true(lane_skill->is_marked);

        vm_free();
        assert(boot_all_freed());
    }
);

/**
 * @brief Test root marking behavior across multiple stack frames.
 */
munit_case(
    SUBMIT,
    test_multi_frame,
    {
        vm_new();
        frame_t *frame = vm_new_frame();
        frame_t *frame2 = vm_new_frame();

        object_t *teej_skill = integer_new(420);
        object_t *lane_skill = string_new("issues");
        object_t *prime_skill = string_new("infinite");

        frame_reference_object(frame, teej_skill);
        frame_reference_object(frame, lane_skill);
        frame_reference_object(frame2, prime_skill);
        gc_mark();

        assert_true(teej_skill->is_marked);
        assert_true(lane_skill->is_marked);
        assert_true(prime_skill->is_marked);
        vm_free();
        assert(boot_all_freed());
    }
);

/**
 * @brief Adversarial test: gc_mark on an empty VM (no frames) and on a frame
 * containing only immortal singletons leaves immortals unmarked.
 */
munit_case(
    RUN,
    test_mark_empty_and_immortals_only,
    {
        vm_new();

        // No frames yet
        gc_mark();

        frame_t *frame = vm_new_frame();
        object_t *none = none_get();
        object_t *t0 = tuple_new_0();
        frame_reference_object(frame, none);
        frame_reference_object(frame, t0);

        gc_mark();
        assert_false(none->is_marked);
        assert_false(t0->is_marked);

        vm_free();
        assert(boot_all_freed());
    }
);

MunitTest mark_tests[] = {
    munit_test("/single_frame", test_single_frame),
    munit_test("/multi_frame", test_multi_frame),
    munit_test("/empty_and_immortals_only", test_mark_empty_and_immortals_only),
    munit_null_test,
};
