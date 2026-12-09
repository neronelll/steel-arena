"""Run deterministic geometry and VFX lifecycle checks with the Luau CLI.

The harness supplies the Roblox value types and instance operations used by
the pure rendering modules. Visual acceptance requires Studio.
"""

import argparse
from pathlib import Path
import re
import subprocess
import tempfile


TESTS = Path(__file__).resolve().parent
PROJECT = TESTS.parent
MODULES = (
    "shared/VfxTuning",
    "shared/CombatVfx",
    "shared/Settings",
    "shared/Builds",
    "client/Vfx/Pool",
    "client/Vfx/Runtime",
    "client/Vfx/Geometry",
    "client/Vfx/Styles",
    "client/Vfx/Telegraphs",
    "client/Vfx/PreviewTimeline",
    "client/Vfx/FeedbackBudget",
)
REQUIRE = re.compile(r"require\((?:script\.Parent|Shared)\.(\w+)\)")


def assemble() -> str:
    pieces = [(TESTS / "VfxRobloxStub.luau").read_text(encoding="utf-8"), "local modules = {}"]
    registered = set()
    for path in MODULES:
        module = Path(path).name
        body = (PROJECT / "src" / f"{path}.luau").read_text(encoding="utf-8")
        for dependency in REQUIRE.findall(body):
            if dependency not in registered:
                raise ValueError(f"{module} references an unloaded dependency {dependency}")
        body = REQUIRE.sub(r'modules["\1"]', body)
        pieces.extend([f'modules["{module}"] = (function()', body, "end)()"])
        registered.add(module)
    pieces.append((TESTS / "VfxChecks.luau").read_text(encoding="utf-8"))
    return "\n".join(pieces)


def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--luau", default="luau", help="Path to the Luau CLI executable")
    options = parser.parse_args()
    with tempfile.TemporaryDirectory(prefix="steel-arena-vfx-") as directory:
        bundle = Path(directory) / "VfxChecks.bundle.luau"
        bundle.write_text(assemble(), encoding="utf-8")
        subprocess.run([options.luau, str(bundle)], check=True)


if __name__ == "__main__":
    main()
