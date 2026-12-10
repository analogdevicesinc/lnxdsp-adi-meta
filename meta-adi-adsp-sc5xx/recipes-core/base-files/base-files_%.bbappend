FILESEXTRAPATHS:append:adi-distro := "${THISDIR}/${PN}:"

# Replace the generated /etc/issue and /etc/issue.net with the ADI banner
do_install:append:adi-distro () {
	install -m 644 ${UNPACKDIR}/issue*  ${D}${sysconfdir}
	: > ${D}${sysconfdir}/motd
}
