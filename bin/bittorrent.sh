# Sourced by run before either OpenVPN listener starts.
if [ "${DISABLE_TORRENT_BLOCK:-0}" != 1 ]; then
    iptables-restore --wait 5 --noflush <<'RULES'
*filter
:VPN_BT - [0:0]
-A VPN_BT -p tcp -m multiport --dports 6881:6889,51413,6969 -j REJECT --reject-with tcp-reset
-A VPN_BT -p udp -m multiport --dports 6881:6889,51413,6969 -j DROP
-A VPN_BT -p tcp -m string --algo kmp --hex-string "|13|BitTorrent protocol" --to 512 -j REJECT --reject-with tcp-reset
-A VPN_BT -p tcp -m string --algo kmp --string "info_hash=" --to 768 -j REJECT --reject-with tcp-reset
-A VPN_BT -p udp -m string --algo kmp --string "d1:ad2:id20:" --to 128 -j DROP
-A VPN_BT -p udp -m string --algo kmp --string "9:info_hash20:" --to 512 -j DROP
-A VPN_BT -p udp -m string --algo kmp --hex-string "|000004172710198000000000|" --to 80 -j DROP
-A VPN_BT -p udp -m string --algo kmp --hex-string "|13|BitTorrent protocol" --to 512 -j DROP
-I FORWARD 1 -i tun+ -o eth0 -j VPN_BT
COMMIT
RULES
fi
