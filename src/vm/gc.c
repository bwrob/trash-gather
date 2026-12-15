#include "vm/gc.h"

#include "vm/stack.h"
#include "vm/vm.h"
#include "vm_objects/object.h"

static void gc_object_refcount_dec_visitor(
    object_t *obj,
    void *ctx
)
{
    (void)ctx;
    // Skip dying objects.
    if (obj != NULL && obj->is_marked)
    {
        object_refcount_dec(obj);
    }
}

static void gc_trace_mark_object(
    object_t *obj,
    ptr_stack_t *gray_objects
)
{
    if (obj == NULL || obj->is_marked || object_is_immortal(obj))
    {
        return;
    }

    stack_push(gray_objects, obj);
    obj->is_marked = true;
}

static void gc_trace_mark_object_visitor(
    object_t *obj,
    void *ctx
)
{
    ptr_stack_t *gray_objects = (ptr_stack_t *)ctx;
    gc_trace_mark_object(obj, gray_objects);
}

static void gc_trace_blacken_object(
    object_t *obj,
    ptr_stack_t *gray_objects
)
{
    object_visit_children(obj, gc_trace_mark_object_visitor, gray_objects);
}

void gc_mark(
    void
)
{
    vm_t *vm = vm_get_current();
    if (vm == NULL)
    {
        return;
    }

    for (size_t i = 0; i < vm->frames->count; i++)
    {
        frame_t *frame = vm->frames->data[i];
        for (size_t j = 0; j < frame->references->count; j++)
        {
            void *obj_ = frame->references->data[j];
            if (obj_ == NULL || object_is_immortal(obj_))
            {
                continue;
            }
            object_t *obj = obj_;
            obj->is_marked = true;
        }
    }
}

void gc_trace(
    void
)
{
    vm_t *vm = vm_get_current();
    if (vm == NULL)
    {
        return;
    }

    ptr_stack_t *gray_objects = stack_new(8);
    if (gray_objects == NULL)
    {
        return;
    }

    // Get previously marked objects (which are the roots)
    for (size_t i = 0; i < vm->objects->count; i++)
    {
        void *obj_ = vm->objects->data[i];
        if (obj_ == NULL)
        {
            continue;
        }
        object_t *obj = obj_;
        if (obj->is_marked)
        {
            stack_push(gray_objects, obj);
        }
    }

    // Trace through the objects
    while (gray_objects->count > 0)
    {
        gc_trace_blacken_object(stack_pop(gray_objects), gray_objects);
    }

    // Clean up after ourselves :)
    stack_free(gray_objects);
}

void gc_sweep(
    void
)
{
    vm_t *vm = vm_get_current();
    if (vm == NULL)
    {
        return;
    }

    /* Pass 1:

    Decref live children and free payloads for unmarked objects.
    Notice that we cannot unmark live objects (obj->is_marked = false) until
    */
    for (size_t i = 0; i < vm->objects->count; i++)
    {
        object_t *obj = vm->objects->data[i];
        if (obj == NULL || obj->is_marked)
        {
            continue;
        }
        object_visit_children(obj, gc_object_refcount_dec_visitor, NULL);
        object_free_payload(obj);
    }

    /*Pass 2:

    Free dead headers and unmark surviving objects.
    If Pass 1 unmarks objects on the fly, a later unmarked container
    visiting a live child might see is_marked == false and fail to decref it!
    */
    for (size_t i = 0; i < vm->objects->count; i++)
    {
        object_t *obj = vm->objects->data[i];
        if (obj == NULL)
        {
            continue;
        }
        if (obj->is_marked)
        {
            obj->is_marked = false;
            continue;
        }
        free(obj);
        vm->objects->data[i] = NULL;
    }

    // Compaction & Re-indexing
    stack_remove_nulls(vm->objects);
    for (size_t i = 0; i < vm->objects->count; i++)
    {
        object_t *obj = vm->objects->data[i];
        obj->tracker_id = i;
    }
}

void gc_collect(
    void
)
{
    gc_mark();
    gc_trace();
    gc_sweep();
}
