#include "vm_objects/list.h"

#include "utils/memory.h"
#include "vm_objects/object.h"

#include <stdlib.h>
#include <string.h>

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

static list_t *list_data(
    object_t *obj
)
{
    if (!list_check(obj))
    {
        return NULL;
    }
    return &obj->data.v_list;
}

static bool list_ensure_capacity(
    list_t *data
)
{
    if (data->size == data->capacity)
    {

        size_t new_capacity = mem_grow_capacity(data->capacity);
        void *new_elements =
            mem_realloc_array(data->elements, new_capacity, sizeof(object_t *));
        if (new_elements == NULL)
        {
            return false;
        }

        data->elements = new_elements;
        data->capacity = new_capacity;
    }
    return true;
}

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

bool list_check(
    object_t *obj
)
{
    if (obj == NULL)
    {
        return false;
    }
    if (obj->kind != LIST)
    {
        return false;
    }
    return true;
}

bool list_set(
    object_t *list,
    size_t index,
    object_t *value
)
{
    if (value == NULL)
    {
        return false;
    }

    list_t *data = list_data(list);
    if (data == NULL)
    {
        return false;
    }

    if (index >= data->size)
    {
        return false;
    }

    object_refcount_inc(value);
    if (data->elements[index] != NULL)
    {
        object_refcount_dec(data->elements[index]);
    }
    data->elements[index] = value;

    return true;
}

bool list_insert(
    object_t *list,
    size_t index,
    object_t *value
)
{
    if (value == NULL)
    {
        return false;
    }

    list_t *data = list_data(list);
    if (data == NULL)
    {
        return false;
    }
    if (index > data->size)
    {
        return false;
    }
    if (!list_ensure_capacity(data))
    {
        return false;
    }

    // For tail insert don't call memmove
    if (index < data->size)
    {
        memmove(
            &data->elements[index + 1], &data->elements[index],
            sizeof(object_t *) * (data->size - index)
        );
    }

    data->elements[index] = value;
    object_refcount_inc(value);
    data->size++;

    return true;
}

bool list_append(
    object_t *list,
    object_t *value
)
{
    if (value == NULL)
    {
        return false;
    }

    list_t *data = list_data(list);
    if (data == NULL)
    {
        return false;
    }

    if (!list_ensure_capacity(data))
    {
        return false;
    }

    object_refcount_inc(value);
    data->elements[data->size] = value;
    data->size++;
    return true;
}

object_t *list_pop(
    object_t *list,
    size_t index
)
{
    list_t *data = list_data(list);
    if (data == NULL)
    {
        return NULL;
    }
    if (index >= data->size)
    {
        return NULL;
    }

    object_t *obj = data->elements[index];

    // For tail pop don't call memmove
    if (index < data->size - 1)
    {
        memmove(
            &data->elements[index], &data->elements[index + 1],
            sizeof(object_t *) * (data->size - index - 1)
        );
    }

    data->size--;
    data->elements[data->size] = NULL;
    return obj;
}

object_t *list_pop_tail(
    object_t *list
)
{
    list_t *data = list_data(list);
    if (data == NULL)
    {
        return NULL;
    }
    if (data->size == 0)
    {
        return NULL;
    }
    return list_pop(list, data->size - 1);
}

object_t *list_get(
    object_t *list,
    size_t index
)
{
    list_t *data = list_data(list);
    if (data == NULL)
    {
        return NULL;
    }

    if (index >= data->size)
    {
        return NULL;
    }
    return data->elements[index];
}

object_t *list_add(
    object_t *a,
    object_t *b
)
{
    list_t *data_a = list_data(a);
    if (data_a == NULL)
    {
        return NULL;
    }
    list_t *data_b = list_data(b);
    if (data_b == NULL)
    {
        return NULL;
    }

    size_t a_len = data_a->size;
    size_t b_len = data_b->size;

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
