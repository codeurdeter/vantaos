#!/usr/bin/env bash
# Swap on the disk, large enough to save the memory, so that the computer can hibernate.
# Run once as root: pkexec "$PWD/tools/hibernation.sh". Can be run again; "remove" undoes it.
set -euo pipefail
[[ $EUID -eq 0 ]] || { echo 'Run as root.' >&2; exit 1; }
dir=/var/swap file=/var/swap/swapfile unit=/etc/systemd/system/var-swap-swapfile.swap state=/etc/vanta/hibernation
if [[ ${1:-} == remove ]]; then
  systemctl disable --now var-swap-swapfile.swap 2>/dev/null || true
  rm -f -- "$file" "$unit" "$state"
  rmdir -- "$dir" 2>/dev/null || btrfs subvolume delete "$dir" || true
  systemctl daemon-reload
  exit 0
fi
grep -qw disk /sys/power/state || { echo 'This kernel does not hibernate (Secure Boot lockdown?).' >&2; exit 1; }
[[ $(findmnt -no FSTYPE -T /var) == btrfs ]] || { echo 'Only prepared for a btrfs disk.' >&2; exit 1; }
# The memory is written on the disk: only on an encrypted one.
[[ $(findmnt -no SOURCE -T /var) == /dev/mapper/luks-* ]] || { echo 'The disk is not encrypted: refused.' >&2; exit 1; }
need=$(( $(awk '/^MemTotal:/ {print $2}' /proc/meminfo) / 1048576 + 2 ))
if [[ ! -e $file ]]; then
  free=$(( $(df --output=avail -k /var | tail -1) / 1048576 ))
  (( free > need + 20 )) || { echo "Not enough room: $free GB free." >&2; exit 1; }
  # A subvolume of its own keeps it out of snapshots, which a swap file cannot be part of.
  [[ -d $dir ]] || btrfs subvolume create "$dir"
  chmod 700 "$dir"
  btrfs filesystem mkswapfile --size "${need}g" "$file"
fi
semanage fcontext -a -t swapfile_t "$dir(/.*)?" 2>/dev/null || semanage fcontext -m -t swapfile_t "$dir(/.*)?"
restorecon -R "$dir"
cat > "$unit" <<'U'
[Unit]
Description=Swap on the encrypted disk, for hibernation
[Swap]
What=/var/swap/swapfile
# After the compressed memory (100), which is much faster.
Priority=1
[Install]
WantedBy=swap.target
U
systemctl daemon-reload
systemctl enable --now var-swap-swapfile.swap
install -d -m755 /etc/vanta
# The start of the system has to know how to wake up, or a hibernated session would be lost.
if lsinitrd "/usr/lib/modules/$(uname -r)/initramfs.img" 2>/dev/null | grep -q systemd-hibernate-resume; then
  echo ready > "$state"; echo 'Hibernation is ready.'
else
  rpm-ostree status --json | jq -e '.deployments[0]["initramfs-args"] // [] | index("resume")' >/dev/null || rpm-ostree initramfs --enable --arg=--add --arg=resume
  echo initramfs > "$state"; echo 'Hibernation will be ready after the next restart.'
fi
chmod 644 "$state"
