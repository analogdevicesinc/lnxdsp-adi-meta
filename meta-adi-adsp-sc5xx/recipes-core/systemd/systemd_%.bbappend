FILESEXTRAPATHS:append:adi-distro := "${THISDIR}/${PN}:"

SRC_URI:append:adi-distro = " file://90-override.conf file://watchdog.conf file://console.conf"

# OSC 3008 context sequences show up as garbage on serial consoles (minicom, screen, etc.)
PACKAGECONFIG:remove:adi-distro = "osc-context"

do_install:append:adi-distro() {
	install -d ${D}/usr/lib/sysctl.d
	install -m 0644 ${UNPACKDIR}/90-override.conf ${D}/usr/lib/sysctl.d

	install -d ${D}${systemd_unitdir}/system.conf.d
	install -m 0644 ${UNPACKDIR}/watchdog.conf ${D}${systemd_unitdir}/system.conf.d

	install -d ${D}${systemd_system_unitdir}/serial-getty@ttySC0.service.d
	install -m 0644 ${UNPACKDIR}/console.conf ${D}${systemd_system_unitdir}/serial-getty@ttySC0.service.d/10-adsp-console.conf
}
