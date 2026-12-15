default: test

# ==============================================================================
# Global Configuration Variables (Single Source of Truth)
# ==============================================================================
# Root include directory for runtime sources

SRC_INCS := "-Isrc "

# Language Standards

export C_STD := "c17"
export CPP_STD := "c++17"

# C Compiler & Build Tooling

CC := "gcc"
CFLAGS := "-Wall -Wextra -Wswitch -Wshadow -Wstrict-prototypes -Werror -std=" + C_STD + " -g -fsanitize=address,undefined -fno-sanitize-recover=all " + SRC_INCS + "-isystem vendor/munit -isystem vendor/bootlib"
SRC_CFLAGS := CFLAGS + " -Wpedantic"
COV_FLAGS := CFLAGS + " --coverage"
SRC_COV_FLAGS := SRC_CFLAGS + " --coverage"
BIN_DIR := "bin"

# Dynamically discover all runtime source modules in src/ (excluding main.c)

SRC_OBJS := `find src -name '*.c' ! -name 'main.c' | sort | sed 's|\.c$||;s|/|_|g;s|^|bin/|;s|$|.o|' | tr '\n' ' '`
BENCH_SRC_OBJS := `find src -name '*.c' ! -name 'main.c' | sort | sed 's|\.c$||;s|/|_|g;s|^|bin/bench_|;s|$|.o|' | tr '\n' ' '`
TEST_OBJS := `find tests -name 'test_*.c' ! -name 'test_runner.c' | sort | sed 's|\.c$||;s|/|_|g;s|^|bin/|;s|$|.o|' | tr '\n' ' '`

# Docstring Linting Scope (directories passed to scripts/lint_docstrings.py)

DOC_LINT_DIRS := "vendor/bootlib bench tests"

# Benchmark Configuration (Google Benchmark / C++)

BENCH_CC := "clang"
BENCH_CXX := "clang++"
BREW_BENCH_INC := `pkg-config --cflags-only-I benchmark 2>/dev/null || if [ -d /opt/homebrew/opt/google-benchmark/include ]; then echo "-I/opt/homebrew/opt/google-benchmark/include"; elif [ -d /usr/local/opt/google-benchmark/include ]; then echo "-I/usr/local/opt/google-benchmark/include"; fi`
BREW_BENCH_LIB := `pkg-config --libs benchmark 2>/dev/null || if [ -d /opt/homebrew/opt/google-benchmark/lib ]; then echo "-L/opt/homebrew/opt/google-benchmark/lib -lbenchmark -pthread"; else echo "-lbenchmark -pthread"; fi`
BENCH_CFLAGS := "-O3 -DNDEBUG -Wall -Wextra -Wswitch -Werror -std=" + C_STD + " " + SRC_INCS + "-isystem vendor/munit -isystem vendor/bootlib"
BENCH_FLAGS := "-O3 -DNDEBUG -Wall -Wextra -Werror -std=" + CPP_STD + " " + SRC_INCS + "-isystem vendor/bootlib " + BREW_BENCH_INC
BENCH_LIBS := BREW_BENCH_LIB

# ==============================================================================

# Build all binaries and generate compile_commands.json
all: test build compiledb

# Create build output directory
[private]
mkdir-bin:
    @mkdir -p {{ BIN_DIR }}

# Compile munit object
[private]
@munit-obj: mkdir-bin
    {{ CC }} {{ CFLAGS }} -Wno-error -Wno-shadow -c vendor/munit/munit.c -o {{ BIN_DIR }}/munit.o

# Compile src objects
[private]
@src-objs: mkdir-bin
    {{ CC }} {{ CFLAGS }} -include bootlib.h -c vendor/bootlib/bootlib.c -o {{ BIN_DIR }}/bootlib.o
    @set -e; for f in $(find src -name '*.c' ! -name 'main.c'); do \
        obj=$(printf '%s' "$f" | sed 's|\.c$||;s|/|_|g'); \
        {{ CC }} {{ SRC_CFLAGS }} -include bootlib.h -c "$f" -o "{{ BIN_DIR }}/${obj}.o"; \
    done

# Compile test runner binary
@test-build: src-objs munit-obj
    @set -e; for f in $(find tests -name '*.c'); do \
        obj=$(printf '%s' "$f" | sed 's|\.c$||;s|/|_|g'); \
        {{ CC }} {{ CFLAGS }} -include bootlib.h -c "$f" -o "{{ BIN_DIR }}/${obj}.o"; \
    done
    {{ CC }} {{ CFLAGS }} {{ BIN_DIR }}/bootlib.o {{ SRC_OBJS }} {{ BIN_DIR }}/munit.o {{ TEST_OBJS }} {{ BIN_DIR }}/tests_test_runner.o -o {{ BIN_DIR }}/test_runner

# Run unit tests (only displaying errors, failures, and summary)
@test *args="": test-build
    uv run python scripts/run_tests.py {{ args }}

# Run unit tests in verbose mode (displaying all passing and failing tests)
test-verbose *args="": test-build
    ./{{ BIN_DIR }}/test_runner {{ args }}

# List all available unit tests
test-list: test-build
    ./{{ BIN_DIR }}/test_runner --list

# Run tests matching a specific pattern or prefix (e.g. `just test-filter trace` or `just test-filter stack`)
@test-filter pattern: test-build
    @TESTS=$(./{{ BIN_DIR }}/test_runner --list | grep -- {{ quote(pattern) }}); \
    if [ -z "$TESTS" ]; then \
        printf "No tests matched pattern: '%s'\n" {{ quote(pattern) }}; exit 1; \
    else \
        uv run python scripts/run_tests.py $TESTS; \
    fi

# Run interactive LLDB debugger on test suite with --no-fork (or on matching test pattern)
debug filter="": test-build
    @if [ -z {{ quote(filter) }} ]; then \
        lldb -- ./{{ BIN_DIR }}/test_runner --no-fork; \
    else \
        TESTS=$(./{{ BIN_DIR }}/test_runner --list | grep -- {{ quote(filter) }}); \
        if [ -z "$TESTS" ]; then \
            printf "No tests matched pattern: '%s'\n" {{ quote(filter) }}; exit 1; \
        else \
            lldb -- ./{{ BIN_DIR }}/test_runner --no-fork $TESTS; \
        fi; \
    fi

# Continuous watch mode: auto-recompiles and tests on any .c/.h/.py file save
watch:
    watchexec -e c,h,cpp,py "just test"

# Inspect OS-level memory leaks on macOS
[macos]
leaks: test-build
    leaks --atExit -- ./{{ BIN_DIR }}/test_runner

# Require complete line coverage for all runtime translation units
coverage: mkdir-bin
    @rm -f {{ BIN_DIR }}/*.gcda {{ BIN_DIR }}/*.gcno
    {{ CC }} {{ CFLAGS }} -Wno-error -Wno-shadow -c vendor/munit/munit.c -o {{ BIN_DIR }}/munit.o
    {{ CC }} {{ CFLAGS }} -include bootlib.h -c vendor/bootlib/bootlib.c -o {{ BIN_DIR }}/bootlib.o
    @set -e; for f in $(find src -name '*.c' ! -name 'main.c'); do \
        obj=$(printf '%s' "$f" | sed 's|\.c$||;s|/|_|g'); \
        {{ CC }} {{ SRC_COV_FLAGS }} -include bootlib.h -c "$f" -o "{{ BIN_DIR }}/${obj}.o"; \
    done
    @set -e; for f in $(find tests -name '*.c'); do \
        obj=$(printf '%s' "$f" | sed 's|\.c$||;s|/|_|g'); \
        {{ CC }} {{ CFLAGS }} -include bootlib.h -c "$f" -o "{{ BIN_DIR }}/${obj}.o"; \
    done
    {{ CC }} {{ COV_FLAGS }} {{ BIN_DIR }}/bootlib.o {{ SRC_OBJS }} {{ BIN_DIR }}/munit.o {{ TEST_OBJS }} {{ BIN_DIR }}/tests_test_runner.o -o {{ BIN_DIR }}/cov_runner
    TRASH_GATHER_TEST_RUNNER={{ BIN_DIR }}/cov_runner uv run python scripts/run_tests.py
    uv run python scripts/check_coverage.py

# Build the main sandbox executable
build: src-objs
    {{ CC }} {{ SRC_CFLAGS }} -include bootlib.h -c src/main.c -o {{ BIN_DIR }}/main.o
    {{ CC }} {{ SRC_CFLAGS }} {{ BIN_DIR }}/bootlib.o {{ SRC_OBJS }} {{ BIN_DIR }}/main.o -o {{ BIN_DIR }}/main_app

# Run the main sandbox executable
run: build
    ./{{ BIN_DIR }}/main_app

# Exercise the standalone demo and verify its bootlib leak check
smoke: build
    @output=$(./{{ BIN_DIR }}/main_app) || exit $?; printf '%s\n' "$output"; \
        printf '%s\n' "$output" | grep -Fxq 'All memory cleanly freed!'

# Remove build artifacts and temporary files
clean:
    rm -rf {{ BIN_DIR }} *.gcov

# Generate compile_commands.json for clangd / language server intelligence
compiledb:
    uv run python scripts/gen_compile_commands.py

# Format all C/C++, Python, Markdown, TOML, and justfile sources
format: format-c format-py format-md format-toml format-just

# Format all C/C++ source and header files using clang-format
format-c:
    find src tests bench vendor/bootlib -type f \( -name '*.[ch]' -o -name '*.cpp' \) | xargs uv run clang-format -i

# Check C/C++ formatting without modifying files
format-c-check:
    find src tests bench vendor/bootlib -type f \( -name '*.[ch]' -o -name '*.cpp' \) | xargs uv run clang-format --dry-run --Werror

# Format Markdown documentation and skills with rumdl
format-md:
    uv run rumdl fmt

# Check Markdown formatting without modifying files
format-md-check:
    uv run rumdl fmt --check

# Lint Markdown files with rumdl
lint-md:
    uv run rumdl check

# Format TOML configuration files using taplo
format-toml:
    taplo format

# Check TOML formatting without modifying files
format-toml-check:
    taplo format --check

# Format justfile using just --fmt
format-just:
    just --unstable --fmt

# Check justfile formatting without modifying files
format-just-check:
    just --unstable --fmt --check

# Check Python formatting without modifying files
format-py-check:
    uv run ruff format --check scripts/

# Check all formatting without modifying files
format-check: format-c-check format-py-check format-md-check format-toml-check format-just-check

# Check Python code formatting, linting, types, and cognitive complexity (ruff, pyrefly, complexipy)
lint-py:
    uv run ruff check scripts/
    uv run ruff format --check scripts/
    uv run pyrefly check scripts/
    uv run complexipy

# Automatically format Python scripts and fix lint issues
format-py:
    uv run ruff format scripts/
    uv run ruff check --fix scripts/

# Run docstring linting across configured DOC_LINT_DIRS
lint-docs:
    uv run python scripts/lint_docstrings.py {{ DOC_LINT_DIRS }}

# Check C sources, bootlib, and tests for compiler warnings with -Werror (fast syntax-only pass)
lint-c-warnings:
    {{ CC }} {{ SRC_CFLAGS }} -include bootlib.h -fsyntax-only $(find src -name '*.c')
    {{ CC }} {{ CFLAGS }} -include bootlib.h -fsyntax-only vendor/bootlib/bootlib.c $(find tests -name '*.c')

# Run static analysis on C source files, bootlib, and tests using clang-tidy
lint-c:
    clang-tidy $(find src -name '*.c') vendor/bootlib/bootlib.c $(find tests -name '*.c') -- -std={{ C_STD }} {{ SRC_INCS }}-Ivendor/munit -Ivendor/bootlib -include bootlib.h

# Synchronize the roadmap index and Mermaid dependency graph
update-dag:
    uv run python scripts/generate_roadmap_dag.py

# Generate Mermaid DAG of C header dependencies and save to docs/header_dag.mmd
header-dag:
    uv run python scripts/generate_header_dag.py --output docs/header_dag.mmd

# Synchronize header DAG in docs/header_dag.mmd and root README.md
update-header-dag: header-dag
    uv run python scripts/update_readme_header_dag.py

# Verify that C header dependencies form a strict DAG and README.md is in sync
lint-header-dag:
    uv run python scripts/generate_header_dag.py --check-dag > /dev/null
    uv run python scripts/update_readme_header_dag.py --check

# Verify that all C header files compile in total isolation without external dependencies
lint-headers-standalone:
    uv run python scripts/lint_headers_standalone.py

# Validate roadmap milestone hash IDs, DAG consistency, and markdown links
lint-roadmap:
    uv run --directory scripts python -m unittest -q test_roadmap
    uv run python scripts/lint_roadmap.py

# Scaffold a new roadmap milestone writeup from template
new-milestone slug title="" difficulty="3":
    uv run python scripts/new_milestone.py --difficulty {{ quote(difficulty) }} -- {{ quote(slug) }} {{ quote(title) }}

# Validate parity between resources directory and references.bib
lint-resources:
    uv run python scripts/lint_resources.py

# Search Library Genesis for a book not yet in resources/
libgen-search query limit="5":
    uv run python .agents/skills/research-libgen/scripts/libgen_fetch.py search {{ quote(query) }} --limit {{ quote(limit) }}

# Download a new book to resources/ and register it in resources/references.bib
libgen-download query format="pdf":
    uv run python .agents/skills/research-libgen/scripts/libgen_fetch.py download {{ quote(query) }} --preferred-format {{ quote(format) }}

# Index textbooks in resources/ into local LanceDB vector database
rag-index book="":
    uv run python scripts/resources_rag/rag.py index {{ if book != "" { "--book " + quote(book) } else { "" } }}

# Perform semantic search across indexed literature
rag-search query book="" limit="5":
    uv run python scripts/resources_rag/rag.py search {{ quote(query) }} {{ if book != "" { "--book " + quote(book) } else { "" } }} --limit {{ quote(limit) }}

# Show statistics of indexed literature in LanceDB
rag-stats:
    uv run python scripts/resources_rag/rag.py stats

# Inspect exact memory layout, field offsets, and padding holes of a C struct
struct-layout name file="src/vm_objects/object.c":
    uv run python scripts/struct_layout.py inspect {{ quote(name) }} --file {{ quote(file) }}

# Compile C code snippet on Compiler Explorer (Godbolt) and display machine assembly
godbolt code compiler="cclang1810" options="-O3 -std=c17":
    uv run python scripts/godbolt.py {{ quote(code) }} --compiler {{ quote(compiler) }} --options {{ quote(options) }}

# View lines from canonical CPython runtime source code
cpython-view file start="1" end="80":
    uv run python scripts/cpython_explorer.py view {{ quote(file) }} --start {{ quote(start) }} --end {{ quote(end) }}

# Search keyword or symbol in canonical CPython source code
cpython-search query file="tuple":
    uv run python scripts/cpython_explorer.py search {{ quote(query) }} --file {{ quote(file) }}

# Run static analysis and formatting checks across all languages and project invariants
lint: lint-c-warnings lint-c lint-docs lint-header-dag lint-headers-standalone lint-roadmap lint-resources lint-py lint-md format-check

# Install development dependencies via Homebrew Brewfile (macOS)
[macos]
install-deps:
    brew bundle

# Compile src objects for benchmarks (without bootlib override or sanitizers)
[private]
bench-objs: mkdir-bin
    {{ BENCH_CC }} {{ BENCH_CFLAGS }} -DBOOTLIB_NO_OVERRIDE -c vendor/bootlib/bootlib.c -o {{ BIN_DIR }}/bench_bootlib.o
    @set -e; for f in $(find src -name '*.c' ! -name 'main.c'); do \
        obj=$(printf '%s' "$f" | sed 's|\.c$||;s|/|_|g'); \
        {{ BENCH_CC }} {{ BENCH_CFLAGS }} -DBOOTLIB_NO_OVERRIDE -c "$f" -o "{{ BIN_DIR }}/bench_${obj}.o"; \
    done

# Compile benchmark runner binary
bench-build: bench-objs
    {{ BENCH_CXX }} {{ BENCH_FLAGS }} bench/bench_gc.cpp {{ BIN_DIR }}/bench_bootlib.o {{ BENCH_SRC_OBJS }} {{ BENCH_LIBS }} -o {{ BIN_DIR }}/bench_runner

# Compile and run Google Benchmark performance benchmarks
bench: bench-build
    ./{{ BIN_DIR }}/bench_runner

# Run read-only prek checks across all tracked files
check:
    uv run prek run --all-files

# Install Git pre-commit hook via prek
setup-hooks:
    uv run prek install
