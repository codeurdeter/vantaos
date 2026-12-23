#!/usr/bin/env bash
set -u
cfg=${XDG_CONFIG_HOME:-$HOME/.config}
[[ ! -f "$cfg/vanta-dev.sh" ]] || source "$cfg/vanta-dev.sh"
for c in gcc g++ clang cmake ninja gdb java javac mvn node npm python3 go rustc cargo dotnet swift x86_64-w64-mingw32-gcc adb sdkmanager avdmanager emulator flutter gh podman; do
  if command -v "$c" >/dev/null; then printf '[OK] %s: %s\n' "$c" "$(command -v "$c")"; else printf '[--] %s: not installed or not on PATH\n' "$c"; fi
done
if [[ -r /dev/kvm && -w /dev/kvm ]]; then echo '[OK] KVM accessible'; else echo '[--] KVM unavailable'; fi
if command -v emulator >/dev/null; then emulator -accel-check || true; emulator -list-avds || true; fi
echo 'Apple SDK and Xcode: use macOS.'
