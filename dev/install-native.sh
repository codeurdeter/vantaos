#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
command -v rpm-ostree >/dev/null || { echo 'Requires Fedora Atomic'; exit 1; }
mapfile -t all < <(grep -Ev '^([[:space:]]*#|[[:space:]]*$)' packages/development.txt)
missing=()
for p in "${all[@]}"; do rpm -q "$p" >/dev/null 2>&1 || missing+=("$p"); done
if (( ${#missing[@]} )); then
  sudo rpm-ostree install --idempotent "${missing[@]}"
  echo 'Reboot to activate native tools.'
else
  echo 'Native development packages are already present.'
fi
