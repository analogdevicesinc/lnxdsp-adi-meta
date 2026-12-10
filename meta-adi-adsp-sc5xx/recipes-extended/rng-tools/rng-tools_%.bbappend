FILESEXTRAPATHS:prepend:adi-distro := "${THISDIR}/files:"

#Disable RNDR, not available on our ARM64
SRC_URI:append:adi-distro = " file://0001-Disable-RNDR-as-this-is-not-available-on-our-ARMv8.2.patch"

#Disable jitter entropy generation/initialization (software based and takes too long)
EXTRA_OECONF:append:adi-distro = " --disable-jitterentropy"

do_install:append:adi-distro() {
	sed -i \
            -e 's/\$EXTRA_ARGS/$EXTRA_ARGS -x jitter/' \
            ${D}${systemd_system_unitdir}/rng-tools.service
}
