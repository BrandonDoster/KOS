#!/bin/sh
# Everything that can be checked without hardware or Docker.
set -eu
cd "$(dirname "$0")/.."
for f in overlay/usr/lib/kos/lib.sh overlay/etc/profile.d/kos-trash.sh overlay/usr/lib/kos/kos-config overlay/usr/lib/kos/kos-ssh-key overlay/usr/lib/kos/kos-tune overlay/usr/lib/kos/kos-trash-purge overlay/usr/lib/kos/kos-cm5-carrier overlay/etc/NetworkManager/dispatcher.d/* build/*.sh build/boards/*/*.sh tests/*.sh tests/device/*.sh bench/scripts/*.sh; do
    bash -n "$f"
done
python3 overlay/usr/lib/kos/kos-mcu-discover --test
python3 overlay/usr/lib/kos/kos-archive --test
python3 overlay/usr/lib/kos/kos-printer-idle --test
sh tests/test_pgp_fpr.sh
sh tests/test_bump_pins.sh
python3 bench/scripts/print_stats.py --test
python3 build/mkimage.py --test
bash tests/test_lib_sh.sh
bash tests/test_kos_ssh_key.sh
bash tests/test_trash_purge.sh
bash tests/test_wifi_failover.sh
if sed --version >/dev/null 2>&1; then bash tests/test_cm5_carrier.sh; else echo "skip test_cm5_carrier.sh (needs GNU sed)"; fi
echo "all ok"
