#!/bin/sh
# Run a command under a memory + wall-time cap so a runaway (e.g. tree-sitter's
# highlighter looping on a classifier definition list — see TODO.rst "Known
# issues") aborts fast instead of OOM-killing the whole machine.
#
# Prefers a real cgroup RSS cap via `systemd-run --user` when available; otherwise
# falls back to a generous `ulimit -v` virtual-memory cap. A `timeout` wall-clock
# limit is always applied as a backstop. Tune via env vars:
#   GUARD_MEM_MB   physical cap for the systemd-run path (default 2048)
#   GUARD_VMEM_KB  virtual cap for the ulimit fallback   (default 6291456 = 6 GiB)
#   GUARD_TIMEOUT  wall-clock seconds                     (default 300)
#
# Usage: test/run-guarded.sh <command> [args...]

set -eu

mem_mb=${GUARD_MEM_MB:-2048}
vmem_kb=${GUARD_VMEM_KB:-6291456}
seconds=${GUARD_TIMEOUT:-300}

if [ "$#" -eq 0 ]; then
  echo "usage: $0 <command> [args...]" >&2
  exit 2
fi

# `timeout` is the portable wall-clock backstop; degrade gracefully if absent.
if command -v timeout >/dev/null 2>&1; then
  set -- timeout "$seconds" "$@"
fi

if command -v systemd-run >/dev/null 2>&1 && systemd-run --user --scope true >/dev/null 2>&1; then
  exec systemd-run --user --scope -q \
    -p "MemoryMax=${mem_mb}M" -p MemorySwapMax=0 -- "$@"
else
  # ulimit -v caps virtual memory; the default is well above tree-sitter's normal
  # baseline but far below what a runaway needs, so normal runs are unaffected.
  ulimit -v "$vmem_kb" 2>/dev/null || true
  exec "$@"
fi
