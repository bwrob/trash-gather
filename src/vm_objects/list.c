#include "vm_objects/list.h"

#include "utils/memory.h"
#include "vm_objects/object.h"

#include <stdlib.h>

object_t *list_new(
    void
)
{
    object_t *obj = object_new();
    if (obj == NULL)
    {
        return NULL;
    }

    obj->kind = LIST;
    obj->data.v_list = (list_t){.size = 0, .capacity = 0, .elements = NULL};

    return obj;
}

static object_t *list_new_with_capacity(
    size_t capacity
)
{
    if (capacity == 0)
    {
        return list_new();
    }

    object_t **elements = calloc(capacity, sizeof(object_t *));
    if (elements == NULL)
    {
        return NULL;
    }

    object_t *obj = object_new();
    if (obj == NULL)
    {
        free(elements);
        return NULL;
    }

    obj->kind = LIST;
    obj->data.v_list =
        (list_t){.size = capacity, .capacity = capacity, .elements = elements};

    return obj;
}

bool list_set(
    object_t *list,
    size_t index,
    object_t *value
)
{
    if (list == NULL)
    {
        return false;
    }
    if (value == NULL)
    {
        return false;
    }
    if (list->kind != LIST)
    {
        return false;
    }
    if (index >= list->data.v_list.size)
    {
        return false;
    }

    object_refcount_inc(value);
    if (list->data.v_list.elements[index] != NULL)
    {
        object_refcount_dec(list->data.v_list.elements[index]);
    }
    list->data.v_list.elements[index] = value;

    return true;
}

bool list_append(
    object_t *list,
    object_t *value
)
{
    if (list == NULL)
    {
        return false;
    }
    if (value == NULL)
    {
        return false;
    }
    if (list->kind != LIST)
    {
        return false;
    }

    list_t *list_data = &list->data.v_list;

    if (list_data->size == list_data->capacity)
    {

        size_t new_capacity = mem_grow_capacity(list_data->capacity);
        void *new_elements =
            mem_realloc_array(list_data->elements, new_capacity, sizeof(object_t *));
        if (new_elements == NULL)
        {
            return false;
        }

        list_data->elements = new_elements;
        list_data->capacity = new_capacity;
    }

    object_refcount_inc(value);
    list_data->elements[list_data->size] = value;
    list_data->size++;
    return true;
}

object_t *list_get(
    object_t *list,
    size_t index
)
{
    if (list == NULL)
    {
        return NULL;
    }
    if (list->kind != LIST)
    {
        return NULL;
    }
    if (index >= list->data.v_list.size)
    {
        return NULL;
    }

    return list->data.v_list.elements[index];
}

object_t *list_add(
    object_t *a,
    object_t *b
)
{
    if (a == NULL || b == NULL)
    {
        return NULL;
    }
    if (a->kind != LIST || b->kind != LIST)
    {
        return NULL;
    }

    size_t a_len = a->data.v_list.size;
    size_t b_len = b->data.v_list.size;

    object_t *list = list_new_with_capacity(a_len + b_len);
    if (list == NULL)
    {
        return NULL;
    }

    for (size_t i = 0; i < a_len; i++)
    {
        list_set(list, i, list_get(a, i));
    }
    for (size_t i = 0; i < b_len; i++)
    {
        list_set(list, i + a_len, list_get(b, i));
    }

    return list;
}
