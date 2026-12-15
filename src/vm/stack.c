#include "vm/stack.h"

#include "utils/memory.h"

#include <stdio.h>

bool stack_push(
    ptr_stack_t *stack,
    void *obj
)
{
    // Double the stack size if at capacity.
    if (stack->count == stack->capacity)
    {

        size_t new_capacity = mem_grow_capacity(stack->capacity);
        void *new_data = mem_realloc_array(stack->data, new_capacity, sizeof(void *));
        if (new_data == NULL)
        {
            return false;
        }

        stack->data = new_data;
        stack->capacity = new_capacity;
    }

    stack->data[stack->count] = obj;
    stack->count++;
    return true;
}

void *stack_pop(
    ptr_stack_t *stack
)
{
    if (stack->count == 0)
    {
        return NULL;
    }

    stack->count--;
    void *item = stack->data[stack->count];
    stack->data[stack->count] = NULL;
    return item;
}

void stack_free(
    ptr_stack_t *stack
)
{
    if (stack == NULL)
    {
        return;
    }
    if (stack->data != NULL)
    {
        free(stack->data);
    }

    free(stack);
}

void stack_remove_nulls(
    ptr_stack_t *stack
)
{
    size_t new_count = 0;
    // Iterate through the stack and compact non-NULL pointers.
    for (size_t i = 0; i < stack->count; ++i)
    {
        if (stack->data[i] != NULL)
        {
            stack->data[new_count++] = stack->data[i];
        }
    }
    // Update the count to reflect the new number of elements.
    stack->count = new_count;
    // Optionally, you might want to zero out the remaining slots.
    for (size_t i = new_count; i < stack->capacity; ++i)
    {
        stack->data[i] = NULL;
    }
}

ptr_stack_t *stack_new(
    size_t capacity
)
{
    if (capacity == 0)
    {
        return NULL;
    }

    ptr_stack_t *stack = malloc(sizeof(ptr_stack_t));
    if (stack == NULL)
    {
        return NULL;
    }
    stack->count = 0;
    stack->capacity = capacity;
    stack->data = mem_realloc_array(NULL, stack->capacity, sizeof(void *));

    if (stack->data == NULL)
    {
        free(stack);
        return NULL;
    }
    return stack;
}
