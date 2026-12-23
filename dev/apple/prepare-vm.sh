#!/usr/bin/env bash
# Optional local macOS VM preparation. No system changes or guest download.
set -euo pipefail
"$(dirname "$0")/check-host.sh"
[[ $EUID -ne 0 && $(uname -m) == x86_64 ]] || { echo 'Run as a normal user on x86_64 Linux.' >&2; exit 1; }
for c in git qemu-system-x86_64 qemu-img dmg2img python3; do
  command -v "$c" >/dev/null || { echo "Missing $c; install VantaOS development packages first." >&2; exit 1; }
done
[[ -r /dev/kvm && -w /dev/kvm ]] || { echo 'KVM unavailable: check VT-x/AMD-V and kvm permissions.' >&2; exit 1; }
grep -qw avx2 /proc/cpuinfo || echo 'Warning: recent macOS versions require AVX2.'
echo 'OSX-KVM is unofficial. Apple macOS license restricts virtualization to qualifying Apple hardware.'
echo 'Review https://www.apple.com/legal/sla/ and https://github.com/kholia/OSX-KVM before proceeding.'
read -r -p 'Prepare the upstream checkout for an authorized local test? [yes/no] ' answer
[[ "$answer" == yes ]] || exit 1
dir="${XDG_DATA_HOME:-$HOME/.local/share}/vantaos/vm/OSX-KVM"
mkdir -p "$(dirname "$dir")"
if [[ ! -e "$dir" ]]; then
  git clone --depth 1 --recursive https://github.com/kholia/OSX-KVM.git "$dir"
elif [[ ! -d "$dir/.git" || $(git -C "$dir" remote get-url origin) != https://github.com/kholia/OSX-KVM.git ]]; then
  echo "Unexpected existing directory: $dir" >&2; exit 1
fi
printf 'Upstream checkout: %s\nRevision: %s\n' "$dir" "$(git -C "$dir" rev-parse HEAD)"
echo 'Review upstream README.md before preparing the guest disk and installer. No VM is started automatically.'
