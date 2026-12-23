#!/bin/sh
set -eu
cd "$(dirname "$0")/.."
mock=$(mktemp -d)
trap 'rm -f "$mock/iptables-restore"; rmdir "$mock"' EXIT
export PATH="$mock:$PATH"
cat > "$mock/iptables-restore" <<'MOCK'
#!/bin/sh
[ "$*" = "--wait 5 --noflush" ] || exit 1
cat
exit "${MOCK_STATUS:-0}"
MOCK
chmod +x "$mock/iptables-restore"

check_enabled() {
    rules=$( . ./bin/bittorrent.sh )
    for pattern in '-I FORWARD 1 -i tun+ -o eth0 -j VPN_BT' 'BitTorrent protocol' 'd1:ad2:id20:' '6881:6889,51413,6969' 'COMMIT'; do
        printf '%s\n' "$rules" | grep -Fq -- "$pattern"
    done
}

unset DISABLE_TORRENT_BLOCK
check_enabled
DISABLE_TORRENT_BLOCK=0
check_enabled
DISABLE_TORRENT_BLOCK=1
[ -z "$( . ./bin/bittorrent.sh )" ]
DISABLE_TORRENT_BLOCK=0
export MOCK_STATUS=1
if . ./bin/bittorrent.sh >/dev/null; then
    echo "Filter failure was ignored" >&2
    exit 1
fi
