FILESEXTRAPATHS:prepend:adi-distro := "${THISDIR}/linuxptp-test:"

SRC_URI:append:adi-distro = " \
	file://0001-Add-linuxptp-adi-patch-for-testptp.patch \
	file://0002-Fix-compilation-error-if-__GLIBC_PREREQ-is-not-defin.patch \
"

do_compile:append:adi-distro() {
	cd ${S}
	${CC} ${CFLAGS} ${LDFLAGS} testptp.c -o testptp -lrt
}

do_install:append:adi-distro() {
	install -d ${D}/usr/bin
	install -d ${D}${sysconfdir}
	install -m 755 ${S}/testptp ${D}/usr/bin/
	install -m 755 ${S}/configs/default.cfg ${D}${sysconfdir}/ptp4l.cfg
}
