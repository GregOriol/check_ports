#!/bin/sh
#
# check_ports_wrapper - Runs nmap with fixed options for check_ports
#
# Restricts what the nagios user can run as root, instead of giving it nmap with any arguments
# NB: this script and its folder must be owned by root and not writable by nagios
# nagios  ALL=NOPASSWD:/path/to/check_ports_wrapper.sh
#
# Takes the same parameters as check_ports, -o and -c are ignored
#

HOST_TIMEOUT='50s'

usage () {
	echo "check_ports_wrapper: Could not parse arguments" >&2
	echo "Usage: check_ports_wrapper -H <host> [-t <tcp ports>] [-u <udp ports>] [-4|-6] [-o|-c]" >&2
}

host=
ports=
ipv='-4'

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
		o|c)
			;;
		?)
			usage
			exit 1
			;;
	esac
done

# grep matches per line, so multi-line values would slip through
case "$host$ports_tcp$ports_udp" in
	*'
'*)
		usage
		exit 1
		;;
esac

port_list='^[0-9]+(-[0-9]+)?(,[0-9]+(-[0-9]+)?)*$'
scan_types=
if [ -n "$ports_tcp" ]; then
	if ! echo "$ports_tcp" | grep -qE "$port_list"; then
		usage
		exit 1
	fi
	scan_types="$scan_types -sT"
	ports="${ports}T:$ports_tcp,"
fi
if [ -n "$ports_udp" ]; then
	if ! echo "$ports_udp" | grep -qE "$port_list"; then
		usage
		exit 1
	fi
	scan_types="$scan_types -sU"
	ports="${ports}U:$ports_udp,"
fi

# removing last , from the ports string
ports=${ports%,}

if [ "$host" = '' ] || [ "$ports" = '' ]; then
	usage
	exit 1
fi

if ! echo "$host" | grep -qE '^[A-Za-z0-9][A-Za-z0-9.:_-]*$'; then
	usage
	exit 1
fi

exec /usr/bin/nmap $scan_types $ipv --reason --host-timeout $HOST_TIMEOUT -p "$ports" "$host"
