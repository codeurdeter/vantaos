#!/usr/bin/env bash
# Install official SDK tools and stable x86_64 device images, on demand.
set -euo pipefail
cd "$(dirname "$0")"
[[ $EUID -ne 0 && $(uname -m) == x86_64 ]] || { echo 'Run as a normal user on x86_64 Linux.' >&2; exit 1; }
export ANDROID_HOME="$HOME/.local/share/android/sdk"
export ANDROID_USER_HOME="$HOME/.config/android"
export ANDROID_AVD_HOME="$HOME/.local/share/android/avd"
mkdir -p "$ANDROID_HOME" "$ANDROID_USER_HOME" "$ANDROID_AVD_HOME"
# Prefer an explicitly configured JDK, then an installed Android Studio runtime
# or JDK 21; Fedora 44 supplies JDK 25 as the native fallback.
if [[ -z "${JAVA_HOME:-}" ]]; then
  for candidate in "$HOME/.local/opt/android-studio/jbr" /usr/lib/jvm/java-21-openjdk /usr/lib/jvm/temurin-21-jdk /usr/lib/jvm/java-25-openjdk; do
    if [[ -x "$candidate/bin/java" ]]; then JAVA_HOME="$candidate"; break; fi
  done
  if [[ -z "${JAVA_HOME:-}" ]] && command -v java >/dev/null; then
    JAVA_HOME="$(dirname "$(dirname "$(readlink -f "$(command -v java)")")")"
  fi
fi
[[ -n "${JAVA_HOME:-}" && -x "$JAVA_HOME/bin/java" ]] || { echo 'No Java runtime found. Install a supported JDK and set JAVA_HOME.' >&2; exit 1; }
export JAVA_HOME
echo "Using JAVA_HOME=$JAVA_HOME"
if [[ ! -x "$ANDROID_HOME/cmdline-tools/latest/bin/sdkmanager" ]]; then
  printf '%s\n' 'Read the Android SDK terms: https://developer.android.com/studio#terms-and-conditions'
  read -r -p 'Do you accept the applicable Google SDK license and want to download the tools? [yes/no] ' accept
  [[ "$accept" == yes ]] || exit 1
  python3 bootstrap-tools.py
fi
sdk="$ANDROID_HOME/cmdline-tools/latest/bin/sdkmanager"
avd="$ANDROID_HOME/cmdline-tools/latest/bin/avdmanager"
# User accepts licenses interactively; never pipe yes into sdkmanager.
"$sdk" --sdk_root="$ANDROID_HOME" --licenses
catalog=$(mktemp); selection=$(mktemp)
trap 'rm -f "$catalog" "$selection"' EXIT
"$sdk" --sdk_root="$ANDROID_HOME" --list --channel=0 > "$catalog"
python3 select-packages.py "$catalog" > "$selection"
mapfile -t packages < "$selection"
"$sdk" --sdk_root="$ANDROID_HOME" --install "${packages[@]}"
echo 'SDK and selected images installed.'
if [[ ! -r /dev/kvm || ! -w /dev/kvm ]]; then
  echo 'KVM is not accessible. Enable Intel VT-x/AMD-V in firmware, check the kvm group and log out/in. Do not chmod /dev/kvm.'
fi
"$ANDROID_HOME/emulator/emulator" -accel-check || true
# Create only missing AVDs; never overwrite a user-created device.
devices=$("$avd" list device -c)
existing=$("$avd" list avd -c)
create_avd() {
  local name=$1 image=$2 pattern=$3 device
  [[ -n "$image" ]] || { echo "No stable image for $name; use Studio Device Manager."; return; }
  grep -Fxq "$name" <<< "$existing" && return 0
  device=$(grep -Ei "$pattern" <<< "$devices" | head -n1 || true)
  if [[ -z "$device" ]]; then
    echo "No matching hardware profile for $name. Create it in Studio Device Manager using $image."
    return
  fi
  printf 'no\n' | "$avd" create avd --name "$name" --package "$image" --device "$device"
}
phone=$(grep -E '^system-images;android-[0-9]+;google_apis(_playstore)?;x86_64$' "$selection" | head -n1 || true)
tv=$(grep -E '^system-images;android-[0-9]+;(google-tv|android-tv);x86_64$' "$selection" | head -n1 || true)
wear=$(grep -E '^system-images;android-[0-9]+;android-wear[^;]*;x86_64$' "$selection" | head -n1 || true)
create_avd VantaPhone "$phone" '^pixel_[0-9]+(_pro)?$'
create_avd VantaTablet "$phone" 'pixel_tablet|medium_tablet|tablet'
create_avd VantaTV "$tv" 'tv_1080p|tv.*1080|television'
create_avd VantaWatch "$wear" 'wear.*round|wearos|wear_'
echo 'List devices: emulator -list-avds. Start: emulator -avd VantaPhone -gpu auto'
