#!/bin/bash
set -euo pipefail

swap_file=/swap-hibernate.img
swap_size=$((20 * 1024 ** 3))
grub_config=/etc/default/grub.d/99-local-hibernation.cfg
fstab_entry="$swap_file none swap sw,pri=100 0 0"

if [[ $EUID != 0 ]]; then
    echo 'Run this script with sudo.' >&2
    exit 1
fi

if [[ $(findmnt -n -o FSTYPE --target /) != ext4 ]] ||
   ! grep -qw disk /sys/power/state; then
    echo 'Expected an ext4 root filesystem and kernel hibernation support.' >&2
    exit 1
fi

root_device=$(findmnt -n -o SOURCE --target /)
root_uuid=$(blkid -s UUID -o value "$root_device")
test -n "$root_uuid"

if [[ ! -e $swap_file && ! -L $swap_file ]]; then
    umask 077
    staged_swap=$(mktemp /.swap-hibernate.XXXXXX)
    trap 'if [[ -n ${staged_swap:-} ]]; then rm -f -- "$staged_swap"; fi' EXIT
    fallocate -l "$swap_size" "$staged_swap"
    mkswap "$staged_swap"
    mv -T --no-clobber "$staged_swap" "$swap_file"
    if [[ -e $staged_swap ]]; then
        echo "$swap_file appeared during setup." >&2
        exit 1
    fi
    staged_swap=
fi

if [[ -L $swap_file || ! -f $swap_file ]] ||
   [[ $(stat -c '%u:%a:%s' "$swap_file") != "0:600:$swap_size" ]] ||
   [[ $(blkid -p -s TYPE -o value "$swap_file") != swap ]]; then
    echo "Unexpected existing file at $swap_file." >&2
    exit 1
fi

page_size=$(getconf PAGESIZE)
offset=$(LC_ALL=C filefrag -b"$page_size" -v "$swap_file" |
    awk '$1 == "0:" && $2 == "0.." { sub(/\.\.$/, "", $4); print $4 }')
if [[ ! $offset =~ ^[0-9]+$ ]]; then
    echo 'Could not determine the swap file resume offset.' >&2
    exit 1
fi

if ! swapon --noheadings --raw --output NAME | grep -Fx "$swap_file" >/dev/null; then
    swapon --priority 100 "$swap_file"
fi
if ! grep -Fxq "$fstab_entry" /etc/fstab; then
    printf '\n%s\n' "$fstab_entry" >> /etc/fstab
fi

printf 'GRUB_CMDLINE_LINUX_DEFAULT="$GRUB_CMDLINE_LINUX_DEFAULT resume=UUID=%s resume_offset=%s"\n' \
    "$root_uuid" "$offset" > "$grub_config"
update-grub
grep -F "resume=UUID=$root_uuid resume_offset=$offset" /boot/grub/grub.cfg >/dev/null
swapon --show
echo 'Reboot to load the resume settings, then test with sudo systemctl hibernate.'
