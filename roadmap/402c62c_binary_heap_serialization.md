# Milestone: Binary Heap Graph Serialization

**ID:** `402c62c`\
**Status:** Planned\
**Difficulty:** 3 / 5\
**Focus:** Serialize and deserialize heap object graphs to and from binary files using standard C streams (`FILE*`, `fwrite`, `fread`), mastering binary file format layouts, magic headers, endianness awareness, and stream error handling.\
**Prerequisites:** [Fallible Stack and Frame Allocation Hardening](509705c_fallible_stack_and_frame_allocation.md), [Immutable ASCII String Object](e67154d_immutable_ascii_string_object.md), [Boolean Immortal Singletons & Truthiness](6c3a989_bool_singletons_and_truthiness.md)

______

## 1. Objective & Technical Scope

1. **Primary Goals**:
   - Design a versioned binary format with a fixed magic byte sequence, an explicit byte order for stored integers, a root record ID, and a bounded object count.
   - Implement `bool vm_dump_to_file(const object_t *root, const char *filepath);` writing object graphs to disk via `fwrite()`.
   - Implement `object_t *vm_load_from_file(const char *filepath);` reconstructing object graphs using `fread()` and integrating newly created objects into VM tracking.
   - Handle acyclic graphs and simple shared references safely during serialization.
1. **Scope Boundaries**:
   - Reject cyclic graphs in the initial format. Preserve shared references within the accepted acyclic graph.
   - Define portable integer encodings first. For floating-point values, document the supported representation and reject an unsupported build or record format.

______

## 2. Architectural Design & Invariants

1. **Memory Layout & Pointer Graph**:
   - Binary serialization stream layout:

     ```text
     +-----------------------------------------------------------------+
     | HEADER: Magic "TGGC" (4B) | Version (2B) | Root Kind (2B)       |
     +-----------------------------------------------------------------+
     | RECORD: Tag (1B) | Length (4B) | Payload Data (N Bytes)         |
     +-----------------------------------------------------------------+
     | For Containers (TUPLE/LIST):                                    |
     |   Element Count (4B) | Nested Record 1 | Nested Record 2 ...    |
     +-----------------------------------------------------------------+
     ```

1. **Core Systems Invariants**:
   - File handle safety: Every `fopen()` must be strictly closed with `fclose()` on all success and failure paths, preventing file descriptor leaks.
   - Header validation: `vm_load_from_file` must reject any file missing the magic header or bearing an unsupported version number before reading payload bytes.
   - Stream error detection: Check both `ferror(file)` and return values of `fread`/`fwrite` to prevent partial reads or writing to full disks.
   - Allocation rollback on corruption: If an error or unexpected EOF occurs during deserialization, all partially reconstructed objects must be decremented and freed before returning `NULL`.
1. **Architectural Trade-offs**: Binary serialization is significantly faster and more compact than text formats (JSON/XML), but requires strict schema versioning and careful defensive bounds checks against corrupted files.

______

## 3. Systems Concepts & Guiding Questions

1. **Underlying Theory**: Directed Acyclic Graph (DAG) traversal with 3-color DFS cycle rejection and visited-ID memoization (mapping each serialized pointer to a compact integer record ID so shared subgraphs are emitted once and referenced by ID); standard C buffered I/O streams (`<stdio.h>`); binary vs text file modes (`"wb"` vs `"rb"`); defensive deserialization against malformed input.
1. **Socratic Inquiries**:
   - Why must you use mode `"wb"` and `"rb"` rather than `"w"` and `"r"` when working with binary data in C?
   - How can an attacker craft a malicious serialized file with an artificially huge length field (e.g. `count = 0xFFFFFFFF`) to cause an integer overflow or out-of-memory crash in `malloc`?
   - Why must you check both the return value of `fread()` and `feof()`/`ferror()`?
1. **Failure Modes & Pitfalls**: Leaking open `FILE*` handles on error return branches; trusting size headers without bounds checks causing huge allocations; unaligned multi-byte reads causing crashes on strict-alignment architectures.

______

## 4. Implementation Steps & Touchpoints

1. **Step-by-Step Execution Sequence**:
   - Declare serialization functions in `src/serialize.h`:
     - `bool vm_dump_to_file(const object_t *root, const char *filepath);`
     - `object_t *vm_load_from_file(const char *filepath);`
   - Create `src/serialize.c` implementing binary format serialization for Scalars (Int, Float, String, Bool, None) and Containers (Tuple, List).
   - Validate the exact magic bytes, version, lengths, and record references before publishing the root. Reject truncation and out-of-range references.
   - Implement rollback deallocation helper in case of corrupted file payloads.
   - Add unit tests in `tests/test_serialize.c` verifying dump, reload, shared identity within a decoded graph and rejection of invalid input.
1. **File Touchpoints**:
   - `src/serialize.h`, `src/serialize.c`
   - `tests/test_serialize.c`

______

## 5. Verification & Acceptance Criteria

1. **Unit & Adversarial Tests**: Verify dump and reload of primitive objects, deep nested tuples/lists, and strings; test loading truncated/corrupted files and verify safe rejection without crash; test non-existent file paths.
1. **Zero-Leak Guarantee**: Verify zero file descriptor leaks and zero memory leaks under `assert(boot_all_freed())`.
1. **Tooling Quality Gates**: `just test`, `just lint`, and `just check` pass cleanly with zero compiler warnings.
1. **Milestone Completion & Lesson Extraction**: Upon green tests and zero leaks, update status to `Completed` in this writeup and `✅ Completed` in `roadmap/README.md`, update Mermaid node styling to `:::completed`, and generate the educational lesson in `lessons/`.

______

## 6. Recommended Reading & External References

1. **Before Implementation (Conceptual Foundations)**:
   - [W. Richard Stevens, Stephen A. Rago — *Advanced Programming in the UNIX Environment* (Addison-Wesley, 3rd Ed, 2013)](../resources/stevens_2013_advanced_programming_unix.pdf): Chapter 5 (Standard I/O Library, §5.8 Binary I/O), detailing `fread`/`fwrite`, stream buffer management, and binary record serialization.
   - [Robert C. Seacord — *Effective C: An Introduction to Professional C Programming* (No Starch Press, 2020)](../resources/seacord_2020_effective_c.pdf): Chapter 8 (Input/Output, §Binary I/O), pp. 185–198, detailing `fread`/`fwrite`, byte serialization, endianness safety, and structured record deserialization.
   - [Kenneth A. Reek — *Pointers on C* (Addison-Wesley, 1998)](../resources/reek_1998_pointers_on_c.pdf): Chapter 15 (Input/Output Functions, §15.11 Binary I/O), covering block-level stream I/O and serialized memory graphs.
   - [ISO C Binary Stream I/O Operations](https://en.cppreference.com/w/c/io): Standard rules for `fopen`, `fread`, `fwrite`, `ferror`, and managing binary streams.
   - [Designing Binary File Formats (Magic Numbers and Headers)](<https://en.wikipedia.org/wiki/Magic_number_(programming)>): Structuring robust binary files with format identifiers, schemas, and versioning.
1. **After Implementation (Deep Dives & Systems Context)**:
   - [Python marshal and pickle Binary Protocol Internals](https://docs.python.org/3/library/marshal.html): How Python serializes internal object graphs, bytecode, and constants to disk.
   - [Cap'n Proto and FlatBuffers Serialization Architecture](https://capnproto.org/): Modern zero-copy binary serialization principles and defense against malformed inputs.
