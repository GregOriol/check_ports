#!/bin/sh
#
# check_ports_nmap - Runs nmap with fixed options for check_ports
#
# Restricts what the nagios user can run as root, instead of giving it nmap with any arguments
# NB: this script and its folder must be owned by root and not writable by nagios
# nagios  ALL=NOPASSWD:/path/to/check_ports_nmap.sh
#
# Usage: check_ports_nmap -4|-6 <ports> <host>
#	<ports>: nmap port list, ex: T:21-25,80,U:53
#

HOST_TIMEOUT='50s'

ipv="$1"
ports="$2"
host="$3"

if [ $# -ne 3 ]; then
	echo "check_ports_nmap: Usage: check_ports_nmap -4|-6 <ports> <host>" >&2
	exit 1
fi

# grep matches per line, so multi-line values would slip through
case "$ports$host" in
	*'
'*)
		echo "check_ports_nmap: Invalid arguments" >&2
		exit 1
		;;
esac

case $ipv in
	-4|-6)
		;;
	*)
		echo "check_ports_nmap: Invalid IP version" >&2
		exit 1
		;;
esac

list='[0-9]+(-[0-9]+)?(,[0-9]+(-[0-9]+)?)*'
if ! echo "$ports" | grep -qE "^(T:$list(,U:$list)?|U:$list)\$"; then
	echo "check_ports_nmap: Invalid ports" >&2
	exit 1
fi

if ! echo "$host" | grep -qE '^[A-Za-z0-9][A-Za-z0-9.:_-]*$'; then
	echo "check_ports_nmap: Invalid host" >&2
	exit 1
fi

scan_types=
case $ports in
	T:*)
		scan_types="$scan_types -sT"
		;;
esac
case $ports in
	*U:*)
		scan_types="$scan_types -sU"
		;;
esac

exec /usr/bin/nmap $scan_types $ipv --reason --host-timeout $HOST_TIMEOUT -p "$ports" "$host"
