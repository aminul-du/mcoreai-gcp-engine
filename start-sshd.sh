#!/bin/bash
set -euo pipefail
umask 077

if [[ ! -s /config/authorized_keys ]]; then
    printf '%s\n' 'Provide an authorized_keys file containing approved public keys.' >&2
    exit 1
fi

install -d -m 0755 /run/sshd /run/mcore-ssh
install -m 0644 /config/authorized_keys /run/mcore-ssh/authorized_keys
install -d -m 0700 /var/lib/mcore-ssh
if [[ ! -s /var/lib/mcore-ssh/ssh_host_ed25519_key ]]; then
    ssh-keygen -q -t ed25519 -N '' -f /var/lib/mcore-ssh/ssh_host_ed25519_key
fi

exec /usr/sbin/sshd -D -e -f /app/sshd_config
