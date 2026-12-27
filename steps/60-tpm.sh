#!/usr/bin/env bash
# Unlock the encrypted disk with the TPM. Not part of a full run, only of:
#   ./setup.sh tpm
# The passphrase keeps working, and is asked for whenever the TPM refuses.
# Undo: sudo systemd-cryptenroll --wipe-slot=tpm2 /dev/disk/by-uuid/<UUID>
source "$(dirname "$0")/../lib/common.sh"

config=/etc/default/limine
[[ -t 0 ]] || die "run this in a terminal: it asks for your disk passphrase"
[[ -f "$config" ]] || die "$config not found: this step only knows Limine"
command -v limine-mkinitcpio >/dev/null || die "limine-mkinitcpio is not installed"
grep -qE '^HOOKS=.*\bsd-encrypt\b' /etc/mkinitcpio.conf || die "mkinitcpio does not use sd-encrypt"
[[ -e /dev/tpmrm0 ]] || die "no TPM found: is it turned on in the BIOS?"

uuid="$(sed -nE 's/.*\brd\.luks\.uuid=(luks-)?([0-9a-f-]{36}).*/\2/p' /proc/cmdline)"
[[ -n "$uuid" ]] || die "no rd.luks.uuid in the kernel options"
device="/dev/disk/by-uuid/$uuid"
[[ -e "$device" ]] || die "$device does not exist"

sudo cryptsetup isLuks --type luks2 "$device" || die "$device is not LUKS2"
slots="$(sudo systemd-cryptenroll "$device")"
grep -qE '\b(password|recovery)\b' <<<"$slots" || die "no passphrase on $device to fall back on"

warn "Secure Boot decides what this protects. While it is off, someone who has"
warn "the laptop can start their own system from USB and have the TPM unlock the"
warn "disk. A PIN prevents that: something to type at boot, but it can be short."
read -rp "    Ask for a PIN at boot? [Y/n] " answer
pin=yes
[[ "$answer" != [nN]* ]] || pin=no

# PCR 7 is the Secure Boot state. It survives kernel and Limine updates; turning
# Secure Boot on or off means running this step again. An earlier TPM slot is
# replaced, but only once the new one is in place.
sudo systemd-cryptenroll --tpm2-device=auto --tpm2-pcrs=7 --tpm2-with-pin="$pin" \
    --wipe-slot=tpm2 "$device"

option="rd.luks.options=$uuid=tpm2-device=auto"
if ! sudo grep -qF "$option" "$config"; then
    sudo cp --update=none "$config" "$config.before-quietkeys"
    printf '\nKERNEL_CMDLINE[default]+=" %s"\n' "$option" | sudo tee -a "$config" >/dev/null
fi
sudo limine-mkinitcpio
sudo grep -qE "[[:space:]]$option([[:space:]]|\$)" /boot/limine.conf ||
    die "the option did not reach /boot/limine.conf; your passphrase still works"

info "TPM unlock is set up (PIN: $pin)"
later "restart, to try unlocking with the TPM; your passphrase still works"
