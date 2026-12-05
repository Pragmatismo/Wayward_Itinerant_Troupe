#!/usr/bin/env python3
"""Standalone launcher; Linux Mint 22 / CPython 3.12 can use the bundled runtime."""

import os
import platform
from pathlib import Path
import sys

os.environ.setdefault("PYGAME_HIDE_SUPPORT_PROMPT", "1")
runtime = Path(__file__).resolve().parent / "runtime" / "linux-x86_64-cp312"
if (
    sys.platform.startswith("linux")
    and platform.machine().lower() in {"x86_64", "amd64"}
    and sys.implementation.name == "cpython"
    and sys.version_info[:2] == (3, 12)
    and runtime.is_dir()
):
    sys.path.insert(0, str(runtime))
try:
    import pygame
except ImportError as exc:
    raise SystemExit(
        "Install the game dependency with this Python interpreter:\n"
        f'  "{sys.executable}" -m pip install pygame-ce\n\n{exc}'
    ) from exc

from ramraid.app import main

if __name__ == "__main__":
    main()
