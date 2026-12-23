#!/usr/bin/env bash
set -euo pipefail
vendor=$(cat /sys/class/dmi/id/sys_vendor 2>/dev/null || true)
printf 'System vendor: %s\n' "$vendor"
if [[ "$vendor" == *Apple* ]]; then
  echo 'Apple-branded host detected. Review the current macOS licence and OSX-KVM requirements before proceeding.'
  command -v virt-host-validate >/dev/null && virt-host-validate qemu || true
else
  echo 'Not Apple hardware: do not deploy macOS in a VM here. Use a real Mac or hosted macOS runner.'
  exit 1
fi
