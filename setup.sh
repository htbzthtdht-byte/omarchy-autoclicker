#!/usr/bin/env bash
# Install ydotool and a private ydotoold for this user.
# The daemon is root so it can open /dev/uinput. The socket stays
# mode 0600 in this user's runtime directory, so only this user can
# send clicks. Run it from a terminal; sudo asks for your password.

set -euo pipefail

if [[ ${EUID} -ne 0 ]]; then
  exec sudo -- "$0" "$@"
fi

owner=${SUDO_USER:-}
if [[ -z $owner || $owner == root ]]; then
  echo "Run this setup as your desktop user, not as a root shell." >&2
  exit 1
fi

uid=$(id -u "$owner")
gid=$(id -g "$owner")
runtime="/run/user/${uid}"
socket="${runtime}/.ydotool_socket"
unit=/etc/systemd/system/omarchy-autoclicker-ydotoold.service

if [[ ! -e /dev/uinput ]]; then
  echo "This machine has no /dev/uinput, so ydotool cannot create a virtual mouse." >&2
  exit 1
fi

if ! pacman -Qq ydotool >/dev/null 2>&1; then
  pacman -S --noconfirm --needed ydotool
fi

install -d -m 0700 -o "$owner" -g "$gid" "$runtime"

cat > "$unit" <<EOF
[Unit]
Description=ydotool daemon for the Omarchy auto clicker
After=user-runtime-dir@${uid}.service
Wants=user-runtime-dir@${uid}.service

[Service]
Type=simple
ExecStart=/usr/bin/ydotoold --socket-path=${socket} --socket-own=${uid}:${gid} --socket-perm=0600
Restart=on-failure
RestartSec=1

[Install]
WantedBy=multi-user.target
EOF

systemctl daemon-reload
systemctl enable --now omarchy-autoclicker-ydotoold.service
echo "ydotoold is running for ${owner}."
echo "Socket: ${socket}"
