DESCRIPTION = "RPMsg-List Echo Example program for ADI"
LICENSE = "CLOSED"

inherit adsp-sc5xx-compatible

INHIBIT_PACKAGE_STRIP = "1"
INHIBIT_PACKAGE_DEBUG_SPLIT = "1"
INHIBIT_SYSROOT_STRIP = "1"

INSANE_SKIP:${PN} += "arch"
S = "${UNPACKDIR}"
PACKAGE_ARCH = "${MACHINE_ARCH}"

ECHO_FW_EXT = "ldr"
ECHO_FW_EXT:adsp-sc846-som-ezkit = "elf"

ECHO_FW = " file://echo_core1-${MACHINE}.${ECHO_FW_EXT} file://echo_core2-${MACHINE}.${ECHO_FW_EXT}"
ECHO_FW:adsp-sc846-som-ezkit = " file://echo_core1-${MACHINE}.${ECHO_FW_EXT}"

ECHO_FW_FILES = " ${nonarch_base_libdir}/firmware/adi/rpmsg_echo_sharc_core1.${ECHO_FW_EXT} ${nonarch_base_libdir}/firmware/adi/rpmsg_echo_sharc_core2.${ECHO_FW_EXT}"
ECHO_FW_FILES:adsp-sc846-som-ezkit = " ${nonarch_base_libdir}/firmware/adi/rpmsg_echo_sharc_core1.${ECHO_FW_EXT}"

SRC_URI += " \
	${ECHO_FW} \
	file://test_rpmsg_echo.sh \
"

do_install() {
	install -m 0755 -d ${D}${bindir}
	install -m 0755 ${UNPACKDIR}/test_rpmsg_echo.sh ${D}${bindir}

	if [ -n "${ECHO_FW}" ]; then
		install -m 0755 -d ${D}${nonarch_base_libdir}/firmware/adi
		install -m 0755 ${UNPACKDIR}/echo_core1-${MACHINE}.${ECHO_FW_EXT} ${D}${nonarch_base_libdir}/firmware/adi/rpmsg_echo_sharc_core1.${ECHO_FW_EXT}
		if [ -e "${UNPACKDIR}/echo_core2-${MACHINE}.${ECHO_FW_EXT}" ]
		then
			install -m 0755 ${UNPACKDIR}/echo_core2-${MACHINE}.${ECHO_FW_EXT} ${D}${nonarch_base_libdir}/firmware/adi/rpmsg_echo_sharc_core2.${ECHO_FW_EXT}
		fi
	fi
}

FILES:${PN} += " \
	${ECHO_FW_FILES} \
	${bindir}/test_rpmsg_echo.sh \
"
