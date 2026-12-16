/**
 * @file test_list.c
 * @brief Unit tests for dynamic list creation, appending, bounds checking,
 * element indexing, concatenation, allocation failures, and reference counting.
 */

#include "bootlib.h"
#include "munit.h"
#include "vm/gc.h"
#include "vm/vm.h"
#include "vm_objects/list.h"
#include "vm_objects/object.h"
#include "vm_objects/tuple.h"

#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>

/**
 * @brief Helper to clean up a VM in unit tests where objects are freed directly
 * by reference counting decrements.
 */
static void vm_cleanup_after_refcount(
    void
)
{
    vm_t *vm = vm_get_current();
    if (vm == NULL)
    {
        return;
    }
    if (vm->objects != NULL)
    {
        vm->objects->count = 0;
    }
    vm_free();
}

/**
 * @brief Test allocating an empty dynamic list with zero size, zero capacity,
 * and no backing buffer allocation.
 */
munit_case(
    RUN,
    test_list_new_empty,
    {
        vm_new();
        object_t *arr = list_new();

        assert_not_null(arr);
        assert_int(arr->kind, ==, LIST, "must be LIST type");
        assert_size(arr->data.v_list.size, ==, 0, "size must be 0");
        assert_size(arr->data.v_list.capacity, ==, 0, "capacity must be 0");
        assert_ptr_null(
            arr->data.v_list.elements, "empty list must not allocate buffer"
        );

        vm_free();
        assert(boot_all_freed());
    }
);

/**
 * @brief Test appending elements from an empty list across multiple resizes up
 * to 1,000 elements, verifying exact order, length, and refcount parity.
 */
munit_case(
    RUN,
    test_list_append_growth_and_order,
    {
        vm_new();
        object_t *list = list_new();
        assert_not_null(list);

        const size_t count = 1000;
        for (size_t i = 0; i < count; i++)
        {
            object_t *val = integer_new((int)i);
            assert_not_null(val);
            assert_true(list_append(list, val));
            assert_size(val->refcount, ==, 2, "list must acquire its own ref");
            object_refcount_dec(val);
            assert_size(val->refcount, ==, 1, "list must remain sole owner");
            assert_size(list->data.v_list.size, ==, i + 1);
            assert_size(list->data.v_list.capacity, >=, list->data.v_list.size);
        }

        assert_int64(object_len(list), ==, (int64_t)count);
        for (size_t i = 0; i < count; i++)
        {
            object_t *elem = list_get(list, i);
            assert_not_null(elem);
            assert_int(elem->kind, ==, INTEGER);
            assert_int(elem->data.v_int, ==, (int)i);
        }

        object_refcount_dec(list);
        vm_cleanup_after_refcount();
        assert(boot_all_freed());
    }
);

/**
 * @brief Adversarial test: list_append rejects NULL list, NULL value, and
 * non-list targets without mutating state or refcounts.
 */
munit_case(
    RUN,
    test_list_append_rejects_invalid_inputs,
    {
        vm_new();
        object_t *list = list_new();
        object_t *value = integer_new(42);
        object_t *not_list = integer_new(7);

        assert_false(list_append(NULL, value));
        assert_false(list_append(list, NULL));
        assert_false(list_append(not_list, value));

        assert_size(list->data.v_list.size, ==, 0);
        assert_size(list->data.v_list.capacity, ==, 0);
        assert_ptr_null(list->data.v_list.elements);
        assert_size(value->refcount, ==, 1, "failed append must not alter refcount");

        object_refcount_dec(not_list);
        object_refcount_dec(value);
        object_refcount_dec(list);
        vm_cleanup_after_refcount();
        assert(boot_all_freed());
    }
);

/**
 * @brief Adversarial test: list_append allocation failure on initial grow and
 * subsequent resize leaves size, capacity, existing elements, and refcounts
 * intact, and the list remains usable once memory recovers.
 */
munit_case(
    RUN,
    test_list_append_alloc_failure,
    {
        vm_new();
        object_t *list = list_new();
        object_t *extra = integer_new(999);

        // 1. Fail initial allocation from empty list
        boot_set_fail_alloc_after(0);
        assert_false(list_append(list, extra));
        assert_true(boot_fail_alloc_triggered());
        boot_set_fail_alloc_after(-1);

        assert_size(list->data.v_list.size, ==, 0);
        assert_size(list->data.v_list.capacity, ==, 0);
        assert_ptr_null(list->data.v_list.elements);
        assert_size(extra->refcount, ==, 1);

        // 2. Populate until list is completely full (size == capacity)
        assert_true(list_append(list, extra));
        size_t full_cap = list->data.v_list.capacity;
        assert_size(full_cap, >=, 1);
        for (size_t i = 1; i < full_cap; i++)
        {
            object_t *item = integer_new((int)i);
            assert_true(list_append(list, item));
            object_refcount_dec(item);
        }
        assert_size(list->data.v_list.size, ==, full_cap);

        object_t **saved_elements = list->data.v_list.elements;
        object_t *overflow_item = integer_new(777);

        // 3. Fail reallocation when growing a full list
        boot_set_fail_alloc_after(0);
        assert_false(list_append(list, overflow_item));
        assert_true(boot_fail_alloc_triggered());
        boot_set_fail_alloc_after(-1);

        assert_size(list->data.v_list.size, ==, full_cap);
        assert_size(list->data.v_list.capacity, ==, full_cap);
        assert_ptr_equal(list->data.v_list.elements, saved_elements);
        assert_size(overflow_item->refcount, ==, 1);
        assert_ptr_equal(list_get(list, 0), extra);
        for (size_t i = 1; i < full_cap; i++)
        {
            assert_int(list_get(list, i)->data.v_int, ==, (int)i);
        }

        // 4. List remains usable after recovery
        assert_true(list_append(list, overflow_item));
        assert_size(list->data.v_list.size, ==, full_cap + 1);
        assert_ptr_equal(list_get(list, full_cap), overflow_item);

        object_refcount_dec(overflow_item);
        object_refcount_dec(extra);
        object_refcount_dec(list);
        vm_cleanup_after_refcount();
        assert(boot_all_freed());
    }
);

/**
 * @brief Adversarial test: list_append rejects capacity growth near SIZE_MAX
 * without attempting a huge allocation or mutating state.
 */
munit_case(
    RUN,
    test_list_append_capacity_overflow,
    {
        vm_new();
        object_t *list = list_new();
        object_t *val = integer_new(1);

        // Simulate a full list near SIZE_MAX without allocating huge storage
        size_t huge = (SIZE_MAX / 2) + 1;
        list->data.v_list.size = huge;
        list->data.v_list.capacity = huge;

        size_t allocs_before = boot_total_alloc_count();
        assert_false(list_append(list, val));
        assert_size(
            boot_total_alloc_count(), ==, allocs_before,
            "overflow check must prevent allocation attempt"
        );
        assert_size(list->data.v_list.size, ==, huge);
        assert_size(list->data.v_list.capacity, ==, huge);
        assert_size(val->refcount, ==, 1);

        // Restore synthetic fields before teardown
        list->data.v_list.size = 0;
        list->data.v_list.capacity = 0;

        object_refcount_dec(val);
        object_refcount_dec(list);
        vm_cleanup_after_refcount();
        assert(boot_all_freed());
    }
);

/**
 * @brief Test overwriting elements within valid list index bounds.
 */
munit_case(
    RUN,
    test_list_set,
    {
        vm_new();
        object_t *obj = list_new();
        object_t *first = string_new("First");
        object_t *second = integer_new(3);
        object_t *replacement = string_new("Updated");

        assert_false(list_set(obj, 0, first));
        assert_true(list_append(obj, first));
        assert_true(list_append(obj, second));

        assert_true(list_set(obj, 0, replacement));

        assert_ptr(
            obj->data.v_list.elements[0], ==, replacement,
            "Should overwrite the first element"
        );
        assert_ptr(
            obj->data.v_list.elements[1], ==, second,
            "Should preserve the second element"
        );

        vm_free();
        assert(boot_all_freed());
    }
);

/**
 * @brief Test list_set rejection for out-of-bounds indices.
 */
munit_case(
    RUN,
    test_list_set_outside_bounds,
    {
        vm_new();
        object_t *obj = list_new();
        object_t *first = string_new("First");
        object_t *second = string_new("Second");

        assert_true(list_append(obj, first));
        assert_true(list_append(obj, second));

        assert_false(list_set(obj, 2, first));
        assert_false(list_set(obj, 100, first));
        assert_ptr(
            obj->data.v_list.elements[1], ==, second,
            "Should preserve existing elements"
        );

        vm_free();
        assert(boot_all_freed());
    }
);

/**
 * @brief Test list_set error handling for NULL pointers or non-list inputs.
 */
munit_case(
    SUBMIT,
    test_list_set_rejects_invalid_inputs,
    {
        vm_new();
        object_t *list = list_new();
        object_t *value = integer_new(3);
        object_t *not_list = integer_new(5);
        assert_true(list_append(list, value));

        assert_false(list_set(NULL, 0, value));
        assert_false(list_set(list, 0, NULL));
        assert_false(list_set(not_list, 0, value));

        vm_free();
        assert(boot_all_freed());
    }
);

/**
 * @brief Test retrieving elements from populated list slots.
 */
munit_case(
    RUN,
    test_list_get,
    {
        vm_new();
        object_t *obj = list_new();
        object_t *first = string_new("First");
        object_t *second = integer_new(3);

        assert_true(list_append(obj, first));
        assert_true(list_append(obj, second));

        object_t *retrieved_first = list_get(obj, 0);
        assert_not_null(retrieved_first, "Should find the first object");
        assert_int(retrieved_first->kind, ==, STRING, "Should be a string");
        assert_ptr(first, ==, retrieved_first, "Should be the same object");

        object_t *retrieved_second = list_get(obj, 1);
        assert_not_null(retrieved_second, "Should find the second object");
        assert_int(retrieved_second->kind, ==, INTEGER, "Should be an integer");
        assert_ptr(second, ==, retrieved_second, "Should be the same object");

        vm_free();
        assert(boot_all_freed());
    }
);

/**
 * @brief Test list_get rejection for empty list and out-of-bounds indices.
 */
munit_case(
    SUBMIT,
    test_list_get_outside_bounds,
    {
        vm_new();
        object_t *obj = list_new();
        assert_null(list_get(obj, 0), "Empty list has no valid indices");

        object_t *first = string_new("First");
        assert_true(list_append(obj, first));

        assert_null(list_get(obj, 1), "Should not access outside the list");

        vm_free();
        assert(boot_all_freed());
    }
);

/**
 * @brief Test list_get rejection for NULL or non-list inputs.
 */
munit_case(
    SUBMIT,
    test_list_get_rejects_invalid_inputs,
    {
        vm_new();
        object_t *not_list = integer_new(5);

        assert_null(list_get(NULL, 0), "Should reject NULL input");
        assert_null(list_get(not_list, 0), "Should reject non-list input");

        vm_free();
        assert(boot_all_freed());
    }
);

/**
 * @brief Test list concatenation via addition operator.
 */
munit_case(
    RUN,
    test_list_add,
    {
        vm_new();
        object_t *arr1 = list_new();
        object_t *elem1 = integer_new(10);
        object_t *elem2 = integer_new(20);
        assert_true(list_append(arr1, elem1));
        assert_true(list_append(arr1, elem2));

        object_t *arr2 = list_new();
        object_t *elem3 = integer_new(30);
        assert_true(list_append(arr2, elem3));

        object_t *res = object_add(arr1, arr2);

        assert_not_null(res);
        assert_int(res->kind, ==, LIST);
        assert_size(res->data.v_list.size, ==, 3);
        assert_int(list_get(res, 0)->data.v_int, ==, 10);
        assert_int(list_get(res, 1)->data.v_int, ==, 20);
        assert_int(list_get(res, 2)->data.v_int, ==, 30);

        vm_free();
        assert(boot_all_freed());
    }
);

/**
 * @brief Adversarial test: concatenating two empty lists produces an empty list.
 */
munit_case(
    RUN,
    test_list_add_empty_lists,
    {
        vm_new();
        object_t *arr1 = list_new();
        object_t *arr2 = list_new();

        object_t *res = object_add(arr1, arr2);
        assert_not_null(res);
        assert_int(res->kind, ==, LIST);
        assert_size(res->data.v_list.size, ==, 0);

        object_refcount_dec(res);
        object_refcount_dec(arr1);
        object_refcount_dec(arr2);
        vm_cleanup_after_refcount();
        assert(boot_all_freed());
    }
);

/**
 * @brief Adversarial test: list concatenation under heap allocation failures.
 */
munit_case(
    RUN,
    test_list_add_alloc_failure,
    {
        for (int i = 0; i < 4; i++)
        {
            vm_new();
            object_t *arr1 = list_new();
            object_t *arr2 = list_new();
            object_t *elem = integer_new(1);
            assert_true(list_append(arr1, elem));
            assert_true(list_append(arr2, elem));

            boot_set_fail_alloc_after(i);
            object_t *res = object_add(arr1, arr2);
            if (res != NULL)
            {
                assert_int(res->kind, ==, LIST);
            }
            boot_set_fail_alloc_after(-1);

            vm_free();
            assert(boot_all_freed());
        }
    }
);

/**
 * @brief Test object_len resolution on dynamic lists as they grow.
 */
munit_case(
    RUN,
    test_object_len_lists,
    {
        vm_new();
        object_t *l = list_new();
        object_t *elem = integer_new(100);

        assert_int64(object_len(l), ==, 0);
        assert_true(list_append(l, elem));
        assert_int64(object_len(l), ==, 1);
        for (size_t i = 0; i < 4; i++)
        {
            assert_true(list_append(l, elem));
        }
        assert_int64(object_len(l), ==, 5);

        vm_free();
        assert(boot_all_freed());
    }
);

/**
 * @brief Test that overwriting a list element decrements the old element's refcount.
 */
munit_case(
    SUBMIT,
    test_list_free,
    {
        vm_new();
        object_t *foo = integer_new(1);
        object_t *bar = integer_new(2);
        object_t *baz = integer_new(3);

        object_t *list = list_new();
        assert_true(list_append(list, foo));
        assert_true(list_append(list, bar));
        assert_int(foo->refcount, ==, 2, "foo is now referenced by list");
        assert_int(bar->refcount, ==, 2, "bar is now referenced by list");
        assert_int(baz->refcount, ==, 1, "baz is not yet referenced by list");

        // foo is still referenced in the list, so it should not be freed.
        object_refcount_dec(foo);
        assert(!boot_is_freed(foo));

        // Overwrite index 0 (foo) with baz. foo refcount hits 0 and is freed.
        assert_true(list_set(list, 0, baz));
        assert(boot_is_freed(foo));

        object_refcount_dec(bar);
        object_refcount_dec(baz);
        object_refcount_dec(list);

        vm_cleanup_after_refcount();
        assert(boot_all_freed());
    }
);

/**
 * @brief Test that list concatenation properly manages reference counts of
 * elements shared across lists.
 */
munit_case(
    RUN,
    test_list_add_refcount_lifecycle,
    {
        vm_new();
        object_t *elem1 = integer_new(10);
        object_t *elem2 = string_new("hello");
        object_t *elem3 = float_new(3.14f);

        object_t *list_a = list_new();
        assert_true(list_append(list_a, elem1));
        assert_true(list_append(list_a, elem2));

        object_t *list_b = list_new();
        assert_true(list_append(list_b, elem3));

        object_t *res = object_add(list_a, list_b);
        assert_not_null(res);
        assert_size(res->data.v_list.size, ==, 3);

        // Each element has 3 references: caller, source list, concatenated list
        assert_int(elem1->refcount, ==, 3);
        assert_int(elem2->refcount, ==, 3);
        assert_int(elem3->refcount, ==, 3);

        // Drop caller references
        object_refcount_dec(elem1);
        object_refcount_dec(elem2);
        object_refcount_dec(elem3);

        // Drop source lists
        object_refcount_dec(list_a);
        object_refcount_dec(list_b);

        // Elements alive solely via res (refcount == 1)
        assert_int(elem1->refcount, ==, 1);
        assert_int(elem2->refcount, ==, 1);
        assert_int(elem3->refcount, ==, 1);

        // Dropping res frees res and all 3 elements
        object_refcount_dec(res);

        vm_cleanup_after_refcount();
        assert(boot_all_freed());
    }
);

/**
 * @brief Adversarial test: list concatenation with lists holding immortals (None and
 * ()), verifying reference count parity and clean reclamation under object_refcount_dec
 * without touching singletons.
 */
munit_case(
    RUN,
    test_list_add_with_immortals_refcount_parity,
    {
        vm_new();
        object_t *none = none_get();
        object_t *t0 = tuple_new_0();
        object_t *elem1 = integer_new(10);
        object_t *elem2 = integer_new(20);

        object_t *list_a = list_new();
        assert_true(list_append(list_a, none));
        assert_true(list_append(list_a, elem1));

        object_t *list_b = list_new();
        assert_true(list_append(list_b, t0));
        assert_true(list_append(list_b, elem2));

        object_t *res = object_add(list_a, list_b);
        assert_not_null(res);
        assert_size(res->data.v_list.size, ==, 4);

        assert_ptr_equal(list_get(res, 0), none);
        assert_ptr_equal(list_get(res, 1), elem1);
        assert_ptr_equal(list_get(res, 2), t0);
        assert_ptr_equal(list_get(res, 3), elem2);

        // Mortal elements have 3 references (local var, source list, res)
        assert_int(elem1->refcount, ==, 3);
        assert_int(elem2->refcount, ==, 3);
        assert_size(none->refcount, ==, OBJECT_IMMORTAL_REFCOUNT);
        assert_size(t0->refcount, ==, OBJECT_IMMORTAL_REFCOUNT);

        // Drop local references
        object_refcount_dec(elem1);
        object_refcount_dec(elem2);

        // Drop source lists
        object_refcount_dec(list_a);
        object_refcount_dec(list_b);

        // Mortal elements alive solely via res (refcount == 1)
        assert_int(elem1->refcount, ==, 1);
        assert_int(elem2->refcount, ==, 1);

        // Drop concatenated list
        object_refcount_dec(res);

        assert(!boot_is_freed(none));
        assert(!boot_is_freed(t0));

        vm_cleanup_after_refcount();
        assert(boot_all_freed());
    }
);

/**
 * @brief Adversarial test: list_add rejects NULL and non-LIST operands cleanly.
 */
munit_case(
    RUN,
    test_list_add_rejects_invalid_inputs,
    {
        vm_new();
        object_t *list = list_new();
        object_t *num = integer_new(7);

        assert_null(list_add(NULL, list));
        assert_null(list_add(list, NULL));
        assert_null(list_add(NULL, NULL));
        assert_null(list_add(num, list));
        assert_null(list_add(list, num));

        vm_free();
        assert(boot_all_freed());
    }
);

/**
 * @brief Adversarial test: overwriting a list slot with the exact same element
 * when the list is its sole owner (refcount == 1) must not use-after-free.
 */
munit_case(
    RUN,
    test_list_set_self_assignment_refcount,
    {
        vm_new();
        object_t *list = list_new();
        object_t *elem = integer_new(42);

        assert_true(list_append(list, elem));
        // Drop local ref so list[0] is the sole owner (refcount == 1)
        object_refcount_dec(elem);
        assert_size(
            elem->refcount, ==, 1, "list must be sole owner before self-assign"
        );

        // Self-assignment must keep elem alive with refcount == 1
        assert_true(list_set(list, 0, elem));
        assert_false(boot_is_freed(elem));
        assert_size(elem->refcount, ==, 1, "refcount must remain 1 after self-assign");
        assert_int(list_get(list, 0)->data.v_int, ==, 42, "element value must survive");

        object_refcount_dec(list);
        vm_cleanup_after_refcount();
        assert(boot_all_freed());
    }
);

/**
 * @brief Test list_check predicate on NULL, non-list, and list objects.
 */
munit_case(
    RUN,
    test_list_check,
    {
        vm_new();
        object_t *list = list_new();
        object_t *num = integer_new(42);

        assert_false(list_check(NULL));
        assert_false(list_check(num));
        assert_true(list_check(list));

        vm_free();
        assert(boot_all_freed());
    }
);

/**
 * @brief Test popping elements from middle, front, and tail while preserving
 * order of remaining elements and supporting reuse after emptying.
 */
munit_case(
    RUN,
    test_list_pop_positions_and_order,
    {
        vm_new();
        object_t *list = list_new();
        object_t *items[5];
        for (int i = 0; i < 5; i++)
        {
            items[i] = integer_new((i + 1) * 10);
            assert_true(list_append(list, items[i]));
            object_refcount_dec(items[i]);
        }

        // [10, 20, 30, 40, 50] -> pop middle (index 2: 30)
        object_t *popped = list_pop(list, 2);
        assert_ptr_equal(popped, items[2]);
        assert_int(popped->data.v_int, ==, 30);
        assert_size(list->data.v_list.size, ==, 4);
        assert_ptr_equal(list_get(list, 0), items[0]);
        assert_ptr_equal(list_get(list, 1), items[1]);
        assert_ptr_equal(list_get(list, 2), items[3]);
        assert_ptr_equal(list_get(list, 3), items[4]);
        object_refcount_dec(popped);

        // [10, 20, 40, 50] -> pop front (index 0: 10)
        popped = list_pop(list, 0);
        assert_ptr_equal(popped, items[0]);
        assert_size(list->data.v_list.size, ==, 3);
        assert_ptr_equal(list_get(list, 0), items[1]);
        assert_ptr_equal(list_get(list, 1), items[3]);
        assert_ptr_equal(list_get(list, 2), items[4]);
        object_refcount_dec(popped);

        // [20, 40, 50] -> pop tail (index 2: 50)
        popped = list_pop(list, 2);
        assert_ptr_equal(popped, items[4]);
        assert_size(list->data.v_list.size, ==, 2);
        assert_ptr_equal(list_get(list, 0), items[1]);
        assert_ptr_equal(list_get(list, 1), items[3]);
        object_refcount_dec(popped);

        // Pop remaining two elements until empty
        popped = list_pop(list, 1);
        assert_ptr_equal(popped, items[3]);
        object_refcount_dec(popped);

        popped = list_pop(list, 0);
        assert_ptr_equal(popped, items[1]);
        object_refcount_dec(popped);

        assert_size(list->data.v_list.size, ==, 0);
        assert_null(list_pop(list, 0));

        // Reuse emptied list via append
        object_t *fresh = integer_new(99);
        assert_true(list_append(list, fresh));
        assert_size(list->data.v_list.size, ==, 1);
        assert_ptr_equal(list_get(list, 0), fresh);

        object_refcount_dec(fresh);
        object_refcount_dec(list);
        vm_cleanup_after_refcount();
        assert(boot_all_freed());
    }
);

/**
 * @brief Adversarial test: popping a sole-owned element transfers ownership to
 * the caller so it survives list destruction and frees only when caller drops it.
 */
munit_case(
    RUN,
    test_list_pop_transfers_ownership_sole_owner,
    {
        vm_new();
        object_t *list = list_new();
        object_t *sole = string_new("sole_owner");

        assert_true(list_append(list, sole));
        // Drop caller ref so list is the sole owner (refcount == 1)
        object_refcount_dec(sole);
        assert_size(sole->refcount, ==, 1);

        object_t *popped = list_pop(list, 0);
        assert_ptr_equal(popped, sole);
        assert_false(boot_is_freed(popped));
        assert_size(popped->refcount, ==, 1, "pop must transfer ownership intact");
        assert_size(list->data.v_list.size, ==, 0);

        // Destroying the now-empty list must not touch popped
        object_refcount_dec(list);
        assert_true(boot_is_freed(list));
        assert_false(boot_is_freed(popped));
        assert_string_equal(popped->data.v_string, "sole_owner");

        // Caller releasing its transferred ref frees popped
        object_refcount_dec(popped);
        assert_true(boot_is_freed(popped));

        vm_cleanup_after_refcount();
        assert(boot_all_freed());
    }
);

/**
 * @brief Adversarial test: list_pop rejects NULL, non-list, empty list, and
 * out-of-bounds indices without mutating existing elements or refcounts.
 */
munit_case(
    RUN,
    test_list_pop_rejects_invalid_inputs,
    {
        vm_new();
        object_t *list = list_new();
        object_t *not_list = integer_new(7);
        object_t *elem = integer_new(42);

        assert_null(list_pop(NULL, 0));
        assert_null(list_pop(not_list, 0));
        assert_null(list_pop(list, 0));

        assert_true(list_append(list, elem));
        assert_null(list_pop(list, 1));
        assert_null(list_pop(list, SIZE_MAX));

        assert_size(list->data.v_list.size, ==, 1);
        assert_ptr_equal(list_get(list, 0), elem);
        assert_size(elem->refcount, ==, 2);

        object_refcount_dec(elem);
        object_refcount_dec(not_list);
        object_refcount_dec(list);
        vm_cleanup_after_refcount();
        assert(boot_all_freed());
    }
);

/**
 * @brief Adversarial test: popping an immortal (None) and breaking a
 * self-referential list cycle via list_pop.
 */
munit_case(
    RUN,
    test_list_pop_immortal_and_self_cycle,
    {
        vm_new();
        object_t *none = none_get();
        object_t *list = list_new();

        assert_true(list_append(list, none));
        assert_true(list_append(list, list));
        assert_size(list->refcount, ==, 2);

        object_t *popped_none = list_pop(list, 0);
        assert_ptr_equal(popped_none, none);
        assert_size(none->refcount, ==, OBJECT_IMMORTAL_REFCOUNT);
        object_refcount_dec(popped_none);
        assert_false(boot_is_freed(none));

        // Popping self breaks the cycle and transfers the self-reference back
        object_t *popped_self = list_pop(list, 0);
        assert_ptr_equal(popped_self, list);
        assert_size(list->refcount, ==, 2);
        assert_size(list->data.v_list.size, ==, 0);

        // Dropping both caller handles frees list purely via refcount
        object_refcount_dec(popped_self);
        assert_false(boot_is_freed(list));
        object_refcount_dec(list);
        assert_true(boot_is_freed(list));

        vm_cleanup_after_refcount();
        assert(boot_all_freed());
    }
);

/**
 * @brief Adversarial test: list_pop_tail handles NULL, non-list, empty list,
 * and LIFO tail popping with ownership transfer.
 */
munit_case(
    RUN,
    test_list_pop_tail,
    {
        vm_new();
        object_t *list = list_new();
        object_t *not_list = integer_new(7);

        assert_null(list_pop_tail(NULL));
        assert_null(list_pop_tail(not_list));
        assert_null(list_pop_tail(list));

        object_t *a = integer_new(10);
        object_t *b = integer_new(20);
        object_t *c = integer_new(30);
        assert_true(list_append(list, a));
        assert_true(list_append(list, b));
        assert_true(list_append(list, c));
        object_refcount_dec(a);
        object_refcount_dec(b);
        object_refcount_dec(c);

        object_t *p1 = list_pop_tail(list);
        assert_ptr_equal(p1, c);
        assert_size(p1->refcount, ==, 1);
        assert_size(list->data.v_list.size, ==, 2);

        object_t *p2 = list_pop_tail(list);
        assert_ptr_equal(p2, b);
        assert_size(p2->refcount, ==, 1);
        assert_size(list->data.v_list.size, ==, 1);

        object_t *p3 = list_pop_tail(list);
        assert_ptr_equal(p3, a);
        assert_size(p3->refcount, ==, 1);
        assert_size(list->data.v_list.size, ==, 0);

        assert_null(list_pop_tail(list));

        object_refcount_dec(p1);
        object_refcount_dec(p2);
        object_refcount_dec(p3);
        object_refcount_dec(not_list);
        object_refcount_dec(list);
        vm_cleanup_after_refcount();
        assert(boot_all_freed());
    }
);

/**
 * @brief Test inserting elements at empty, front, middle, and tail positions,
 * including across capacity resizes, preserving order and refcount parity.
 */
munit_case(
    RUN,
    test_list_insert_positions_and_order,
    {
        vm_new();
        object_t *list = list_new();
        object_t *a = integer_new(10);
        object_t *b = integer_new(20);
        object_t *c = integer_new(30);
        object_t *d = integer_new(40);

        // Insert into empty list at index 0 -> [20]
        assert_true(list_insert(list, 0, b));
        assert_size(b->refcount, ==, 2);
        assert_size(list->data.v_list.size, ==, 1);
        assert_ptr_equal(list_get(list, 0), b);

        // Insert at front (index 0) -> [10, 20]
        assert_true(list_insert(list, 0, a));
        assert_size(list->data.v_list.size, ==, 2);
        assert_ptr_equal(list_get(list, 0), a);
        assert_ptr_equal(list_get(list, 1), b);

        // Insert at tail (index == size) -> [10, 20, 40]
        assert_true(list_insert(list, 2, d));
        assert_size(list->data.v_list.size, ==, 3);
        assert_ptr_equal(list_get(list, 2), d);

        // Insert in middle (index 2) -> [10, 20, 30, 40]
        assert_true(list_insert(list, 2, c));
        assert_size(list->data.v_list.size, ==, 4);
        assert_ptr_equal(list_get(list, 0), a);
        assert_ptr_equal(list_get(list, 1), b);
        assert_ptr_equal(list_get(list, 2), c);
        assert_ptr_equal(list_get(list, 3), d);

        // Repeatedly insert at front across capacity growth (8 -> 16)
        for (int i = 0; i < 10; i++)
        {
            object_t *val = integer_new(100 + i);
            assert_true(list_insert(list, 0, val));
            object_refcount_dec(val);
        }
        assert_size(list->data.v_list.size, ==, 14);
        assert_int(list_get(list, 0)->data.v_int, ==, 109);
        assert_int(list_get(list, 9)->data.v_int, ==, 100);
        assert_ptr_equal(list_get(list, 10), a);
        assert_ptr_equal(list_get(list, 11), b);
        assert_ptr_equal(list_get(list, 12), c);
        assert_ptr_equal(list_get(list, 13), d);

        object_refcount_dec(a);
        object_refcount_dec(b);
        object_refcount_dec(c);
        object_refcount_dec(d);
        object_refcount_dec(list);
        vm_cleanup_after_refcount();
        assert(boot_all_freed());
    }
);

/**
 * @brief Adversarial test: list_insert rejects NULL list, NULL value, non-list,
 * and out-of-bounds indices without mutating state or refcounts.
 */
munit_case(
    RUN,
    test_list_insert_rejects_invalid_inputs,
    {
        vm_new();
        object_t *list = list_new();
        object_t *not_list = integer_new(7);
        object_t *val = integer_new(42);

        assert_false(list_insert(NULL, 0, val));
        assert_false(list_insert(not_list, 0, val));
        assert_false(list_insert(list, 0, NULL));
        assert_false(list_insert(list, 1, val));
        assert_false(list_insert(list, SIZE_MAX, val));

        assert_size(list->data.v_list.size, ==, 0);
        assert_size(val->refcount, ==, 1);

        assert_true(list_insert(list, 0, val));
        assert_false(list_insert(list, 2, val));
        assert_size(list->data.v_list.size, ==, 1);
        assert_size(val->refcount, ==, 2);

        object_refcount_dec(val);
        object_refcount_dec(not_list);
        object_refcount_dec(list);
        vm_cleanup_after_refcount();
        assert(boot_all_freed());
    }
);

/**
 * @brief Adversarial test: list_insert allocation failure on empty and full
 * lists leaves size, capacity, order, and refcounts untouched.
 */
munit_case(
    RUN,
    test_list_insert_alloc_failure,
    {
        vm_new();
        object_t *list = list_new();
        object_t *extra = integer_new(999);

        // 1. Fail initial grow on empty list
        boot_set_fail_alloc_after(0);
        assert_false(list_insert(list, 0, extra));
        assert_true(boot_fail_alloc_triggered());
        boot_set_fail_alloc_after(-1);

        assert_size(list->data.v_list.size, ==, 0);
        assert_size(list->data.v_list.capacity, ==, 0);
        assert_ptr_null(list->data.v_list.elements);
        assert_size(extra->refcount, ==, 1);

        // 2. Fill list to exact capacity
        assert_true(list_append(list, extra));
        size_t full_cap = list->data.v_list.capacity;
        for (size_t i = 1; i < full_cap; i++)
        {
            object_t *item = integer_new((int)i);
            assert_true(list_append(list, item));
            object_refcount_dec(item);
        }
        assert_size(list->data.v_list.size, ==, full_cap);

        object_t **saved_elements = list->data.v_list.elements;
        object_t *front_item = integer_new(555);

        // 3. Fail reallocation on front insert of full list
        boot_set_fail_alloc_after(0);
        assert_false(list_insert(list, 0, front_item));
        assert_true(boot_fail_alloc_triggered());
        boot_set_fail_alloc_after(-1);

        assert_size(list->data.v_list.size, ==, full_cap);
        assert_size(list->data.v_list.capacity, ==, full_cap);
        assert_ptr_equal(list->data.v_list.elements, saved_elements);
        assert_size(front_item->refcount, ==, 1);
        assert_ptr_equal(list_get(list, 0), extra);
        for (size_t i = 1; i < full_cap; i++)
        {
            assert_int(list_get(list, i)->data.v_int, ==, (int)i);
        }

        // 4. List remains usable after recovery
        assert_true(list_insert(list, 0, front_item));
        assert_size(list->data.v_list.size, ==, full_cap + 1);
        assert_ptr_equal(list_get(list, 0), front_item);
        assert_ptr_equal(list_get(list, 1), extra);

        object_refcount_dec(front_item);
        object_refcount_dec(extra);
        object_refcount_dec(list);
        vm_cleanup_after_refcount();
        assert(boot_all_freed());
    }
);

/**
 * @brief Adversarial test: list_insert rejects capacity growth near SIZE_MAX
 * without attempting a huge allocation or mutating state.
 */
munit_case(
    RUN,
    test_list_insert_capacity_overflow,
    {
        vm_new();
        object_t *list = list_new();
        object_t *val = integer_new(1);

        size_t huge = (SIZE_MAX / 2) + 1;
        list->data.v_list.size = huge;
        list->data.v_list.capacity = huge;

        size_t allocs_before = boot_total_alloc_count();
        assert_false(list_insert(list, 0, val));
        assert_size(boot_total_alloc_count(), ==, allocs_before);
        assert_size(list->data.v_list.size, ==, huge);
        assert_size(list->data.v_list.capacity, ==, huge);
        assert_size(val->refcount, ==, 1);

        list->data.v_list.size = 0;
        list->data.v_list.capacity = 0;

        object_refcount_dec(val);
        object_refcount_dec(list);
        vm_cleanup_after_refcount();
        assert(boot_all_freed());
    }
);

/**
 * @brief Adversarial test: byte-size multiplication overflow (where doubled
 * element count fits in size_t, but count * sizeof(object_t *) would overflow)
 * is rejected without attempting allocation or mutating list state.
 */
munit_case(
    RUN,
    test_list_byte_size_overflow,
    {
        vm_new();
        object_t *list = list_new();
        object_t *val = integer_new(1);

        // Doubled count fits in size_t, but multiplying by sizeof(object_t *) overflows
        size_t cap = (SIZE_MAX / sizeof(object_t *) / 2) + 1;
        list->data.v_list.size = cap;
        list->data.v_list.capacity = cap;

        size_t allocs_before = boot_total_alloc_count();
        assert_false(list_append(list, val));
        assert_false(list_insert(list, 0, val));
        assert_size(
            boot_total_alloc_count(), ==, allocs_before,
            "byte-size overflow check must prevent allocation attempt"
        );
        assert_size(list->data.v_list.size, ==, cap);
        assert_size(list->data.v_list.capacity, ==, cap);
        assert_size(val->refcount, ==, 1);

        list->data.v_list.size = 0;
        list->data.v_list.capacity = 0;

        object_refcount_dec(val);
        object_refcount_dec(list);
        vm_cleanup_after_refcount();
        assert(boot_all_freed());
    }
);

/**
 * @brief Helper verifying list structural invariants against a reference oracle.
 *
 * @param list The dynamic list object under test.
 * @param oracle Array of expected object pointers.
 * @param expected_len Expected logical length.
 */
static void assert_list_matches_oracle(
    object_t *list,
    object_t *const *oracle,
    size_t expected_len
)
{
    assert_size(list->data.v_list.size, ==, expected_len);
    assert_size(list->data.v_list.capacity, >=, expected_len);
    assert_int64(object_len(list), ==, (int64_t)expected_len);
    assert_null(list_get(list, expected_len));
    for (size_t i = 0; i < expected_len; i++)
    {
        object_t *got = list_get(list, i);
        assert_not_null(got);
        assert_ptr_equal(got, oracle[i]);
    }
}

/**
 * @brief Adversarial test: interleaved append, insert (front/mid/tail), set,
 * pop (front/mid/tail), and pop_tail across multiple growth cycles verified
 * step-by-step against a reference array oracle.
 */
munit_case(
    RUN,
    test_list_interleaved_mutation_oracle,
    {
        vm_new();
        object_t *list = list_new();
        object_t *oracle[64];
        size_t len = 0;

        // 1. Interleave appends and front/mid inserts up to 36 elements
        for (int step = 0; step < 36; step++)
        {
            object_t *v = integer_new(step);
            size_t pos = 0;
            if (step % 3 == 0)
            {
                assert_true(list_append(list, v));
                pos = len;
            }
            else if (step % 3 == 1)
            {
                pos = 0;
                assert_true(list_insert(list, pos, v));
            }
            else
            {
                pos = len / 2;
                assert_true(list_insert(list, pos, v));
            }
            object_refcount_dec(v);

            for (size_t k = len; k > pos; k--)
            {
                oracle[k] = oracle[k - 1];
            }
            oracle[pos] = v;
            len++;
            assert_list_matches_oracle(list, oracle, len);
        }

        // 2. Overwrite several slots with list_set
        for (size_t idx = 0; idx < len; idx += 5)
        {
            object_t *rep = integer_new(1000 + (int)idx);
            assert_true(list_set(list, idx, rep));
            object_refcount_dec(rep);
            oracle[idx] = rep;
            assert_list_matches_oracle(list, oracle, len);
        }

        // 3. Interleave front pop, mid pop, and pop_tail down to empty
        int pop_mode = 0;
        while (len > 0)
        {
            size_t pos = 0;
            object_t *popped = NULL;
            if (pop_mode % 3 == 0)
            {
                pos = 0;
                popped = list_pop(list, pos);
            }
            else if (pop_mode % 3 == 1)
            {
                pos = len / 2;
                popped = list_pop(list, pos);
            }
            else
            {
                pos = len - 1;
                popped = list_pop_tail(list);
            }
            pop_mode++;

            assert_ptr_equal(popped, oracle[pos]);
            assert_size(popped->refcount, ==, 1);
            object_refcount_dec(popped);
            assert_true(boot_is_freed(popped));

            for (size_t k = pos; k + 1 < len; k++)
            {
                oracle[k] = oracle[k + 1];
            }
            len--;
            assert_list_matches_oracle(list, oracle, len);
        }

        // 4. Re-populate emptied list via insert and append
        for (int i = 0; i < 12; i++)
        {
            object_t *v = integer_new(2000 + i);
            assert_true(list_insert(list, (size_t)i / 2, v));
            object_refcount_dec(v);
        }
        assert_size(list->data.v_list.size, ==, 12);

        object_refcount_dec(list);
        vm_cleanup_after_refcount();
        assert(boot_all_freed());
    }
);

/**
 * @brief Adversarial test: storing the same object multiple times across append,
 * insert, set, and pop maintains exact reference count parity.
 */
munit_case(
    RUN,
    test_list_duplicate_element_refcount_parity,
    {
        vm_new();
        object_t *list = list_new();
        object_t *shared = string_new("shared_value");
        object_t *other = integer_new(7);

        // Append and insert the exact same object 4 times
        assert_true(list_append(list, shared));
        assert_true(list_insert(list, 0, shared));
        assert_true(list_insert(list, 1, shared));
        assert_true(list_insert(list, 3, shared));
        assert_size(shared->refcount, ==, 5, "caller + 4 list slots");

        // Drop caller ref -> 4 refs remain inside list
        object_refcount_dec(shared);
        assert_size(shared->refcount, ==, 4);

        // Overwrite slot 1 with other -> shared drops to 3
        assert_true(list_set(list, 1, other));
        assert_size(shared->refcount, ==, 3);
        object_refcount_dec(other);

        // Pop slot 0 (shared): ownership transfers, refcount stays 3 until dropped
        object_t *p0 = list_pop(list, 0);
        assert_ptr_equal(p0, shared);
        assert_size(shared->refcount, ==, 3);
        object_refcount_dec(p0);
        assert_size(shared->refcount, ==, 2);

        // Pop tail (shared): drops to 1 after caller drops popped ref
        object_t *pt = list_pop_tail(list);
        assert_ptr_equal(pt, shared);
        object_refcount_dec(pt);
        assert_size(shared->refcount, ==, 1);
        assert_false(boot_is_freed(shared));

        // Dropping list frees the last remaining reference to shared and other
        object_refcount_dec(list);
        assert_true(boot_is_freed(shared));
        assert_true(boot_is_freed(other));

        vm_cleanup_after_refcount();
        assert(boot_all_freed());
    }
);

/**
 * @brief Adversarial test: GC reclaims a mutual reference cycle between two
 * dynamically grown lists while preserving a rooted live escape with exact
 * refcount adjustment.
 */
munit_case(
    RUN,
    test_list_grown_cycle_gc_collection,
    {
        vm_new();
        frame_t *frame = vm_new_frame();
        object_t *live_escape = string_new("survivor");
        frame_reference_object(frame, live_escape);

        object_t *a = list_new();
        object_t *b = list_new();

        // Grow both lists well past initial capacity
        for (int i = 0; i < 20; i++)
        {
            object_t *va = integer_new(i);
            object_t *vb = integer_new(100 + i);
            assert_true(list_append(a, va));
            assert_true(list_append(b, vb));
            object_refcount_dec(va);
            object_refcount_dec(vb);
        }

        // Form mutual cycle via front insert and attach live_escape
        assert_true(list_insert(a, 0, b));
        assert_true(list_insert(b, 0, a));
        assert_true(list_insert(a, 5, live_escape));

        // Pop a few elements to ensure shifted buffers still trace/sweep cleanly
        object_t *p = list_pop(b, 3);
        assert_not_null(p);
        object_refcount_dec(p);

        // Drop local handles so cycle is unrooted; live_escape held by frame + a
        object_refcount_dec(live_escape);
        object_refcount_dec(a);
        object_refcount_dec(b);
        assert_size(live_escape->refcount, ==, 2);

        gc_collect();

        assert_true(boot_is_freed(a));
        assert_true(boot_is_freed(b));
        assert_false(boot_is_freed(live_escape));
        assert_size(live_escape->refcount, ==, 1);

        frame_free(vm_frame_pop());
        vm_free();
        assert(boot_all_freed());
    }
);

MunitTest list_tests[] = {
    munit_test("/list_new_empty", test_list_new_empty),
    munit_test("/list_check", test_list_check),
    munit_test("/list_append_growth_and_order", test_list_append_growth_and_order),
    munit_test("/list_append_invalid", test_list_append_rejects_invalid_inputs),
    munit_test("/list_append_alloc_failure", test_list_append_alloc_failure),
    munit_test("/list_append_capacity_overflow", test_list_append_capacity_overflow),
    munit_test("/list_pop_positions_and_order", test_list_pop_positions_and_order),
    munit_test(
        "/list_pop_transfers_ownership_sole_owner",
        test_list_pop_transfers_ownership_sole_owner
    ),
    munit_test("/list_pop_invalid", test_list_pop_rejects_invalid_inputs),
    munit_test(
        "/list_pop_immortal_and_self_cycle",
        test_list_pop_immortal_and_self_cycle
    ),
    munit_test("/list_pop_tail", test_list_pop_tail),
    munit_test(
        "/list_insert_positions_and_order",
        test_list_insert_positions_and_order
    ),
    munit_test("/list_insert_invalid", test_list_insert_rejects_invalid_inputs),
    munit_test("/list_insert_alloc_failure", test_list_insert_alloc_failure),
    munit_test("/list_insert_capacity_overflow", test_list_insert_capacity_overflow),
    munit_test("/list_byte_size_overflow", test_list_byte_size_overflow),
    munit_test(
        "/list_interleaved_mutation_oracle",
        test_list_interleaved_mutation_oracle
    ),
    munit_test(
        "/list_duplicate_element_refcount_parity",
        test_list_duplicate_element_refcount_parity
    ),
    munit_test("/list_grown_cycle_gc_collection", test_list_grown_cycle_gc_collection),
    munit_test("/list_set", test_list_set),
    munit_test("/list_set_outside", test_list_set_outside_bounds),
    munit_test("/list_set_invalid", test_list_set_rejects_invalid_inputs),
    munit_test("/list_get", test_list_get),
    munit_test("/list_get_outside", test_list_get_outside_bounds),
    munit_test("/list_get_invalid", test_list_get_rejects_invalid_inputs),
    munit_test("/list_add", test_list_add),
    munit_test("/list_add_empty_lists", test_list_add_empty_lists),
    munit_test("/list_add_invalid", test_list_add_rejects_invalid_inputs),
    munit_test("/list_add_alloc_failure", test_list_add_alloc_failure),
    munit_test("/len_lists", test_object_len_lists),
    munit_test("/list_set_self_assignment", test_list_set_self_assignment_refcount),
    munit_test("/list_free", test_list_free),
    munit_test("/list_add_refcount_lifecycle", test_list_add_refcount_lifecycle),
    munit_test(
        "/list_add_with_immortals_refcount_parity",
        test_list_add_with_immortals_refcount_parity
    ),
    munit_null_test,
};
