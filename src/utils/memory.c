#include "utils/memory.h"

#include <stddef.h>
#include <stdint.h>
#include <stdlib.h>

#define MIN_CAPACITY 8
#define GROWTH_FACTOR 2

void *mem_realloc_array(
    void *ptr,
    size_t count,
    size_t elem_size
)
{
    if (elem_size == 0 || count == 0)
    {
        return NULL;
    }
    if (count > SIZE_MAX / elem_size)
    {
        return NULL;
    }
    return realloc(ptr, count * elem_size);
}

size_t mem_grow_capacity(
    size_t current
)
{
    if (current < MIN_CAPACITY)
    {
        return MIN_CAPACITY;
    }
    if (current > SIZE_MAX / GROWTH_FACTOR)
    {
        return 0;
    }
    return current * GROWTH_FACTOR;
}
