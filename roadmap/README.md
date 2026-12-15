# Architecture & Pedagogical Roadmap DAG (`roadmap/`)

Each milestone names a runtime capability, a learning exercise, and the behavior that proves it works. Read an arrow from prerequisite to dependent milestone. Each writeup lists the capabilities it needs directly; the diagram omits redundant arrows so longer paths are easier to read.

The tiers group work by difficulty. Within a tier, start with a milestone whose prerequisites are complete. A completed milestone is a record of what was learned; use the current code tree when following its historical file touchpoints.

To maintain this roadmap, edit metadata in the milestone files and placement in this index and the Mermaid tier groups. Run `just update-dag` to synchronize the index fields, node statuses, and arrows, followed by `just lint-roadmap` to verify the result.

1. Continue the [resizable-list milestone](d7b5feb_dynamic_resizable_list.md) with one append case. Study [signed indexing](b0c1d8b_python_sequence_negative_indexing.md) before extending signed positions to list mutations.
1. If you have just learned `malloc`, begin with [one fixed buffer](cc62f77_fixed_buffer_bump_arena.md). Add [alignment and reset](1978f7e_bump_arena_alignment_and_reset.md), then [reuse one of two slots](9eef802_two_slot_allocation_pool.md). Try a [free-list slab](e10d642_object_slab_allocator.md) and [growth across two arenas](f7d7a47_standalone_multi_arena_slab.md) before [routing VM object headers through it](f682854_multi_arena_slab_chaining.md). The [empty-arena trim exercise](5fbe342_trim_empty_slab_arenas.md) is a follow-up for practicing pointer-to-pointer traversal.
1. To practice hiding allocation metadata behind a data pointer, try the [metadata-prefixed byte buffer](4ccac14_metadata_prefix_byte_buffer.md) alongside the early arena exercises.
1. For associative containers, establish [value equality](3f1132d_rich_comparisons_and_sorting.md) and [hashing](8782a4d_object_hashing_protocol.md), then work through the classic [fixed array](5895af9_hash_maps_and_dictionaries.md), [deletion and growth](e883213_dict_tombstone_deletion_and_rehashing.md), and the [sparse-dense layout](d3884b6_compact_dictionary_sparse_dense.md).
1. For execution, start with [straight-line bytecode](ac32280_straight_line_bytecode_vm.md), add [locals and branches](628262b_bytecode_locals_and_control_flow.md), then [verify chunks](0cd42f8_bytecode_verification.md). Once straight-line bytecode runs, try the [opcode metadata refactor](1ced73b_single_source_opcode_metadata.md) to practice X-macros. After verification, study [calls and unwinding](eb33886_bytecode_calls_and_unwinding.md) or [source compilation](eff9bb5_small_source_to_bytecode_compiler.md).
1. For collection, build [telemetry](330a2b1_gc_telemetry_and_metrics.md) and [fallible allocation paths](509705c_fallible_stack_and_frame_allocation.md) before enabling [automatic pacing](eaa403e_automatic_gc_pacing_and_thresholds.md). Study [promotion under full collection](01be152_generational_garbage_collection.md) before making a [nursery collection](034b527_generational_write_barriers_and_minor_gc.md) depend on remembered edges.

______

## 🗺️ Unified Pedagogical Dependency Graph

```mermaid
%%{
  init: {
    'flowchart': {
      'layout': 'elk',
      'elk': {
        'cycleBreaking.strategy': 'DEPTH_FIRST',
        'transitiveReduction': true
      }
    }
  }
}%%
flowchart TD
  classDef completed fill:#2ea44f,stroke:#22863a,color:#ffffff,stroke-width:2px;
  classDef inProgress fill:#d9a826,stroke:#b08800,color:#ffffff,stroke-width:2px;
  classDef planned fill:#f6f8fa,stroke:#d1d5da,color:#24292e,stroke-width:1px;

  subgraph Tier0 ["Tier 0: Bootstrapped Foundation & Runtime Core (Completed)"]
    direction TB
    m_d9c6780["Modern Tooling & Safety"]:::completed
    m_393f420["Hybrid GC Runtime"]:::completed
    m_f9c475f["Variable-Length Tuple"]:::completed
    m_b81f9a7["Sequence Length Protocol"]:::completed
    m_fc1cc81["None Immortal Singleton"]:::completed
  end

  subgraph Tier1 ["Tier 1: Foundational Ergonomics & Singletons"]
    direction TB
    subgraph T1_Ergo ["Core Ergonomics & Runtime"]
      direction TB
      m_77a68dc["Separate GC<br/>Module"]:::planned
      m_b0c1d8b["Sequence Negative<br/>Indexing"]:::planned
      m_5b538ed["Variadic Object<br/>Constructors"]:::planned
      m_2607f83["Type-Generic Numeric<br/>Object Construction"]:::planned
      m_37c67d7["Sequence Reversal &<br/>Shallow Copy"]:::planned
    end
    subgraph T1_Data ["Singletons, Stacks & Lists"]
      direction TB
      m_509705c["Fallible Stack &<br/>Frame Alloc"]:::planned
      m_6c3a989["Boolean Singletons<br/>& Truthiness"]:::planned
      m_70b20d3["Small Integer<br/>Caching"]:::planned
      m_d7b5feb["Dynamic Resizable<br/>List Mutations"]:::inProgress
      m_e67154d["Immutable ASCII<br/>String Object"]:::planned
    end
    subgraph T1_Alloc ["From Buffer to Pool"]
      direction TB
      m_cc62f77["Fixed-Buffer<br/>Bump Arena"]:::planned
      m_4ccac14["Metadata-Prefixed<br/>Byte Buffer"]:::planned
      m_1978f7e["Arena Alignment<br/>& Reset"]:::planned
      m_9eef802["Two-Slot<br/>Allocation Pool"]:::planned
    end
  end


  subgraph Tier2 ["Tier 2: Intermediate Arithmetic, Telemetry & Slabs"]
    direction TB
    subgraph T2_Math ["Arithmetic & Matrices"]
      direction TB
      m_687b4cb["Polymorphic<br/>Multiplication"]:::planned
      m_212a3d8["Complex Numbers<br/>& Arithmetic"]:::planned
      m_e67df2f["Contiguous 2D<br/>Float Matrix"]:::planned
    end
    subgraph T2_Mem ["Memory & Inspection"]
      direction TB
      m_e10d642["Single-Arena Object<br/>Slab Allocator"]:::planned
      m_f7d7a47["Growing Slab<br/>Across Two Arenas"]:::planned
      m_5fbe342["Detach Empty<br/>Slab Arenas"]:::planned
      m_52fb556["Raw Byte Buffer<br/>Object (bytes_t)"]:::planned
      m_4911b8b["Dynamic String<br/>Builder"]:::planned
      m_330a2b1["GC Telemetry &<br/>Metrics"]:::planned
      m_81a16cb["ASCII Heap<br/>Visualizer"]:::planned
    end
    subgraph T2_Proto ["Protocols & Dispatch"]
      direction TB
      m_c87f151["Object Header<br/>Bitflags"]:::planned
      m_54d0d12["Type Descriptor<br/>Vtables"]:::planned
      m_3f1132d["Rich Comparisons<br/>& Sorting"]:::planned
      m_13e2377["Sequence Membership &<br/>Linear Search"]:::planned
      m_8782a4d["Object Hashing<br/>Protocol"]:::planned
    end
    subgraph T2_Sync ["Concurrency & Queues"]
      direction TB
      m_99d514b["Isolated Worker Thread &<br/>Thread-Local VM"]:::planned
      m_714027a["Thread-Safe Task Queue<br/>(Mutex & Condvar)"]:::planned
    end
    subgraph T2_NewLessons ["Execution"]
      direction TB
      m_ac32280["Straight-Line<br/>Bytecode VM"]:::planned
      m_1ced73b["Single-Source<br/>Opcode Metadata"]:::planned
    end
  end

  subgraph Tier3 ["Tier 3: Advanced Views, Iterators, Pacing & Pools"]
    direction TB
    subgraph T3_Views ["Views & Containers"]
      direction TB
      m_eb930e7["Strided Matrix<br/>Views & Transpose"]:::planned
      m_c44db02["Non-Owning<br/>Sequence Slices"]:::planned
      m_5895af9["Fixed-Capacity<br/>Hash Table"]:::planned
      m_586680e["Cycle Iterator<br/>Object"]:::planned
    end
    subgraph T3_Alloc ["Allocators & Generations"]
      direction TB
      m_f682854["Slab Integration<br/>for VM Headers"]:::planned
      m_7ebcf1a["Multi-Size-Class<br/>Pool Allocator"]:::planned
      m_eaa403e["Automatic GC<br/>Pacing"]:::planned
      m_01be152["Dual-Generation<br/>Tracking"]:::planned
    end
    subgraph T3_IO ["Serialization & Strings"]
      direction TB
      m_bf0a981["Cycle-Safe String<br/>Repr"]:::planned
      m_402c62c["Binary Heap Graph<br/>Serialization"]:::planned
    end
    subgraph T3_Pools ["Worker Pools & Channels"]
      direction TB
      m_c217b6d["Shared-Nothing VM<br/>Worker Pool"]:::planned
      m_dac4aea["Cross-VM Value Marshaling &<br/>Result Channels"]:::planned
    end
    subgraph T3_NewLessons ["Bytecode Control & Verification"]
      direction TB
      m_628262b["Bytecode Locals<br/>& Control Flow"]:::planned
      m_0cd42f8["Bytecode<br/>Verification"]:::planned
    end
  end

  subgraph Tier4 ["Tier 4: Object Layout, Collections & Integration"]
    direction TB
    subgraph T4_Core ["Model & Allocators"]
      direction TB
      m_222f6ce["Offset-0 Base<br/>Hierarchy"]:::planned
      m_a929415["Page-Aligned<br/>PyMalloc"]:::planned
    end
    m_0fcfad7["Interactive Memory<br/>REPL"]:::planned
    subgraph T4_Collections ["Collections & Handles"]
      direction TB
      m_e883213["Dict Tombstones<br/>& Rehashing"]:::planned
      m_d3884b6["Compact Dict<br/>Sparse Index & Dense Entries"]:::planned
      m_11c2c6a["Doubly Linked<br/>Lists"]:::planned
      m_a7ca40b["Weak References<br/>& Handles"]:::planned
    end
    subgraph T4_NewLessons ["Bytecode Integration"]
      direction TB
      m_eb33886["Bytecode Calls,<br/>Returns & Unwinding"]:::planned
      m_eff9bb5["Small Source-to-<br/>Bytecode Compiler"]:::planned
    end
  end

  subgraph Tier5 ["Tier 5: Closures & Generational GC"]
    direction TB
    subgraph T5_Runtime ["Closures & GC Barriers"]
      direction TB
      m_a0c00e1["Closures & Lexical<br/>Environments"]:::planned
      m_034b527["Write Barriers &<br/>Minor GC"]:::planned
    end
    subgraph T5_NewLessons ["Collector Comparison"]
      direction TB
      m_f1af42e["Cycle Collection<br/>by Trial Deletion"]:::planned
    end
  end

  %% ROADMAP_EDGES_START
  m_01be152 --> m_034b527
  m_0cd42f8 --> m_eb33886
  m_0cd42f8 --> m_eff9bb5
  m_1978f7e --> m_9eef802
  m_330a2b1 --> m_81a16cb
  m_330a2b1 --> m_eaa403e
  m_330a2b1 --> m_f1af42e
  m_393f420 --> m_11c2c6a
  m_393f420 --> m_2607f83
  m_393f420 --> m_330a2b1
  m_393f420 --> m_509705c
  m_393f420 --> m_77a68dc
  m_393f420 --> m_e10d642
  m_393f420 --> m_e67154d
  m_393f420 --> m_f9c475f
  m_3f1132d --> m_13e2377
  m_3f1132d --> m_8782a4d
  m_402c62c --> m_dac4aea
  m_4911b8b --> m_bf0a981
  m_509705c --> m_0fcfad7
  m_509705c --> m_402c62c
  m_509705c --> m_99d514b
  m_509705c --> m_a0c00e1
  m_509705c --> m_ac32280
  m_509705c --> m_eaa403e
  m_509705c --> m_f1af42e
  m_509705c --> m_f682854
  m_52fb556 --> m_c44db02
  m_54d0d12 --> m_222f6ce
  m_5895af9 --> m_e883213
  m_628262b --> m_0cd42f8
  m_687b4cb --> m_212a3d8
  m_687b4cb --> m_54d0d12
  m_687b4cb --> m_e67df2f
  m_6c3a989 --> m_212a3d8
  m_6c3a989 --> m_402c62c
  m_6c3a989 --> m_586680e
  m_6c3a989 --> m_628262b
  m_6c3a989 --> m_8782a4d
  m_6c3a989 --> m_c87f151
  m_714027a --> m_c217b6d
  m_7ebcf1a --> m_a929415
  m_81a16cb --> m_0fcfad7
  m_8782a4d --> m_5895af9
  m_99d514b --> m_714027a
  m_9eef802 --> m_e10d642
  m_ac32280 --> m_1ced73b
  m_ac32280 --> m_628262b
  m_b0c1d8b --> m_c44db02
  m_b81f9a7 --> m_687b4cb
  m_b81f9a7 --> m_6c3a989
  m_b81f9a7 --> m_b0c1d8b
  m_b81f9a7 --> m_d7b5feb
  m_bf0a981 --> m_0fcfad7
  m_c217b6d --> m_dac4aea
  m_cc62f77 --> m_1978f7e
  m_d7b5feb --> m_034b527
  m_d7b5feb --> m_37c67d7
  m_d7b5feb --> m_3f1132d
  m_d7b5feb --> m_4911b8b
  m_d7b5feb --> m_52fb556
  m_d9c6780 --> m_393f420
  m_d9c6780 --> m_4ccac14
  m_d9c6780 --> m_cc62f77
  m_e10d642 --> m_f7d7a47
  m_e67154d --> m_3f1132d
  m_e67154d --> m_402c62c
  m_e67154d --> m_4911b8b
  m_e67df2f --> m_eb930e7
  m_e883213 --> m_0fcfad7
  m_e883213 --> m_a0c00e1
  m_e883213 --> m_d3884b6
  m_eaa403e --> m_01be152
  m_f682854 --> m_7ebcf1a
  m_f7d7a47 --> m_5fbe342
  m_f7d7a47 --> m_f682854
  m_f9c475f --> m_5b538ed
  m_f9c475f --> m_b81f9a7
  m_f9c475f --> m_fc1cc81
  m_fc1cc81 --> m_6c3a989
  m_fc1cc81 --> m_70b20d3
  m_fc1cc81 --> m_a7ca40b
  %% ROADMAP_EDGES_END

  Tier0 ~~~ Tier1
  Tier1 ~~~ Tier2
  Tier2 ~~~ Tier3
  Tier3 ~~~ Tier4
  Tier4 ~~~ Tier5
```

______

## 📚 Milestone Progression Index

### Tier 0: Bootstrapped Foundation & Runtime Core (Completed)

1. **[Learning-Friendly Modern Tooling & Safety Infrastructure](d9c6780_learning_friendly_setup.md)**

   - **ID:** `d9c6780`
   - **Status:** ✅ Completed
   - **Difficulty:** 1 / 5
   - **Prerequisites:** None
   - **Focus:** Establish professional C development, sanitizers, leak tracking, formatting, and pre-commit tooling from day one.

1. **[Hybrid Reference Counting & Cycle Collection Runtime](393f420_hybrid_gc_runtime.md)**

   - **ID:** `393f420`
   - **Status:** ✅ Completed
   - **Difficulty:** 3 / 5
   - **Prerequisites:** [`d9c6780`](d9c6780_learning_friendly_setup.md)
   - **Focus:** Implement immediate Reference Counting alongside Mark-and-Sweep cycle collection, resolving the single-pass deallocation trap and POSIX header collisions.

1. **[Heap-Allocated Variable-Length Tuple](f9c475f_heap_allocated_variable_length_tuple.md)**

   - **ID:** `f9c475f`
   - **Status:** ✅ Completed
   - **Difficulty:** 2 / 5
   - **Prerequisites:** [`393f420`](393f420_hybrid_gc_runtime.md)
   - **Focus:** Implement Python-style arbitrary-length immutable tuples via heap-allocated `tuple_t` with a C99 flexible array member, contiguous allocation math, and GC lifecycle integration.

1. **[Polymorphic Sequence Length Protocol](b81f9a7_polymorphic_sequence_length.md)**

   - **ID:** `b81f9a7`
   - **Status:** ✅ Completed
   - **Difficulty:** 1 / 5
   - **Prerequisites:** [`f9c475f`](f9c475f_heap_allocated_variable_length_tuple.md)
   - **Focus:** Implement a polymorphic sequence length protocol (`object_len`) unifying length queries across Strings, Lists, and Tuples with $O(1)$ complexity.

1. **[The `None` Immortal Singleton Object](fc1cc81_none_immortal_singleton.md)**

   - **ID:** `fc1cc81`
   - **Status:** ✅ Completed
   - **Difficulty:** 1 / 5
   - **Prerequisites:** [`f9c475f`](f9c475f_heap_allocated_variable_length_tuple.md)
   - **Focus:** Implement the `None` singleton object, protect it against GC sweep deallocation (immortality), and use it for uninitialized slots and default returns.

______

### Tier 1: Foundational Ergonomics & Singletons (Difficulty 1)

1. **[Fixed-Buffer Bump Arena](cc62f77_fixed_buffer_bump_arena.md)**

   - **ID:** `cc62f77`
   - **Status:** 📋 Planned
   - **Difficulty:** 1 / 5
   - **Prerequisites:** [`d9c6780`](d9c6780_learning_friendly_setup.md)
   - **Focus:** Allocate one backing buffer, hand out disjoint byte ranges, and release the whole buffer once.

1. **[Metadata-Prefixed Byte Buffer](4ccac14_metadata_prefix_byte_buffer.md)**

   - **ID:** `4ccac14`
   - **Status:** 📋 Planned
   - **Difficulty:** 1 / 5
   - **Prerequisites:** [`d9c6780`](d9c6780_learning_friendly_setup.md)
   - **Focus:** Put a length header and writable bytes in one allocation. Give callers the payload pointer and recover the original allocation for length queries and release.

1. **[Bump Arena Alignment & Reset](1978f7e_bump_arena_alignment_and_reset.md)**

   - **ID:** `1978f7e`
   - **Status:** 📋 Planned
   - **Difficulty:** 1 / 5
   - **Prerequisites:** [`cc62f77`](cc62f77_fixed_buffer_bump_arena.md)
   - **Focus:** Make the fixed-buffer arena serve aligned requests and reuse its storage after all its slices expire.

1. **[Two-Slot Allocation Pool](9eef802_two_slot_allocation_pool.md)**

   - **ID:** `9eef802`
   - **Status:** 📋 Planned
   - **Difficulty:** 1 / 5
   - **Prerequisites:** [`1978f7e`](1978f7e_bump_arena_alignment_and_reset.md)
   - **Focus:** Reuse one of two equal-size slots while the other slot stays allocated.

1. **[Separate Garbage Collection from Virtual Machine Module](77a68dc_separate_gc_module.md)**

   - **ID:** `77a68dc`
   - **Status:** 📋 Planned
   - **Difficulty:** 1 / 5
   - **Prerequisites:** [`393f420`](393f420_hybrid_gc_runtime.md)
   - **Focus:** Decouple cyclic mark-and-sweep garbage collection routines into a dedicated `gc.h` and `gc.c` module, separating memory reclamation mechanics from virtual machine runtime state and execution frame management.

1. **[Fallible Stack and Frame Allocation Hardening](509705c_fallible_stack_and_frame_allocation.md)**

   - **ID:** `509705c`
   - **Status:** 📋 Planned
   - **Difficulty:** 1 / 5
   - **Prerequisites:** [`393f420`](393f420_hybrid_gc_runtime.md)
   - **Focus:** Harden the VM stack, object tracking, and execution frame allocators against memory exhaustion, ensuring fallible push operations and frame creations propagate errors without memory leaks or premature garbage collection sweeps.

1. **[Python-Style Sequence Negative Indexing](b0c1d8b_python_sequence_negative_indexing.md)**

   - **ID:** `b0c1d8b`
   - **Status:** 📋 Planned
   - **Difficulty:** 1 / 5
   - **Prerequisites:** [`b81f9a7`](b81f9a7_polymorphic_sequence_length.md)
   - **Focus:** Support signed integer offsets (`int64_t`) across list and tuple accessors, enabling Python-style negative indexing with robust bounds validation.

1. **[Boolean Immortal Singletons & Truthiness](6c3a989_bool_singletons_and_truthiness.md)**

   - **ID:** `6c3a989`
   - **Status:** 📋 Planned
   - **Difficulty:** 1 / 5
   - **Prerequisites:** [`fc1cc81`](fc1cc81_none_immortal_singleton.md), [`b81f9a7`](b81f9a7_polymorphic_sequence_length.md)
   - **Focus:** Implement immortal boolean singleton objects (`True` and `False`), protect them from GC deallocation, introduce polymorphic truthiness evaluation (`object_is_truthy`, `object_to_bool`), and implement short-circuiting iteration predicates (`object_all`, `object_any`).

1. **[Small Integer Caching](70b20d3_small_integer_caching.md)**

   - **ID:** `70b20d3`
   - **Status:** 📋 Planned
   - **Difficulty:** 1 / 5
   - **Prerequisites:** [`fc1cc81`](fc1cc81_none_immortal_singleton.md)
   - **Focus:** Pre-allocate an immortal static cache of small integer objects (`[-128, 127]`), eliminating heap allocation churn for common numbers and introducing pointer identity semantics.

1. **[Type-Generic Numeric Object Construction](2607f83_generic_numeric_object_constructors.md)**

   - **ID:** `2607f83`
   - **Status:** 📋 Planned
   - **Difficulty:** 1 / 5
   - **Prerequisites:** [`393f420`](393f420_hybrid_gc_runtime.md)
   - **Focus:** Use C17 `_Generic` to select an existing VM constructor from a numeric expression's C type and evaluate the expression once.

1. **[Dynamic Resizable List Mutations](d7b5feb_dynamic_resizable_list.md)**

   - **ID:** `d7b5feb`
   - **Status:** ⏳ In Progress
   - **Difficulty:** 1 / 5
   - **Prerequisites:** [`b81f9a7`](b81f9a7_polymorphic_sequence_length.md)
   - **Focus:** Grow and mutate a list while preserving element order and ownership. Aim for amortized $O(1)$ append.

1. **[Variadic Object Packing Constructors](5b538ed_variadic_tuple_and_list_pack.md)**

   - **ID:** `5b538ed`
   - **Status:** 📋 Planned
   - **Difficulty:** 1 / 5
   - **Prerequisites:** [`f9c475f`](f9c475f_heap_allocated_variable_length_tuple.md)
   - **Focus:** Introduce variadic constructors (`tuple_new_pack`, `list_new_pack`) using `<stdarg.h>`, replacing hardcoded fixed-arity constructors (`tuple_new_1`, `tuple_new_2`, `tuple_new_3`) and mastering variadic unpacking and cleanup safety.

1. **[Sequence Reversal & Shallow Copy](37c67d7_sequence_reversal_and_shallow_copy.md)**

   - **ID:** `37c67d7`
   - **Status:** 📋 Planned
   - **Difficulty:** 1 / 5
   - **Prerequisites:** [`d7b5feb`](d7b5feb_dynamic_resizable_list.md)
   - **Focus:** Implement in-place sequence reversal (`list_reverse`) and shallow container cloning (`tuple_copy`, `list_copy`), mastering two-pointer in-place pointer swapping and reference count propagation.

1. **[Immutable ASCII String Object](e67154d_immutable_ascii_string_object.md)**

   - **ID:** `e67154d`
   - **Status:** 📋 Planned
   - **Difficulty:** 1 / 5
   - **Prerequisites:** [`393f420`](393f420_hybrid_gc_runtime.md)
   - **Focus:** Refactor the existing string object to store an immutable, length-prefixed ASCII payload and verify C string interoperability.

______

### Tier 2: Intermediate Arithmetic, Telemetry & Slabs (Difficulty 2)

1. **[Polymorphic Multiplication & Sequence Repetition](687b4cb_polymorphic_multiplication.md)**

   - **ID:** `687b4cb`
   - **Status:** 📋 Planned
   - **Difficulty:** 2 / 5
   - **Prerequisites:** [`b81f9a7`](b81f9a7_polymorphic_sequence_length.md)
   - **Focus:** Implement polymorphic binary multiplication (`multiply`) supporting numeric arithmetic (integer and float) and Python-style sequence repetition (string, list, tuple) with commutative operand ordering.

1. **[Complex Numbers & Arithmetic](212a3d8_complex_numbers.md)**

   - **ID:** `212a3d8`
   - **Status:** 📋 Planned
   - **Difficulty:** 2 / 5
   - **Prerequisites:** [`687b4cb`](687b4cb_polymorphic_multiplication.md), [`6c3a989`](6c3a989_bool_singletons_and_truthiness.md)
   - **Focus:** Introduce Python-style complex numbers (`COMPLEX`) with 64-bit IEEE 754 components, integrating into polymorphic arithmetic (`add`, `multiply`), truthiness evaluation, and lifecycle tracking without compiler-specific extensions.

1. **[Garbage Collector Telemetry & Allocation Statistics](330a2b1_gc_telemetry_and_metrics.md)**

   - **ID:** `330a2b1`
   - **Status:** 📋 Planned
   - **Difficulty:** 2 / 5
   - **Prerequisites:** [`393f420`](393f420_hybrid_gc_runtime.md)
   - **Focus:** Instrument the VM with a telemetry stats structure (`gc_stats_t`), tracking total allocations, freed bytes, sweep counts, and live object counts for runtime observability.

1. **[Single-Arena Object Slab Allocator](e10d642_object_slab_allocator.md)**

   - **ID:** `e10d642`
   - **Status:** 📋 Planned
   - **Difficulty:** 2 / 5
   - **Prerequisites:** [`9eef802`](9eef802_two_slot_allocation_pool.md), [`393f420`](393f420_hybrid_gc_runtime.md)
   - **Focus:** Scale the two-slot exercise to one fixed-size slab with a free list for reusable object-header slots.

1. **[Growing Slab Across Two Arenas](f7d7a47_standalone_multi_arena_slab.md)**

   - **ID:** `f7d7a47`
   - **Status:** 📋 Planned
   - **Difficulty:** 2 / 5
   - **Prerequisites:** [`e10d642`](e10d642_object_slab_allocator.md)
   - **Focus:** Grow the standalone slab by attaching another arena without moving any live slot.

1. **[Detach Empty Slab Arenas](5fbe342_trim_empty_slab_arenas.md)**

   - **ID:** `5fbe342`
   - **Status:** 📋 Planned
   - **Difficulty:** 2 / 5
   - **Prerequisites:** [`f7d7a47`](f7d7a47_standalone_multi_arena_slab.md)
   - **Focus:** Use pointer-to-pointer traversal to unlink empty arenas from the standalone slab and return their backing allocations.

1. **[Object Header Bitflags & Memory Layout](c87f151_object_header_bitflags.md)**

   - **ID:** `c87f151`
   - **Status:** 📋 Planned
   - **Difficulty:** 2 / 5
   - **Prerequisites:** [`6c3a989`](6c3a989_bool_singletons_and_truthiness.md)
   - **Focus:** Replace separate boolean fields in `object_t` with a packed bitflags field (`uint16_t flags`), mastering bitwise operations (`&`, `|`, `^`, `~`, `<<`), bitmasks, struct alignment boundaries, and padding reduction.

1. **[Dynamic String Builder & Safe Formatting](4911b8b_dynamic_string_builder.md)**

   - **ID:** `4911b8b`
   - **Status:** 📋 Planned
   - **Difficulty:** 2 / 5
   - **Prerequisites:** [`d7b5feb`](d7b5feb_dynamic_resizable_list.md), [`e67154d`](e67154d_immutable_ascii_string_object.md)
   - **Focus:** Build an amortized dynamic byte/string buffer (`string_builder_t`) supporting `sb_append()`, `sb_append_format()`, and `sb_build()`, mastering `snprintf` sizing semantics, geometric buffer growth, and safe null-termination guarantees.

1. **[Type Descriptor Tables & Function Pointer Dispatch](54d0d12_type_descriptor_vtables.md)**

   - **ID:** `54d0d12`
   - **Status:** 📋 Planned
   - **Difficulty:** 2 / 5
   - **Prerequisites:** [`687b4cb`](687b4cb_polymorphic_multiplication.md)
   - **Focus:** Replace monolithic `switch (obj->kind)` control flow with static type descriptor vtables (`type_spec_t`) holding function pointers for operations (`tp_add`, `tp_len`, `tp_dealloc`), mastering function pointer syntax, callback signatures, and open/closed dispatch tables in C.

1. **[Rich Comparisons & In-Place List Sorting](3f1132d_rich_comparisons_and_sorting.md)**

   - **ID:** `3f1132d`
   - **Status:** 📋 Planned
   - **Difficulty:** 2 / 5
   - **Prerequisites:** [`d7b5feb`](d7b5feb_dynamic_resizable_list.md), [`e67154d`](e67154d_immutable_ascii_string_object.md)
   - **Focus:** Define value equality and fallible ordering before using them to sort a list.

1. **[Object Hashing Protocol & Bitwise Hash Mixing](8782a4d_object_hashing_protocol.md)**

   - **ID:** `8782a4d`
   - **Status:** 📋 Planned
   - **Difficulty:** 2 / 5
   - **Prerequisites:** [`3f1132d`](3f1132d_rich_comparisons_and_sorting.md), [`6c3a989`](6c3a989_bool_singletons_and_truthiness.md)
   - **Focus:** Define fallible hashing for immutable keys and check it against the established equality relation.

1. **[Sequence Membership & Linear Search](13e2377_sequence_membership_and_search.md)**

   - **ID:** `13e2377`
   - **Status:** 📋 Planned
   - **Difficulty:** 2 / 5
   - **Prerequisites:** [`3f1132d`](3f1132d_rich_comparisons_and_sorting.md)
   - **Focus:** Implement polymorphic sequence membership testing (`seq_contains`), element index lookup (`seq_index`), and frequency counting (`seq_count`) across lists and tuples, mastering pointer identity fast-paths and the established value equality protocol.

1. **[Contiguous 2D Float Matrix & Elementwise Arithmetic](e67df2f_raw_float_matrix.md)**

   - **ID:** `e67df2f`
   - **Status:** 📋 Planned
   - **Difficulty:** 2 / 5
   - **Prerequisites:** [`687b4cb`](687b4cb_polymorphic_multiplication.md)
   - **Focus:** Implement a flat row-major 2D float matrix object (`matrix_t`), 2D elementwise get/set accessors with dimension validation, and polymorphic elementwise arithmetic operations.

1. **[Raw Byte Buffer Object (`bytes_t`)](52fb556_raw_byte_buffer.md)**

   - **ID:** `52fb556`
   - **Status:** 📋 Planned
   - **Difficulty:** 2 / 5
   - **Prerequisites:** [`d7b5feb`](d7b5feb_dynamic_resizable_list.md)
   - **Focus:** Implement a Python `bytes`/`bytearray` inspired flat contiguous `uint8_t` byte buffer object (`bytes_t`) supporting geometric buffer growth, byte-level mutation, and hexadecimal serialization.

1. **[ASCII Heap Visualizer](81a16cb_ascii_heap_visualizer.md)**

   - **ID:** `81a16cb`
   - **Status:** 📋 Planned
   - **Difficulty:** 2 / 5
   - **Prerequisites:** [`330a2b1`](330a2b1_gc_telemetry_and_metrics.md)
   - **Focus:** Build an ASCII pointer graph visualizer that renders live root frames, object topologies, reachable structures, and unreachable cyclic islands in the terminal.

1. **[Isolated Worker Thread & Thread-Local VM](99d514b_isolated_worker_thread.md)**

   - **ID:** `99d514b`
   - **Status:** 📋 Planned
   - **Difficulty:** 2 / 5
   - **Prerequisites:** [`509705c`](509705c_fallible_stack_and_frame_allocation.md)
   - **Focus:** Give each worker an isolated VM and a clear spawn, join, and cleanup contract. Keep thread primitives behind a platform boundary.

1. **[Thread-Safe Task Queue (Mutex & Condvar)](714027a_thread_safe_task_queue.md)**

   - **ID:** `714027a`
   - **Status:** 📋 Planned
   - **Difficulty:** 2 / 5
   - **Prerequisites:** [`99d514b`](99d514b_isolated_worker_thread.md)
   - **Focus:** Implement a concurrent bounded FIFO task queue using POSIX mutexes and condition variables, mastering mutual exclusion, condition wait loops, and thread shutdown protocols.

1. **[Straight-Line Bytecode VM](ac32280_straight_line_bytecode_vm.md)**

   - **ID:** `ac32280`
   - **Status:** 📋 Planned
   - **Difficulty:** 2 / 5
   - **Prerequisites:** [`509705c`](509705c_fallible_stack_and_frame_allocation.md)
   - **Focus:** Execute a hand-authored chunk on one operand stack and account for the lifetime of every operand and result.

1. **[Single-Source Opcode Metadata](1ced73b_single_source_opcode_metadata.md)**

   - **ID:** `1ced73b`
   - **Status:** 📋 Planned
   - **Difficulty:** 2 / 5
   - **Prerequisites:** [`ac32280`](ac32280_straight_line_bytecode_vm.md)
   - **Focus:** Use an X-macro list, designated initializers, and compile-time checks to keep opcode numbers and metadata synchronized.

______

### Tier 3: Advanced Views, Iterators, Pacing & Pools (Difficulty 3)

1. **[Multi-Arena Slab Integration for VM Object Headers](f682854_multi_arena_slab_chaining.md)**

   - **ID:** `f682854`
   - **Status:** 📋 Planned
   - **Difficulty:** 3 / 5
   - **Prerequisites:** [`f7d7a47`](f7d7a47_standalone_multi_arena_slab.md), [`509705c`](509705c_fallible_stack_and_frame_allocation.md)
   - **Focus:** Use the tested growing slab for mortal VM object headers and preserve both reclamation paths.

1. **[Strided Matrix Views, Zero-Copy Transpose & Base Retention](eb930e7_strided_matrix_views.md)**

   - **ID:** `eb930e7`
   - **Status:** 📋 Planned
   - **Difficulty:** 3 / 5
   - **Prerequisites:** [`e67df2f`](e67df2f_raw_float_matrix.md)
   - **Focus:** Generalize 2D matrix indexing to row and column strides, implement zero-copy transpose views (`matrix_transpose`) borrowing underlying storage, enforce GC base object retention, and implement matrix multiplication (`matrix_matmul`).

1. **[Retaining Sequence Views (`slice_t`)](c44db02_dynamic_slices_and_byte_buffers.md)**

   - **ID:** `c44db02`
   - **Status:** 📋 Planned
   - **Difficulty:** 3 / 5
   - **Prerequisites:** [`52fb556`](52fb556_raw_byte_buffer.md), [`b0c1d8b`](b0c1d8b_python_sequence_negative_indexing.md)
   - **Focus:** Build read-only zero-copy sequence views that keep their source alive and access mutable storage through current logical bounds.

1. **[Fixed-Capacity Hash Table with Linear Probing](5895af9_hash_maps_and_dictionaries.md)**

   - **ID:** `5895af9`
   - **Status:** 📋 Planned
   - **Difficulty:** 3 / 5
   - **Prerequisites:** [`8782a4d`](8782a4d_object_hashing_protocol.md)
   - **Focus:** Implement a classic dictionary with one fixed-capacity bucket array that stores keys and values inline, using open addressing with linear probing.

1. **[Cycle Iterator Object](586680e_cycle_iterator_object.md)**

   - **ID:** `586680e`
   - **Status:** 📋 Planned
   - **Difficulty:** 3 / 5
   - **Prerequisites:** [`b81f9a7`](b81f9a7_polymorphic_sequence_length.md), [`6c3a989`](6c3a989_bool_singletons_and_truthiness.md)
   - **Focus:** Implement an `itertools.cycle`-style circular iterator object that holds a reference to an underlying sequence, cycles through elements indefinitely via modular arithmetic, and integrates with the cycle collector.

1. **[Automatic GC Pacing & Allocation Thresholds](eaa403e_automatic_gc_pacing_and_thresholds.md)**

   - **ID:** `eaa403e`
   - **Status:** 📋 Planned
   - **Difficulty:** 3 / 5
   - **Prerequisites:** [`330a2b1`](330a2b1_gc_telemetry_and_metrics.md), [`509705c`](509705c_fallible_stack_and_frame_allocation.md)
   - **Focus:** Transition from purely manual collection calls to an automatic, threshold-driven GC pacing engine triggered during memory allocation.

1. **[Dual-Generation Tracking & Survivor Promotion](01be152_generational_garbage_collection.md)**

   - **ID:** `01be152`
   - **Status:** 📋 Planned
   - **Difficulty:** 3 / 5
   - **Prerequisites:** [`eaa403e`](eaa403e_automatic_gc_pacing_and_thresholds.md)
   - **Focus:** Introduce young and mature tracking regions and promotion during full collection. Measure survivor ages before introducing a nursery-only collection.

1. **[Multi-Size-Class Pool Allocator](7ebcf1a_size_class_pool_allocator.md)**

   - **ID:** `7ebcf1a`
   - **Status:** 📋 Planned
   - **Difficulty:** 3 / 5
   - **Prerequisites:** [`f682854`](f682854_multi_arena_slab_chaining.md)
   - **Focus:** Route small requests to two block sizes and measure the padding cost before adding more classes.

1. **[Cycle-Safe String Representation & Object Printing](bf0a981_cycle_safe_string_repr.md)**

   - **ID:** `bf0a981`
   - **Status:** 📋 Planned
   - **Difficulty:** 3 / 5
   - **Prerequisites:** [`4911b8b`](4911b8b_dynamic_string_builder.md)
   - **Focus:** Format core objects as human-readable strings (`object_to_string()`), detecting and suppressing recursive loops for cyclic structures (`[...]`), paving the way for the interactive REPL.

1. **[Binary Heap Graph Serialization](402c62c_binary_heap_serialization.md)**

   - **ID:** `402c62c`
   - **Status:** 📋 Planned
   - **Difficulty:** 3 / 5
   - **Prerequisites:** [`509705c`](509705c_fallible_stack_and_frame_allocation.md), [`e67154d`](e67154d_immutable_ascii_string_object.md), [`6c3a989`](6c3a989_bool_singletons_and_truthiness.md)
   - **Focus:** Serialize and deserialize heap object graphs to and from binary files using standard C streams (`FILE*`, `fwrite`, `fread`), mastering binary file format layouts, magic headers, endianness awareness, and stream error handling.

1. **[Shared-Nothing VM Worker Pool](c217b6d_shared_nothing_vm_worker_pool.md)**

   - **ID:** `c217b6d`
   - **Status:** 📋 Planned
   - **Difficulty:** 3 / 5
   - **Prerequisites:** [`714027a`](714027a_thread_safe_task_queue.md)
   - **Focus:** Build a persistent worker thread pool (`vm_pool_t`) where each worker thread maintains a dedicated, isolated VM instance, dispatching tasks through a thread-safe queue and collecting garbage locally.

1. **[Cross-VM Value Marshaling & Result Channels](dac4aea_cross_vm_marshaling_and_channels.md)**

   - **ID:** `dac4aea`
   - **Status:** 📋 Planned
   - **Difficulty:** 3 / 5
   - **Prerequisites:** [`c217b6d`](c217b6d_shared_nothing_vm_worker_pool.md), [`402c62c`](402c62c_binary_heap_serialization.md)
   - **Focus:** Bridge isolated thread heaps by implementing deep-copy value marshaling and thread-synchronized result channels (futures), preventing cross-heap pointer aliasing and GC use-after-free bugs.

1. **[Bytecode Local Slots & Control Flow](628262b_bytecode_locals_and_control_flow.md)**

   - **ID:** `628262b`
   - **Status:** 📋 Planned
   - **Difficulty:** 3 / 5
   - **Prerequisites:** [`ac32280`](ac32280_straight_line_bytecode_vm.md), [`6c3a989`](6c3a989_bool_singletons_and_truthiness.md)
   - **Focus:** Add frame-local slots, conditional jumps, and backward jumps with explicit stack effects.

1. **[Bytecode Verification](0cd42f8_bytecode_verification.md)**

   - **ID:** `0cd42f8`
   - **Status:** 📋 Planned
   - **Difficulty:** 3 / 5
   - **Prerequisites:** [`628262b`](628262b_bytecode_locals_and_control_flow.md)
   - **Focus:** Check instruction boundaries and stack effects before executing a chunk with branches and loops.

______

### Tier 4: Object Layout, Collections & Integration (Difficulty 4)

1. **[Full CPython-Style Offset-0 Hierarchy](222f6ce_cpython_offset0_hierarchy.md)**

   - **ID:** `222f6ce`
   - **Status:** 📋 Planned
   - **Difficulty:** 4 / 5
   - **Prerequisites:** [`54d0d12`](54d0d12_type_descriptor_vtables.md)
   - **Focus:** Eliminate the tagged union by adopting offset-0 base header embedding (`PyObject` style), and measure per-type representation costs.

1. **[Dictionary Tombstone Deletion & Dynamic Rehashing](e883213_dict_tombstone_deletion_and_rehashing.md)**

   - **ID:** `e883213`
   - **Status:** 📋 Planned
   - **Difficulty:** 4 / 5
   - **Prerequisites:** [`5895af9`](5895af9_hash_maps_and_dictionaries.md)
   - **Focus:** Extend the dictionary with tombstone markers for safe key deletion (`dict_del`) without breaking probe sequences, and rebuild or grow the classic single-array table when probe occupancy reaches the chosen threshold.

1. **[Compact Dictionary with Sparse Indices and Dense Entries](d3884b6_compact_dictionary_sparse_dense.md)**

   - **ID:** `d3884b6`
   - **Status:** 📋 Planned
   - **Difficulty:** 4 / 5
   - **Prerequisites:** [`e883213`](e883213_dict_tombstone_deletion_and_rehashing.md)
   - **Focus:** Replace the classic single bucket array with a sparse probe index and a dense array of key-value entries. Preserve insertion order and measure the trade-offs against the classic layout.

1. **[Doubly Linked Lists (`linked_list_t`)](11c2c6a_doubly_linked_lists.md)**

   - **ID:** `11c2c6a`
   - **Status:** 📋 Planned
   - **Difficulty:** 4 / 5
   - **Prerequisites:** [`393f420`](393f420_hybrid_gc_runtime.md)
   - **Focus:** Implement node-based doubly linked lists with mutual `prev`/`next` reference cycles to stress-test cyclic GC discovery, traversal, and reclamation.

1. **[Weak References & Non-Owning Pointers (`weakref_t`)](a7ca40b_weak_references_and_non_owning_pointers.md)**

   - **ID:** `a7ca40b`
   - **Status:** 📋 Planned
   - **Difficulty:** 4 / 5
   - **Prerequisites:** [`fc1cc81`](fc1cc81_none_immortal_singleton.md)
   - **Focus:** Add non-owning handles that clear when a target dies by reference counting or tracing collection.

1. **[Interactive Memory REPL](0fcfad7_interactive_memory_repl.md)**

   - **ID:** `0fcfad7`
   - **Status:** 📋 Planned
   - **Difficulty:** 4 / 5
   - **Prerequisites:** [`bf0a981`](bf0a981_cycle_safe_string_repr.md), [`81a16cb`](81a16cb_ascii_heap_visualizer.md), [`e883213`](e883213_dict_tombstone_deletion_and_rehashing.md), [`509705c`](509705c_fallible_stack_and_frame_allocation.md)
   - **Focus:** Build a small interactive heap lab for exploring frames, references, and the baseline collector using scripted commands.

1. **[Page-Aligned PyMalloc with Bitmask Pool Recovery](a929415_page_aligned_pymalloc.md)**

   - **ID:** `a929415`
   - **Status:** 📋 Planned
   - **Difficulty:** 4 / 5
   - **Prerequisites:** [`7ebcf1a`](7ebcf1a_size_class_pool_allocator.md)
   - **Focus:** Recover a pool allocation’s owner and size class without a caller-supplied size. Compare an aligned-address shortcut with a portable ownership lookup.

1. **[Bytecode Calls, Returns & Unwinding](eb33886_bytecode_calls_and_unwinding.md)**

   - **ID:** `eb33886`
   - **Status:** 📋 Planned
   - **Difficulty:** 4 / 5
   - **Prerequisites:** [`0cd42f8`](0cd42f8_bytecode_verification.md)
   - **Focus:** Call bytecode functions and preserve frame ownership on normal return and error unwinding.

1. **[A Small Source-to-Bytecode Compiler](eff9bb5_small_source_to_bytecode_compiler.md)**

   - **ID:** `eff9bb5`
   - **Status:** 📋 Planned
   - **Difficulty:** 4 / 5
   - **Prerequisites:** [`0cd42f8`](0cd42f8_bytecode_verification.md)
   - **Focus:** Translate a small expression language to verified bytecode and compare its behavior with hand-authored chunks.

______

### Tier 5: Closures & Generational GC (Difficulty 5)

1. **[Function Objects & Closures (`closure_t`)](a0c00e1_closures_and_lexical_environments.md)**

   - **ID:** `a0c00e1`
   - **Status:** 📋 Planned
   - **Difficulty:** 5 / 5
   - **Prerequisites:** [`e883213`](e883213_dict_tombstone_deletion_and_rehashing.md), [`509705c`](509705c_fallible_stack_and_frame_allocation.md)
   - **Focus:** Implement first-class function objects that capture lexical environment scopes, holding references to parent frames and variables beyond their stack lifetimes.

1. **[Remembered Sets, Write Barriers & Minor Generational GC](034b527_generational_write_barriers_and_minor_gc.md)**

   - **ID:** `034b527`
   - **Status:** 📋 Planned
   - **Difficulty:** 5 / 5
   - **Prerequisites:** [`01be152`](01be152_generational_garbage_collection.md), [`d7b5feb`](d7b5feb_dynamic_resizable_list.md)
   - **Focus:** Track old-to-young references so nursery collection preserves live young objects across mutation, promotion, and full collection.

1. **[Cycle Collection by Trial Deletion](f1af42e_trial_deletion_cycle_collection.md)**

   - **ID:** `f1af42e`
   - **Status:** 📋 Planned
   - **Difficulty:** 5 / 5
   - **Prerequisites:** [`509705c`](509705c_fallible_stack_and_frame_allocation.md), [`330a2b1`](330a2b1_gc_telemetry_and_metrics.md)
   - **Focus:** Compare synchronous trial deletion with full tracing on the same reference-counted heap graphs.
