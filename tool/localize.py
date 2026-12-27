"""Refresh the tracked Dart translations from Flutter's temporary output."""
from pathlib import Path
import re
import subprocess

root = Path(__file__).resolve().parents[1]
generated = root / "build/l10n"
target = root / "lib/l10n"
fallback = re.compile(
    r"^  /// No description provided for @(\w+)\.\n"
    r"  ///\n  /// In pt, this message translates to:\n"
    r"  /// \*\*.*\*\*\n(?=  String (?:get )?\1\b)",
    re.MULTILINE,
)


def refresh():
    for suffix in ("", "_en", "_pt"):
        name = f"app_localizations{suffix}.dart"
        source = (generated / name).read_text(encoding="utf-8")
        if not suffix:
            source = fallback.sub("", source)
            if "/// No description provided for @" in source:
                raise ValueError("Unexpected Flutter documentation format")
        (target / name).write_text(source, encoding="utf-8", newline="\n")


if __name__ == "__main__":
    subprocess.run(["flutter", "gen-l10n"], cwd=root, check=True)
    refresh()
    from web_messages import generate
    generate()
