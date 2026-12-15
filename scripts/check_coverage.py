"""Verify exact line coverage for each runtime C translation unit."""

import shutil
import subprocess
from pathlib import Path
from tempfile import TemporaryDirectory

ROOT = Path(__file__).resolve().parent.parent
DEMO = ROOT / "src/main.c"


def read_report(report: Path) -> tuple[Path, set[str], int]:
    """Return the source path, uncovered line numbers, and executable line count."""
    records = [line.split(":", 2) for line in report.read_text().splitlines()]
    source = next(
        text.removeprefix("Source:")
        for _, number, text in records
        if number.strip() == "0" and text.startswith("Source:")
    )
    executable = [
        (count.strip(), number.strip())
        for count, number, _ in records
        if number.strip() != "0" and count.strip() != "-"
    ]
    missed = {number for count, number in executable if count in {"0", "#####", "====="}}
    return (ROOT / source).resolve(), missed, len(executable)


def verify_reports(directory: Path, sources: set[Path]) -> bool:
    """Require exactly one complete, nonempty report for each expected source."""
    pending = sources.copy()
    complete = True
    for report in sorted(directory.glob("*.gcov")):
        source, missed, total = read_report(report)
        if source not in sources:
            continue
        path = source.relative_to(ROOT)
        if source not in pending or missed or not total:
            lines = ", ".join(sorted(missed, key=int)) or "none"
            print(f"{path}: incomplete or duplicate coverage report (uncovered lines: {lines})")
            complete = False
        else:
            print(f"{path}: 100.00% of {total} lines")
        pending.discard(source)

    for source in sorted(pending):
        print(f"{source.relative_to(ROOT)}: missing coverage report")
    return complete and not pending


def main() -> int:
    """Generate fresh gcov reports and verify runtime source coverage."""
    sources = set((ROOT / "src").rglob("*.c")) - {DEMO}
    if not sources:
        print("No runtime sources found.")
        return 1
    command = ["xcrun", "llvm-cov", "gcov"] if shutil.which("xcrun") else ["gcov"]
    objects = [
        str(
            ROOT
            / "bin"
            / f"{source.relative_to(ROOT).with_suffix('').as_posix().replace('/', '_')}.o"
        )
        for source in sorted(sources)
    ]
    with TemporaryDirectory(prefix="trash-gather-coverage-") as tmp:
        directory = Path(tmp)
        (directory / "src").symlink_to(ROOT / "src", target_is_directory=True)
        subprocess.run(
            [*command, "-p", *objects], cwd=directory, stdout=subprocess.DEVNULL, check=True
        )
        return int(not verify_reports(directory, sources))


if __name__ == "__main__":
    raise SystemExit(main())
