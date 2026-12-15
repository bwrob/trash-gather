# Milestone: Metadata-Prefixed Byte Buffer

**ID:** `4ccac14`\
**Status:** Planned\
**Difficulty:** 1 / 5\
**Focus:** Put a length header and writable bytes in one allocation. Give callers the payload pointer and recover the original allocation for length queries and release.\
**Prerequisites:** [Learning-Friendly Modern Tooling & Safety Infrastructure](d9c6780_learning_friendly_setup.md)

______

## 1. Objective & Technical Scope

1. Build a standalone byte buffer with a private length header. Allocate a nonempty payload, query its length, and release it through the buffer API using the exact payload pointer returned at creation.
1. Keep the payload byte-oriented and fixed-size. Resizing, typed payloads, and VM integration stay outside this exercise.

______

## 2. Architectural Design & Invariants

1. The header and payload occupy disjoint ranges in one allocation. Public writes are valid only within the payload's recorded length, and the header remains private.
1. Treat the allocation as byte storage. Copy the metadata representation between the prefix and a properly aligned, declared header object using `memcpy`. Keep typed header access on that declared object and byte access in the buffer.
1. Keep pointer arithmetic within the same allocated byte buffer. Offset recovery starts from the original payload pointer and uses a layout rule known before inspecting the header. Release passes the original allocation base to the backing allocator.
1. The full size must be representable before allocation. A zero-length request, an unrepresentable size, or allocation failure returns failure without publishing a payload pointer.
1. Length and release operations require the exact live payload pointer. An advanced pointer into the payload, a pointer from another allocator, and a released pointer are outside the contract.

______

## 3. Systems Concepts & Guiding Questions

1. **First prediction**: Draw one allocation holding a private header followed by three writable payload bytes. Mark the pointer returned by the backing allocator and the pointer handed to the caller. What distance must stay known so that release can find the original pointer?
1. **Follow-up case**: The caller advances its pointer by one byte to inspect the second byte. What information has that pointer stopped conveying under this interface's contract?

______

## 4. Implementation Steps & Touchpoints

1. Sketch the offsets and the allocation owner first. Then allocate one block and return a byte pointer that permits writing the three payload bytes.
1. Add the length query, verify that writing the first and last payload bytes leaves the length intact, and release the allocation through the payload-based interface.
1. Predict and measure `sizeof`, `_Alignof`, and `offsetof` on a scratch header followed by a flexible byte array. Record the payload offset separately from the total header size, then compare the layout with the existing [variable-length tuple](f9c475f_heap_allocated_variable_length_tuple.md).

______

## 5. Verification & Acceptance Criteria

1. Create a three-byte buffer and a one-byte buffer. Check their independent lengths and write to each valid boundary byte. Verify that each successful buffer uses one backing allocation and can be released through its original payload pointer.
1. Verify zero length, size overflow, and injected allocation failure. Neither invalid pointers nor out-of-bounds writes belong in an acceptance test of this contract.
1. Run `just test`, `just coverage`, and `just check`, and verify `boot_all_freed()` after release.

______

## 6. Recommended Reading & External References

1. **Before implementation**: [Computer Systems: A Programmer’s Perspective](../resources/bryant_2015_computer_systems.pdf), §9.9.1 and §9.9.5, covers the allocation interface and bookkeeping questions faced by an allocator.
1. **While checking byte access**: [WG14 draft, §6.5](https://www.open-std.org/jtc1/sc22/wg14/www/docs/n1570.pdf#page=95) describes effective type and access through character types.
1. **After measuring the layout**: [WG14 issue 0282](https://www.open-std.org/JTC1/SC22/WG14/issues/c99/issue0282.html) explains why the offset of a flexible array member and the size of its enclosing struct deserve separate checks.
