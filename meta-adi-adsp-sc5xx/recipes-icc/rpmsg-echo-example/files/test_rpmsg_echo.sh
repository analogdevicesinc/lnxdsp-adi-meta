#!/bin/sh
#
# Send a message to the RPMsg echo example running on the SHARC cores and
# print the replies.
#
# The SHARC firmware announces its channels when remoteproc starts it. Linux
# creates a device for each of them under /sys/bus/rpmsg/devices, named
#
#   virtio<n>.<channel>.<local address>.<SHARC endpoint>
#
# where virtio<n> is the SHARC core (virtio0 for core 1) and the last field is
# the endpoint address of the SHARC, in decimal. The addresses depend on the
# board and the firmware build, so they are read from sysfs here instead of
# being fixed. For example, to list the echo endpoints:
#
#   ls /sys/bus/rpmsg/devices | grep sharc-echo
#
# Usage: test_rpmsg_echo.sh [message]

DEVICES=/sys/bus/rpmsg/devices
DRIVER=/sys/bus/rpmsg/drivers/rpmsg_chrdev
MSG=${1:-hello}

if ! command -v rpmsg-xmit > /dev/null; then
	echo "rpmsg-xmit not found, add rpmsg-utils to the image" >&2
	exit 1
fi

# If the firmware isn't already loaded at boot, load and start it with (the
# firmware is rpmsg_echo_sharc_core1.elf on the ADSP-SC846):
#   echo adi/rpmsg_echo_sharc_core1.ldr > /sys/class/remoteproc/remoteproc0/firmware
#   echo start > /sys/class/remoteproc/remoteproc0/state

ret=0
found=0
for ns in "$DEVICES"/virtio*.rpmsg_ns.*; do
	[ -e "$ns" ] || continue
	vdev=${ns##*/}
	vdev=${vdev%%.*}
	for chan in sharc-echo sharc-echo-cap; do
		# Use the lowest SHARC endpoint of the channel
		dev=
		for d in "$DEVICES/$vdev.$chan.-1."*; do
			[ -e "$d" ] || continue
			if [ -z "$dev" ] || [ "${d##*.}" -lt "${dev##*.}" ]; then
				dev=$d
			fi
		done
		[ -n "$dev" ] || continue
		found=1

		# Bind the channel to the RPMsg char driver, which creates /dev/rpmsg<n>
		if [ ! -d "$dev/rpmsg" ]; then
			echo rpmsg_chrdev > "$dev/driver_override"
			echo "${dev##*/}" > "$DRIVER/bind"
		fi
		node=/dev/$(ls "$dev/rpmsg")

		echo "${dev##*/} (SHARC endpoint ${dev##*.}, $node):"
		printf '%s' "$MSG" | rpmsg-xmit -n ${#MSG} "$node" &
		pid=$!
		# rpmsg-xmit waits for the reply forever, so give up after 2 seconds
		( sleep 2; kill $pid 2> /dev/null ) &
		if wait $pid; then
			echo
		else
			echo "no reply"
			ret=1
		fi
	done
done

if [ $found -eq 0 ]; then
	echo "No sharc-echo channels in $DEVICES, is the echo firmware running?" >&2
	exit 1
fi

exit $ret
