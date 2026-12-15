#pragma once

#include <stddef.h>

void *mem_realloc_array(
    void *ptr,
    size_t count,
    size_t elem_size
);

size_t mem_grow_capacity(
    size_t current
);
