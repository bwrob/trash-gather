"""Check tracked text files for trailing whitespace and a single final newline."""

from pathlib import Path

import typer


def main(files: list[Path]) -> None:
    """Report whitespace problems without editing the files."""
    failed = False
    for path in files:
        data = path.read_bytes()
        for number, line in enumerate(data.splitlines(), start=1):
            if line.endswith((b" ", b"\t")):
                typer.echo(f"{path}:{number}: trailing whitespace")
                failed = True
        if data and (not data.endswith(b"\n") or data.endswith((b"\n\n", b"\n\r\n"))):
            typer.echo(f"{path}: expected one final newline")
            failed = True
    if failed:
        raise typer.Exit(1)


if __name__ == "__main__":
    typer.run(main)
