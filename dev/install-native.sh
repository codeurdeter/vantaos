#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
command -v rpm-ostree >/dev/null || { echo 'Requires Fedora Atomic'; exit 1; }
source tools/rpm-helpers.sh
mapfile -t all < <(grep -Ev '^([[:space:]]*#|[[:space:]]*$)' packages/development.txt)
missing=()
for p in "${all[@]}"; do vanta_package_present "$p" || missing+=("$p"); done
if (( ${#missing[@]} )); then
  sudo rpm-ostree install --idempotent "${missing[@]}"
  pending=$(vanta_pending_deployment)
  if [[ "$pending" == yes ]]; then
    echo 'Reboot to activate native tools.'
  else
    echo 'No staged deployment; no reboot required.'
  fi
else
  echo 'Native development packages are already present.'
fi
