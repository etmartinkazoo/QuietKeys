#!/usr/bin/env bash
# Turn on AppArmor, which limits what programs with a profile can do. Each part
# is skipped when it is already in place.
# Undo: delete the lsm= line from /etc/default/limine, then
#   sudo systemctl disable apparmor && sudo limine-mkinitcpio
source "$(dirname "$0")/../lib/common.sh"
need apparmor_parser

# Loads the profiles at boot.
if ! systemctl is-enabled --quiet apparmor.service; then
    sudo systemctl enable --quiet apparmor.service
    info "profiles load at boot"
fi

if grep -qw apparmor /sys/kernel/security/lsm; then
    info "AppArmor is on"
    exit
fi

# The CachyOS kernel has AppArmor but leaves it off. This is the kernel's own
# list (CONFIG_LSM in /proc/config.gz) with apparmor added.
option="lsm=landlock,lockdown,yama,integrity,apparmor,bpf"
config=/etc/default/limine
if [[ ! -f "$config" ]] || ! command -v limine-mkinitcpio >/dev/null; then
    later "AppArmor: this only knows Limine; add this kernel option yourself: $option"
    exit
fi

if ! grep -qE "^[^#]*[\" ]$option([\" ]|\$)" "$config"; then
    if grep -qE '^[^#]*[" ]lsm=' "$config"; then
        die "$config already has another lsm= option: add apparmor to it by hand"
    fi
    sudo cp --update=none "$config" "$config.before-quietkeys"
    printf '\nKERNEL_CMDLINE[default]+=" %s"\n' "$option" | sudo tee -a "$config" >/dev/null
fi

in_boot_menu() { sudo grep -qE "[[:space:]]$option([[:space:]]|\$)" /boot/limine.conf; }
if ! in_boot_menu; then
    sudo limine-mkinitcpio
    in_boot_menu || die "the option did not reach /boot/limine.conf"
fi
later "restart to turn on AppArmor, then check it with: sudo aa-status"
