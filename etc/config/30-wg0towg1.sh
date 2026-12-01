(ip route show table all|grep -q 'default dev wg1 table wg0towg1_table scope link') || (ip route add default dev wg1 table wg0towg1_table scope link)
(ip rule |grep -q 'from 100.100.1.4 lookup wg0towg1_table') || ip rule add from 100.100.1.4 table wg0towg1_table
(ip rule |grep -q 'from 100.100.1.5 lookup wg0towg1_table') || ip rule add from 100.100.1.5 table wg0towg1_table
(ip rule |grep -q 'from 10.0.0.2 lookup wg0towg1_table') || ip rule add from 10.0.0.2 table wg0towg1_table
(ip rule |grep -q 'from 10.0.0.4 lookup wg0towg1_table') || ip rule add from 10.0.0.4 table wg0towg1_table
(ip rule |grep -q 'from 100.100.1.4 to 10.0.0.1/24 lookup main') || ip rule add from 100.100.1.4 to 10.0.0.1/24 table main

nft -a list ruleset

HOST_IP=10.0.0.2

(nft -a list ruleset|grep -q dstnat_lan) || nft add chain inet fw4 dstnat_lan
if ! nft -a list chain inet fw4 dstnat | grep -q 'iifname "br-lan" jump dstnat_lan' ; then nft add chain inet fw4 dstnat { iifname "br-lan" jump dstnat_lan \; } ; fi
if ! nft -a list chain inet fw4 input_lan | grep -q 'ct status dnat accept' ; then nft add chain inet fw4 input_lan { ct status dnat accept \; } ; fi
if ! nft -a list chain inet fw4 forward_lan | grep -q 'ct status dnat accept' ; then nft add chain inet fw4 forward_lan { ct status dnat accept \; } ; fi

if ! nft -a list chain inet fw4 dstnat_lan | grep "ip saddr $HOST_IP tcp" ; then nft add chain inet fw4 dstnat_lan { ip saddr $HOST_IP tcp dport 53 counter packets 0 bytes 0 dnat ip to 100.100.0.2:53 \; } ; fi
if ! nft -a list chain inet fw4 dstnat_lan | grep "ip saddr $HOST_IP udp" ; then nft add chain inet fw4 dstnat_lan { ip saddr $HOST_IP udp dport 53 counter packets 0 bytes 0 dnat ip to 100.100.0.2:53 \; } ; fi

HANDLE_TCP=$(nft -a list chain inet fw4 dstnat_lan | grep "ip saddr $PC_LOCAL_IP tcp" | sed -n 's/.*handle \([0-9]*\).*/\1/p')
HANDLE_UDP=$(nft -a list chain inet fw4 dstnat_lan | grep "ip saddr $PC_LOCAL_IP udp" | sed -n 's/.*handle \([0-9]*\).*/\1/p') 
nft delete rule inet fw4 dstnat_lan handle $HANDLE_TCP
nft delete rule inet fw4 dstnat_lan handle $HANDLE_UDP

nft delete chain inet fw4 dstnat_lan

Nastroika DNS forwarding c hosta to 100.100.0.2 by firewall:
uci set firewall.Force_DNS_Host=redirect
uci set firewall.Force_DNS_Host.name='Force-DNS-Host'
uci set firewall.Force_DNS_Host.src='lan'
uci set firewall.Force_DNS_Host.src_ip='10.0.0.2'
uci set firewall.Force_DNS_Host.src_dport='53'
uci set firewall.Force_DNS_Host.dest='wan'
uci set firewall.Force_DNS_Host.dest_ip='100.100.0.2'
uci set firewall.Force_DNS_Host.dest_port='53'
uci set firewall.Force_DNS_Host.proto='tcp udp'
uci set firewall.Force_DNS_Host.target='DNAT'
uci set firewall.Force_DNS_Host.enabled='0'
uci commit firewall
/etc/init.d/firewall restart

Turn On/ turn off:
uci set firewall.Force_DNS_Host.enabled='1' && uci commit firewall && /etc/init.d/firewall restart

Stati4nii DNS server in dnsmasq. On/off:
uci set dhcp.DNS_Settings.noresolv='0' ; uci set dhcp.DNS_Settings.resolvfile='/tmp/resolv.conf.d/resolv.conf.auto' ; uci delete dhcp.DNS_Settings.server ; uci commit dhcp ; /etc/init.d/dnsmasq restart

uci set dhcp.DNS_Settings.noresolv='1' ; uci delete dhcp.DNS_Settings.resolvfile ; uci set dhcp.DNS_Settings.server='100.100.0.2' ; uci commit dhcp ; /etc/init.d/dnsmasq restart
