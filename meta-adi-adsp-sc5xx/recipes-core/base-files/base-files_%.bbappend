FILESEXTRAPATHS:append:adi-distro := "${THISDIR}/${PN}:"

do_install:append:adi-distro () {
	install -m 644 ${UNPACKDIR}/issue*  ${D}${sysconfdir}
	: > ${D}${sysconfdir}/motd
}
