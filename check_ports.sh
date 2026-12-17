#!/bin/sh
#
# check_ports - Checks if ports are open/closed using nmap
#
# NB: nagios user must have sudoers rights on nmap
# nagios  ALL=NOPASSWD:/usr/bin/nmap
#
# Author: Greg Oriol (greg@gregoriol.net)
#

STATE_OK=0
STATE_WARNING=1
STATE_CRITICAL=2
STATE_UNKNOWN=3

usage () {
	echo "check_ports: Could not parse arguments"
	echo "Usage:"
	echo "check_ports -H <host> [-t <tcp ports>] [-u <udp ports] [-4|-6] -o|-c"
	echo "Parameters:"
	echo "	-H <host>: Host to scan"
	echo "	-t <ports> and/or -u <ports>: TCP and/or UDP ports to scan, comma-separated list, accepts ranges (ex: 21-25,80,139)"
	echo "	-4 or -6: IPv4 or IPv6 scanning"
	echo "	-o or -c: Expected result, ports are open or closed"
}

host=
ports=
ipv='-4'
expected='closed'

while getopts "H:t:u:46oc" arg; do
	case $arg in
		H)
			host="$OPTARG"
			;;
		t)
			ports_tcp="$OPTARG"
			;;
		u)
			ports_udp="$OPTARG"
			;;
		4)
			ipv='-4'
			;;
		6)
			ipv='-6'
			;;
		o)
			expected='open'
			;;
		c)
			expected='closed'
			;;
		?)
			usage
			exit ${STATE_UNKNOWN}
			;;
	esac
done

scan_types=
if [ -n "$ports_tcp" ]; then
	scan_types="$scan_types -sT"
	ports="${ports}T:$ports_tcp,"
fi
if [ -n "$ports_udp" ]; then
	scan_types="$scan_types -sU"
	ports="${ports}U:$ports_udp,"
fi

# removing last , from the ports string
ports=${ports%,}

# echo "host: $host"
# echo "scan_types: $scan_types"
# echo "ports: $ports"
# echo "ipv: $ipv"
# echo "expected: $expected"

if [ "$host" = '' ] || [ "$ports" = '' ] || [ "$expected" = '' ]; then
	usage
	exit ${STATE_UNKNOWN}
fi

# echo "command: sudo /usr/bin/nmap $scan_types $ipv --reason -p $ports $host | grep -E '/(tcp|udp)'"
results=`sudo /usr/bin/nmap $scan_types $ipv --reason -p $ports $host | grep -E '/(tcp|udp)'`
# echo "$results"

if [ -z "$results" ]; then
	echo "UNKNOWN: 0 ports scanned"
	exit ${STATE_UNKNOWN}
fi

result_total=`echo "$results" | wc -l`

result_open=`echo "$results" | grep -E ' open ' | wc -l`
result_closed=`echo "$results" | grep -E ' closed ' | wc -l`
# echo "open: $result_open"
# echo "closed: $result_closed"
# echo "total: $result_total"

if [ "$expected" = 'open' ]; then
	if [ $result_open -ne $result_total ]; then
		echo "CRITICAL: $result_open ports open / $result_total scanned ($ports)"
		echo "$results" | grep -vE ' open '
		exit ${STATE_CRITICAL}
	else
		echo "OK: $result_open ports open / $result_total scanned ($ports)"
		exit ${STATE_OK}
	fi
elif [ "$expected" = 'closed' ]; then
	if [ $result_closed -ne $result_total ]; then
		echo "CRITICAL: $result_closed ports closed / $result_total scanned ($ports)"
		echo "$results" | grep -vE ' closed '
		exit ${STATE_CRITICAL}
	else
		echo "OK: $result_closed ports closed / $result_total scanned ($ports)"
		exit ${STATE_OK}
	fi
fi

echo "UNKNOWN: unexpected"
exit ${STATE_UNKNOWN}
