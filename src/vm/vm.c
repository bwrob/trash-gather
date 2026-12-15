#include "vm/vm.h"

#include "vm/stack.h"
#include "vm_objects/object.h"

static vm_t *CURRENT_VM = NULL;

vm_t *vm_get_current(
    void
)
{
    return CURRENT_VM;
}

void frame_reference_object(
    frame_t *frame,
    object_t *obj
)
{
    stack_push(frame->references, obj);
    object_refcount_inc(obj);
}

static void immortals_free(
    immortals_t *imm
)
{
    free(imm->none);
    object_free_payload(imm->empty_tuple);
    free(imm->empty_tuple);
}

void vm_new(
    void
)
{
    vm_t *vm = malloc(sizeof(vm_t));
    if (vm == NULL)
    {
        return;
    }

    vm->frames = stack_new(8);
    vm->objects = stack_new(8);
    if (vm->frames == NULL || vm->objects == NULL)
    {
        if (vm->frames != NULL)
            stack_free(vm->frames);
        if (vm->objects != NULL)
            stack_free(vm->objects);
        free(vm);
        return;
    }

    immortals_t *imm = &vm->immortals;
    imm->none = none_create();
    imm->empty_tuple = create_empty_tuple_singleton();
    if (imm->none == NULL || imm->empty_tuple == NULL)
    {
        immortals_free(imm);
        stack_free(vm->frames);
        stack_free(vm->objects);
        free(vm);
        return;
    }

    CURRENT_VM = vm;
}

void vm_free(
    void
)
{
    vm_t *vm = vm_get_current();
    if (vm == NULL)
    {
        return;
    }
    // Free the stack frames, an!d then their stack container
    for (size_t i = 0; i < vm->frames->count; i++)
    {
        frame_free(vm->frames->data[i]);
    }
    stack_free(vm->frames);

    // Free buffers
    for (size_t i = 0; i < vm->objects->count; i++)
    {
        if (vm->objects->data[i] != NULL)
        {
            object_free_payload(vm->objects->data[i]);
        }
    }
    // Free headers
    for (size_t i = 0; i < vm->objects->count; i++)
    {
        if (vm->objects->data[i] != NULL)
        {
            free(vm->objects->data[i]);
        }
    }
    stack_free(vm->objects);

    immortals_free(&vm->immortals);

    free(vm);
    CURRENT_VM = NULL;
}

void vm_frame_push(
    frame_t *frame
)
{
    vm_t *vm = vm_get_current();
    if (vm == NULL)
    {
        return;
    }
    stack_push(vm->frames, frame);
}

frame_t *vm_frame_pop(
    void
)
{
    vm_t *vm = vm_get_current();
    if (vm == NULL)
    {
        return NULL;
    }
    return stack_pop(vm->frames);
}

frame_t *vm_new_frame()
{
    frame_t *frame = malloc(sizeof(frame_t));
    frame->references = stack_new(8);

    vm_frame_push(frame);
    return frame;
}

void frame_free(
    frame_t *frame
)
{
    for (size_t i = 0; i < frame->references->count; i++)
    {
        if (frame->references->data[i] == NULL)
        {
            continue;
        }
        object_refcount_dec(frame->references->data[i]);
    }
    stack_free(frame->references);
    free(frame);
}

void vm_track_object(
    object_t *obj
)
{
    vm_t *vm = vm_get_current();
    if (vm == NULL)
    {
        return;
    }
    stack_push(vm->objects, obj);
    obj->tracker_id = vm->objects->count - 1;
}

void vm_untrack_object(
    object_t *obj
)
{
    vm_t *vm = vm_get_current();
    if (vm == NULL)
    {
        return;
    }
    if (obj == NULL)
    {
        return;
    }
    if (obj->tracker_id < vm->objects->count &&
        vm->objects->data[obj->tracker_id] == obj)
    {
        vm->objects->data[obj->tracker_id] = NULL;
    }
}

object_t *vm_get_empty_tuple(
    void
)
{
    vm_t *vm = vm_get_current();
    if (vm == NULL)
    {
        return NULL;
    }
    return vm->immortals.empty_tuple;
}

object_t *vm_get_none(
    void
)
{
    vm_t *vm = vm_get_current();
    if (vm == NULL)
    {
        return NULL;
    }
    return vm->immortals.none;
}
