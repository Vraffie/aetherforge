#!/usr/bin/env python3
"""Run the live Godot audit with isolated, disposable HOME/XDG directories."""
import argparse
import os
from pathlib import Path
import subprocess
import tempfile

parser = argparse.ArgumentParser(description=__doc__)
parser.add_argument("format", choices=["json", "markdown"])
parser.add_argument("output", type=Path)
parser.add_argument("--godot", default="godot")
args = parser.parse_args()
root = Path(__file__).resolve().parent.parent
with tempfile.TemporaryDirectory(prefix="aetherforge-resource-map-") as folder:
    env = os.environ.copy()
    for key in ("HOME", "XDG_DATA_HOME", "XDG_CONFIG_HOME", "XDG_CACHE_HOME", "XDG_STATE_HOME"):
        target = Path(folder) / key.lower()
        target.mkdir()
        env[key] = str(target)
    result = subprocess.run([args.godot, "--headless", "--quit-after", "2", "--path", str(root),
                             "--script", "res://tools/resource_map.gd", "--", args.format,
                             str(args.output.resolve())], env=env, timeout=120, capture_output=True, text=True)
    print(result.stdout, end="")
    print(result.stderr, end="", file=__import__("sys").stderr)
    if any(marker in result.stdout + result.stderr for marker in ("SCRIPT ERROR:", "Parse Error:", "ERROR:")):
        raise SystemExit(1)
    raise SystemExit(result.returncode)
