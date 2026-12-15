#!/usr/bin/env python3
"""
Generate compile_commands.json for clangd / language servers in trash-gather.
Enables full jump-to-definition, type hover, auto-completion, and inline diagnostics.
"""

import glob
import json
import os
from pathlib import Path

from project_config import (
    WORKSPACE_ROOT,
    get_bench_include_flags,
    get_c_standard,
    get_cpp_standard,
)


def generate_compile_commands() -> None:
    workspace_root = str(WORKSPACE_ROOT)
    c_std = get_c_standard()
    cpp_std = get_cpp_standard()

    base_cflags = (
        f"gcc -Wall -Wextra -Wswitch -Wshadow -Wstrict-prototypes -Werror -std={c_std} "
        "-g -fsanitize=address,undefined -fno-sanitize-recover=all "
        "-Isrc -isystem vendor/munit -isystem vendor/bootlib"
    )
    src_cflags = f"{base_cflags} -Wpedantic -include bootlib.h"
    test_cflags = f"{base_cflags} -include bootlib.h"
    munit_cflags = f"{base_cflags} -Wno-error -Wno-shadow"

    extra_inc = " ".join(get_bench_include_flags())
    bench_flags = (
        f"clang++ -O3 -DNDEBUG -Wall -Wextra -Werror -std={cpp_std} "
        f"-Isrc -isystem vendor/bootlib {extra_inc}"
    ).strip()

    entries: list[dict[str, str]] = []

    # C source files in src, tests, vendor
    c_files = (
        glob.glob(os.path.join(workspace_root, "src", "**", "*.c"), recursive=True)
        + glob.glob(os.path.join(workspace_root, "tests", "**", "*.c"), recursive=True)
        + [
            os.path.join(workspace_root, "vendor", "bootlib", "bootlib.c"),
            os.path.join(workspace_root, "vendor", "munit", "munit.c"),
        ]
    )

    for src in sorted(c_files):
        rel_path = os.path.relpath(src, workspace_root)
        if Path(src).name == "munit.c":
            cmd = munit_cflags
        elif rel_path.startswith("src" + os.sep):
            cmd = src_cflags
        else:
            cmd = test_cflags
        entries.append(
            {
                "directory": workspace_root,
                "command": f"{cmd} -c {rel_path}",
                "file": rel_path,
            }
        )

    # C++ benchmark files
    cpp_files = glob.glob(os.path.join(workspace_root, "bench", "*.cpp"))
    for bench in sorted(cpp_files):
        rel_path = os.path.relpath(bench, workspace_root)
        entries.append(
            {
                "directory": workspace_root,
                "command": f"{bench_flags} -c {rel_path}",
                "file": rel_path,
            }
        )

    output_path = os.path.join(workspace_root, "compile_commands.json")
    with open(output_path, "w", encoding="utf-8") as f:
        json.dump(entries, f, indent=2)

    print(f"Generated compile_commands.json ({len(entries)} translation units) for clangd / LSP.")


if __name__ == "__main__":
    generate_compile_commands()
