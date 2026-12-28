#!/bin/sh
# Makes a Zero 2 W (Raspberry Pi OS, installed by stage0) the Pi 400's serial listener.
# Run on the Zero as root; safe to run again. Then reboot.
#   Watch or type:  ssh -t root@zero.local tmux attach -t pi400   (leave with Ctrl-b d)
#   Read the log:   /var/log/pi400/console.log
set -eu

config=/boot/firmware/config.txt
cmdline=/boot/firmware/cmdline.txt

# The good UART (PL011) on GPIO 14/15, which Bluetooth has by default.
if ! grep -q '^# aspis-pi$' "$config"; then
	cp "$config" "$config.before-aspis-pi"
	printf '\n[all]\n# aspis-pi\nenable_uart=1\ndtoverlay=disable-bt\n' >>"$config"
fi

# The Zero's own console off those pins, or it would type at the Pi 400.
if grep -q 'console=serial0,115200' "$cmdline"; then
	cp "$cmdline" "$cmdline.before-aspis-pi"
	sed -i 's/console=serial0,115200 *//' "$cmdline"
fi

export DEBIAN_FRONTEND=noninteractive
apt-get update -qq
apt-get install -y -qq --no-install-recommends tio tmux openocd

mkdir -p /var/log/pi400
cat >/etc/systemd/system/pi400-console.service <<'EOF'
[Unit]
Description=The Pi 400's serial console, logged, in tmux session pi400

[Service]
Type=forking
ExecStart=/usr/bin/tmux new-session -d -s pi400 "tio --baudrate 115200 --timestamp --timestamp-format iso8601 --log --log-append --log-file /var/log/pi400/console.log /dev/ttyAMA0"
ExecStop=/usr/bin/tmux kill-session -t pi400
Restart=always
RestartSec=2

[Install]
WantedBy=multi-user.target
EOF
systemctl daemon-reload
systemctl enable -q pi400-console.service
echo "done: reboot to take the UART"
