#!/bin/bash
# Self-check for overlay/etc/NetworkManager/dispatcher.d/50-kos-wifi-failover with a stub nmcli.
set -eu
cd "$(dirname "$0")/.."
T=$(mktemp -d)
mkdir -p "$T/bin" "$T/net/end0"; echo 02:00:00:00:00:01 > "$T/net/end0/address"
cat > "$T/bin/nmcli" <<EOF
#!/bin/sh
case "\$*" in
"-t -f DEVICE,TYPE dev") printf 'lo:loopback\nwlan0:wifi\nend0:ethernet\n' ;;
"-t -f TYPE,STATE dev") printf 'loopback:connected (externally)\nwifi:connected\nethernet:%s\n' "\$(cat "$T/eth")" ;;
*) echo "\$*" >> "$T/calls" ;;
esac
EOF
printf '#!/bin/sh\necho "$*" >> "%s/locks"\n' "$T" > "$T/bin/flock"   # Git Bash and macOS have none
chmod +x "$T/bin/"*
t() {   # wifi_failover value, Ethernet state, event, expected nmcli changes joined with '|'
    echo "wifi_failover=$1" > "$T/kos.conf"; echo "$2" > "$T/eth"; : > "$T/calls"
    PATH=$T/bin:$PATH KOS_CONF=$T/kos.conf KOS_LIB=overlay/usr/lib/kos/lib.sh KOS_NET=$T/net KOS_LOCK=$T/lock \
        bash overlay/etc/NetworkManager/dispatcher.d/50-kos-wifi-failover end0 "$3" > /dev/null
    got=$(paste -sd'|' "$T/calls")
    [ "$got" = "$4" ] || { echo "FAIL: failover=$1 ethernet=$2 $3: got '$got', want '$4'"; exit 1; }
}
M='con modify kos-wifi 802-11-wireless.cloned-mac-address '
t on connected up 'radio wifi off'
t on unavailable down 'radio wifi on'
t on 'connecting (getting IP configuration)' up 'radio wifi on'   # a cable without DHCP does not cost us Wi-Fi
t on connected boot "${M}02:00:00:00:00:01|radio wifi off"
t on unavailable boot "${M}02:00:00:00:00:01|radio wifi on"        # cable pulled while powered off
t off connected boot "$M|radio wifi on"                            # switched off again: own MAC, radio back
t off connected up ''
t on connected dhcp4-change ''
[ "$(sort -u "$T/locks")" = 9 ] || { echo "FAIL: no lock taken"; exit 1; }
echo ok
