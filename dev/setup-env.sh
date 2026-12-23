#!/usr/bin/env bash
set -euo pipefail
[[ $EUID -ne 0 ]] || exit 1
cfg=${XDG_CONFIG_HOME:-$HOME/.config}
mkdir -p "$cfg/environment.d" "$HOME/.local/share/android/sdk" "$HOME/.local/share/android/avd" "$HOME/.config/android" "$HOME/.local/bin" "$HOME/.local/opt"
cat > "$cfg/environment.d/60-vanta-dev.conf" <<'EOF'
ANDROID_HOME=${HOME}/.local/share/android/sdk
ANDROID_USER_HOME=${HOME}/.config/android
ANDROID_AVD_HOME=${HOME}/.local/share/android/avd
PATH=${HOME}/.local/bin:${HOME}/.local/opt/flutter/bin:${ANDROID_HOME}/platform-tools:${ANDROID_HOME}/emulator:${ANDROID_HOME}/cmdline-tools/latest/bin:${PATH}
EOF
cat > "$cfg/vanta-dev.sh" <<'EOF'
export ANDROID_HOME="$HOME/.local/share/android/sdk"
export ANDROID_USER_HOME="$HOME/.config/android"
export ANDROID_AVD_HOME="$HOME/.local/share/android/avd"
export PATH="$HOME/.local/bin:$HOME/.local/opt/flutter/bin:$ANDROID_HOME/platform-tools:$ANDROID_HOME/emulator:$ANDROID_HOME/cmdline-tools/latest/bin:$PATH"
EOF
printf 'SDK environment prepared. Log out/in or source %s/vanta-dev.sh\n' "$cfg"
