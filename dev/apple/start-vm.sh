#!/usr/bin/env bash
# Start an already prepared local OSX-KVM guest; never create or erase disks.
set -euo pipefail
"$(dirname "$0")/check-host.sh"
dir="${XDG_DATA_HOME:-$HOME/.local/share}/vantaos/vm/OSX-KVM"
[[ $EUID -ne 0 && -r /dev/kvm && -w /dev/kvm ]] || { echo 'Run as a user with KVM access.' >&2; exit 1; }
[[ -f "$dir/OpenCore-Boot.sh" && -s "$dir/mac_hdd_ng.img" && -s "$dir/BaseSystem.img" ]] || { echo 'Prepare the guest using the upstream OSX-KVM documentation first.' >&2; exit 1; }
cd "$dir"
exec bash ./OpenCore-Boot.sh
