#!/bin/sh
set -eu

project_dir=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)

# PRIME is supplied by the system on hybrid NVIDIA laptops.
if command -v prime-run >/dev/null 2>&1 && [ -d /sys/module/nvidia ]; then
    exec prime-run godot --path "$project_dir" "$@"
fi

exec godot --path "$project_dir" "$@"
