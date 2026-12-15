#include "vm_objects/list.h"

#include "vm_objects/object.h"

#include <stdint.h>
#include <stdlib.h>

object_t *list_new(
    size_t size
)
{
    object_t **elements = calloc(size, sizeof(object_t *));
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
    obj->data.v_list = (list_t){.size = size, .elements = elements};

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

    if (list->data.v_list.elements[index] != NULL)
    {
        object_refcount_dec(list->data.v_list.elements[index]);
    }
    list->data.v_list.elements[index] = value;
    object_refcount_inc(value);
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

    object_t *list = list_new(a_len + b_len);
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
