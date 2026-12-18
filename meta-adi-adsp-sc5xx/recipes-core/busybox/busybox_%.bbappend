FILESEXTRAPATHS:prepend:adi-distro := "${THISDIR}/busybox:"

SRC_URI:append:adi-distro = " \
	file://defconfig \
	file://tiny.cfg \
"
