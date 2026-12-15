#pragma once

#include <stdbool.h>
#include <stddef.h>
#include <stdlib.h>

typedef struct PtrStack
{
    size_t count;
    size_t capacity;
    void **data;
} ptr_stack_t;

ptr_stack_t *stack_new(
    size_t capacity
);

bool stack_push(
    ptr_stack_t *stack,
    void *obj
);
void *stack_pop(
    ptr_stack_t *stack
);

void stack_free(
    ptr_stack_t *stack
);

void stack_remove_nulls(
    ptr_stack_t *stack
);
