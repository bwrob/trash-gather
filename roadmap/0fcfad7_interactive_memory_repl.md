# Milestone: Interactive Memory REPL

**ID:** `0fcfad7`\
**Status:** Planned\
**Difficulty:** 4 / 5\
**Focus:** Build a small interactive heap lab for exploring frames, references, and the baseline collector using scripted commands.\
**Prerequisites:** [Cycle-Safe String Representation & Object Printing](bf0a981_cycle_safe_string_repr.md), [ASCII Heap Visualizer](81a16cb_ascii_heap_visualizer.md), [Heap Retaining Paths via BFS](aeb3e7f_heap_retaining_paths_bfs.md), [Prefix Trie for Symbols & Command Lookup](6bbf06c_prefix_trie_symbol_lookup.md), [Dictionary Tombstone Deletion & Dynamic Rehashing](e883213_dict_tombstone_deletion_and_rehashing.md), [Fallible Stack and Frame Allocation Hardening](509705c_fallible_stack_and_frame_allocation.md)

______

## 1. Objective & Technical Scope

1. Add an interactive mode to the sandbox for naming values, changing references, pushing and popping frames, triggering collection, and inspecting the live graph.
1. Reuse cycle-safe display, the heap visualizer, BFS retaining-path queries (`why <name>`), the prefix trie for command dispatch/completion, and the dictionary for bindings. Keep the existing deterministic `just smoke` path available for CI. Full expression evaluation and specialized runtime controls are outside the first interactive exercise.

______

## 2. Architectural Design & Invariants

1. Each binding has an owning location whose lifetime is clear when a frame is popped. Transient parser state does not become an accidental GC root.
1. Validate command input and define what failed commands leave observable. Session exit and EOF release bindings, frames, and temporary allocations.

______

## 3. Systems Concepts & Guiding Questions

1. **First prediction**: Two names point to the same list. Remove one binding and trigger collection. What should the other binding and heap graph show?
1. **Follow-up case**: A command fails after reading a valid prefix. What state must remain unchanged before the next prompt?

______

## 4. Implementation Steps & Touchpoints

1. Start with a command loop testable using scripted streams. Add one command that binds and prints a value, then add frame push and pop.
1. Add graph and manual GC commands using the existing collector. Integrate interactive launch in the [sandbox entry point](../src/main.c) with a deterministic smoke path.

______

## 5. Verification & Acceptance Criteria

1. Use scripted transcripts for normal commands, malformed input, aliasing, frame pop, early EOF, and manual GC. Verify the prompt recovers from rejected input.
1. Run `just smoke`, `just test`, `just coverage`, `just lint`, and `just check`, and verify `boot_all_freed()` on session exit.

______

## 6. Recommended Reading & External References

1. **Before Implementation (Conceptual Foundations)**:
   - [Robert Nystrom — *Crafting Interpreters* (Genever Benning, 2021)](../resources/nystrom_2021_crafting_interpreters.pdf): Chapter 3 (The Lox Language) and Chapter 14 (Chunks of Bytecode), detailing REPL loop implementation, prompt input reading, and incremental bytecode execution.
   - [Kenneth A. Reek — *Pointers on C* (Addison-Wesley, 1998)](../resources/reek_1998_pointers_on_c.pdf): Chapter 15 (Input/Output Functions, §Standard I/O), explaining line-buffered input reading via `fgets`, tokenization, and command dispatch.
   - [Building Read-Eval-Print Loops in C Systems](https://en.wikipedia.org/wiki/Read%E2%80%93eval%E2%80%93print_loop): Designing clean command dispatch, input line parsing, and execution loop state.
   - [Standard I/O Streams and Line Buffering in C](https://en.cppreference.com/w/c/io): Safely reading user input, handling EOF, and emitting formatted error diagnostics.
1. **After Implementation (Deep Dives & Systems Context)**:
   - [CPython Parser/myreadline.c Terminal Architecture](https://github.com/python/cpython/blob/main/Parser/myreadline.c): How the Python interactive shell interfaces with terminal streams and handles user interrupts.
   - [The Lua Standalone Interpreter Source (lua.c)](https://www.lua.org/source/5.4/lua.c.html): Compact, elegant architecture of a production REPL in clean ANSI C.
