#!/usr/bin/env bash
set -euo pipefail
target="$HOME/.local/opt/flutter"
mkdir -p "$(dirname "$target")"
if [[ ! -e "$target" ]]; then
  git clone --depth 1 --branch stable https://github.com/flutter/flutter.git "$target"
else
  [[ -x "$target/bin/flutter" ]] || { echo 'Existing non-Flutter directory'; exit 1; }
fi
"$target/bin/flutter" config --android-sdk "$HOME/.local/share/android/sdk"
"$target/bin/flutter" doctor
