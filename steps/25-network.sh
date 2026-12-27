#!/usr/bin/env bash
# Tailscale, and a firewall that lets nothing else in. Firewall rules added by
# hand are replaced.
source "$(dirname "$0")/../lib/common.sh"
need tailscale ufw

wanted="ufw allow in on tailscale0"
rules="$(sudo ufw show added | grep '^ufw ' || true)"
if [[ "$rules" != "$wanted" ]]; then
    if [[ -n "$rules" ]]; then
        info "replacing these firewall rules (ufw keeps a copy in /etc/ufw):"
        while IFS= read -r rule; do info "  $rule"; done <<<"$rules"
    fi
    sudo ufw --force reset >/dev/null
    sudo ufw allow in on tailscale0 >/dev/null
fi
sudo ufw default deny incoming >/dev/null
sudo ufw default allow outgoing >/dev/null
sudo ufw --force enable >/dev/null
sudo systemctl enable --quiet ufw.service
info "firewall: only Tailscale can connect to this computer"

# No announcing or answering on the local network (mDNS and LLMNR).
sudo systemctl disable --quiet --now avahi-daemon.socket avahi-daemon.service
resolved=/etc/systemd/resolved.conf.d/50-quietkeys.conf
if [[ ! -e "$resolved" ]]; then
    sudo install -d -m755 "$(dirname "$resolved")"
    printf '[Resolve]\nMulticastDNS=no\nLLMNR=no\n' | sudo tee "$resolved" >/dev/null
    sudo systemctl restart systemd-resolved.service
fi
info "local network discovery is off"

sudo systemctl enable --quiet --now tailscaled.service
if ! tailscale status &>/dev/null; then
    info "log in to Tailscale with the link below"
    sudo tailscale up --operator="$USER"
fi
info "Tailscale address: $(tailscale ip -4)"
