/**
 * @file test_stack.c
 * @brief Unit tests for generic pointer stack allocation, dynamic capacity
 * doubling, heterogenous push/pop, and memory safety.
 */

#include "bootlib.h"
#include "munit.h"
#include "vm/stack.h"

#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

/**
 * @brief Helper pushing mixed pointer and cast int values onto a stack.
 * @param s Target stack instance.
 */
static void scary_double_push(
    ptr_stack_t *s
)
{
    stack_push(s, (void *)(uintptr_t)1337);
    int *p = malloc(sizeof(int));
    *p = 1024;
    stack_push(s, p);
}

/**
 * @brief Helper pushing dynamically allocated float and string pointers onto a
 * stack.
 * @param s Target stack instance.
 */
static void stack_push_multiple_types(
    ptr_stack_t *s
)
{
    float *f = malloc(sizeof(float));
    *f = 3.14f;
    stack_push(s, f);

    char *str = malloc(28 * sizeof(char));
    strcpy(str, "lang is blazingly slow!");
    stack_push(s, str);
}

/**
 * @brief Test creating a small stack instance with initial capacity.
 */
munit_case(
    RUN,
    create_stack_small,
    {
        ptr_stack_t *s = stack_new(3);
        assert_int(s->capacity, ==, 3, "Sets capacity to 3");
        assert_int(s->count, ==, 0, "No elements in the stack yet");
        assert_ptr_not_null(s->data, "Allocates the stack data");

        stack_free(s);
        assert(boot_all_freed());
    }
);

/**
 * @brief Test creating a stack with zero capacity returns NULL.
 */
munit_case(
    RUN,
    create_stack_zero_capacity,
    {
        ptr_stack_t *s = stack_new(0);
        assert_null(s);
        assert_null(stack_new(SIZE_MAX));
        assert(boot_all_freed());
    }
);

/**
 * @brief Test creating a large stack instance with high initial capacity.
 */
munit_case(
    SUBMIT,
    create_stack_large,
    {
        ptr_stack_t *s = stack_new(100);
        assert_int(s->capacity, ==, 100, "Sets capacity to 100");
        assert_int(s->count, ==, 0, "No elements in the stack yet");
        assert_ptr_not_null(s->data, "Allocates the stack data");

        stack_free(s);
        assert(boot_all_freed());
    }
);

/**
 * @brief Test verifying total allocation byte size of stack structure and
 * backing list.
 */
munit_case(
    SUBMIT,
    create_stack_allocation_size,
    {
        size_t capacity = 5;
        ptr_stack_t *s = stack_new(capacity);
        assert_int(s->capacity, ==, capacity, "Sets capacity to 5");
        assert_int(s->count, ==, 0, "No elements in the stack yet");
        assert_ptr_not_null(s->data, "Allocates the stack data");
        assert_size(
            boot_alloc_size(), ==, sizeof(ptr_stack_t) + (capacity * sizeof(void *)),
            "Allocates memory for one stack and the stack data"
        );

        stack_free(s);
        assert(boot_all_freed());
    }
);

/**
 * @brief Test basic stack push operation within initial capacity bounds.
 */
munit_case(
    RUN,
    push_stack,
    {
        ptr_stack_t *s = stack_new(2);
        assert_ptr_not_null(s, "Must allocate a new stack");

        assert_int(s->capacity, ==, 2, "Sets capacity to 2");
        assert_int(s->count, ==, 0, "No elements in the stack yet");
        assert_ptr_not_null(s->data, "Allocates the stack data");

        int a = 1;

        stack_push(s, &a);
        stack_push(s, &a);

        assert_int(s->capacity, ==, 2, "Sets capacity to 2");
        assert_int(s->count, ==, 2, "2 elements in the stack");
        assert_ptr_equal(s->data[0], &a, "element inserted into stack");

        stack_free(s);
        assert(boot_all_freed());
    }
);

/**
 * @brief Test dynamic capacity doubling when pushing beyond capacity limit.
 */
munit_case(
    RUN,
    push_double_capacity,
    {
        ptr_stack_t *s = stack_new(2);
        assert_ptr_not_null(s, "Must allocate a new stack");

        assert_int(s->capacity, ==, 2, "Sets capacity to 2");
        assert_int(s->count, ==, 0, "No elements in the stack yet");
        assert_ptr_not_null(s->data, "Allocates the stack data");

        size_t reallocs_before = boot_realloc_count();
        int a = 1;

        stack_push(s, &a);
        stack_push(s, &a);

        assert_int(s->capacity, ==, 2, "Sets capacity to 2");
        assert_int(s->count, ==, 2, "2 elements in the stack");

        stack_push(s, &a);
        assert_int(s->capacity, ==, 8, "Capacity grows to MIN_CAPACITY (8)");
        assert_int(s->count, ==, 3, "3 elements in the stack");

        assert_size(
            boot_last_realloc_size(), ==, 8 * sizeof(void *),
            "realloc requested MIN_CAPACITY size"
        );
        assert_size(
            boot_realloc_count() - reallocs_before, ==, 1,
            "Must reallocate once on first growth"
        );

        for (int i = 3; i < 9; i++)
        {
            assert_true(stack_push(s, &a));
        }
        assert_int(s->capacity, ==, 16, "Capacity doubles from 8 to 16");
        assert_int(s->count, ==, 9, "9 elements in the stack");
        assert_size(
            boot_last_realloc_size(), ==, 16 * sizeof(void *),
            "realloc requested doubled size"
        );
        assert_size(
            boot_realloc_count() - reallocs_before, ==, 2,
            "Must reallocate twice total across both growths"
        );

        stack_free(s);
        assert(boot_all_freed());
    }
);

/**
 * @brief Test order preservation when pushing multiple distinct elements.
 */
munit_case(
    SUBMIT,
    push_multiple_values,
    {
        ptr_stack_t *s = stack_new(2);
        assert_ptr_not_null(s, "Must allocate a new stack");

        int one = 1;
        int two = 2;
        int three = 3;

        stack_push(s, &one);
        stack_push(s, &two);
        stack_push(s, &three);

        assert_int(s->capacity, ==, 8, "Capacity grows to MIN_CAPACITY (8)");
        assert_int(s->count, ==, 3, "3 elements in the stack");
        assert_ptr_equal(s->data[0], &one, "first element is preserved");
        assert_ptr_equal(s->data[1], &two, "second element is preserved");
        assert_ptr_equal(s->data[2], &three, "third element is inserted");

        stack_free(s);
        assert(boot_all_freed());
    }
);

/**
 * @brief Test LIFO (last-in, first-out) popping behavior.
 */
munit_case(
    RUN,
    pop_stack,
    {
        ptr_stack_t *s = stack_new(2);
        assert_ptr_not_null(s, "Must allocate a new stack");

        assert_int(s->capacity, ==, 2, "Sets capacity to 2");
        assert_int(s->count, ==, 0, "No elements in the stack yet");
        assert_ptr_not_null(s->data, "Allocates the stack data");

        int one = 1;
        int two = 2;
        int three = 3;

        stack_push(s, &one);
        stack_push(s, &two);

        assert_int(s->capacity, ==, 2, "Sets capacity to 2");
        assert_int(s->count, ==, 2, "2 elements in the stack");

        stack_push(s, &three);
        assert_int(s->capacity, ==, 8, "Capacity grows to MIN_CAPACITY (8)");
        assert_int(s->count, ==, 3, "3 elements in the stack");

        int *popped = stack_pop(s);
        assert_int(*popped, ==, three, "Should pop the last element");

        popped = stack_pop(s);
        assert_int(*popped, ==, two, "Should pop the last element");

        popped = stack_pop(s);
        assert_int(*popped, ==, one, "Should pop the only remaining element");

        popped = stack_pop(s);
        assert_null(popped, "No remaining elements");

        stack_free(s);
        assert(boot_all_freed());
    }
);

/**
 * @brief Test pop safety when stack is completely empty.
 */
munit_case(
    SUBMIT,
    pop_stack_empty,
    {
        ptr_stack_t *s = stack_new(2);
        assert_ptr_not_null(s, "Must allocate a new stack");

        assert_int(s->capacity, ==, 2, "Sets capacity to 2");
        assert_int(s->count, ==, 0, "No elements in the stack yet");
        assert_ptr_not_null(s->data, "Allocates the stack data");

        int *popped = stack_pop(s);
        assert_null(popped, "Should return null when popping an empty stack");

        stack_free(s);
        assert(boot_all_freed());
    }
);

/**
 * @brief Test pushing heterogenous pointer and integer value types onto stack.
 */
munit_case(
    RUN,
    heterogenous_stack,
    {
        ptr_stack_t *s = stack_new(2);
        assert_ptr_not_null(s, "Must allocate a new stack");

        scary_double_push(s);
        assert_int(s->count, ==, 2, "Should have two items in the stack");

        int value = (int)(uintptr_t)s->data[0];
        assert_int(value, ==, 1337, "Zero item should be 1337");

        int *pointer = s->data[1];
        assert_int(*pointer, ==, 1024, "Top item should be 1024");

        free(pointer);
        stack_free(s);
        assert(boot_all_freed());
    }
);

/**
 * @brief Test storing multiple distinct memory pointer types on a single stack.
 */
munit_case(
    RUN,
    multiple_types_stack,
    {
        ptr_stack_t *s = stack_new(4);
        assert_ptr_not_null(s, "Must allocate a new stack");

        stack_push_multiple_types(s);
        assert_int(s->count, ==, 2, "Should have two items in the stack");

        float *f = s->data[0];
        assert_float(*f, ==, 3.14f, "Float is equal");

        char *string = s->data[1];
        assert_string_equal(string, "lang is blazingly slow!", "char* is equal");

        free(f);
        free(string);
        stack_free(s);
        assert(boot_all_freed());
    }
);

/**
 * @brief Test stack_free handling when passed NULL pointer.
 */
munit_case(
    RUN,
    free_stack_null,
    {
        stack_free(NULL);
        assert(boot_all_freed());
    }
);

/**
 * @brief Test stack creation failure handling under simulated allocation
 * failures.
 */
munit_case(
    RUN,
    stack_alloc_failures,
    {
        boot_set_fail_alloc_after(0);
        assert_null(stack_new(5));

        boot_set_fail_alloc_after(1);
        assert_null(stack_new(5));

        assert(boot_all_freed());
    }
);

/**
 * @brief Adversarial test: verify stack_push returns false on realloc failure.
 */
munit_case(
    RUN,
    test_stack_push_realloc_failure,
    {
        ptr_stack_t *s = stack_new(1);
        assert_true(stack_push(s, (void *)(uintptr_t)1));

        // Next push triggers realloc(s->data, 2 * sizeof(void *))
        boot_set_fail_alloc_after(0);
        assert_false(stack_push(s, (void *)(uintptr_t)2));
        boot_set_fail_alloc_after(-1);

        stack_free(s);
        assert(boot_all_freed());
    }
);

MunitTest ptr_stack_tests[] = {
    munit_test("/create_zero_capacity", create_stack_zero_capacity),
    munit_test("/create_small", create_stack_small),
    munit_test("/create_large", create_stack_large),
    munit_test("/allocation_size", create_stack_allocation_size),
    munit_test("/push", push_stack),
    munit_test("/push_double_capacity", push_double_capacity),
    munit_test("/push_multiple_values", push_multiple_values),
    munit_test("/pop", pop_stack),
    munit_test("/pop_empty", pop_stack_empty),
    munit_test("/heterogenous", heterogenous_stack),
    munit_test("/multiple_types", multiple_types_stack),
    munit_test("/free_null", free_stack_null),
    munit_test("/alloc_failures", stack_alloc_failures),
    munit_test("/push_realloc_failure", test_stack_push_realloc_failure),
    munit_null_test,
};
