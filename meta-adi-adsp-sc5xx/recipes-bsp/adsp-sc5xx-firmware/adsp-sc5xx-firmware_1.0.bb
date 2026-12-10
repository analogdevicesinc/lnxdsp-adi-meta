SUMMARY = "ADAU1761 codec and SHARC-ALSA firmware for ADSP-SC5xx boards"
DESCRIPTION = "ADAU1761 codec firmware, and the SHARC images and test tone of the SHARC-ALSA example"
HOMEPAGE = "https://github.com/analogdevicesinc/lnxdsp-adi-meta"
BUGTRACKER = "https://github.com/analogdevicesinc/lnxdsp-adi-meta/issues"
SECTION = "kernel"
LICENSE = "BSD-4-Clause"
LIC_FILES_CHKSUM = "file://LICENSE.adau1761;md5=e4c73a481bb7e9ad16049e80f22d669e"

SRC_URI = "file://adau1761.bin \
           file://LICENSE.adau1761 \
           file://sharc-alsa/icap-device-example.ldr \
           file://sharc-alsa/icap-sharc-alsa_Core1.ldr \
           file://sharc-alsa/icap-sharc-alsa_Core2.ldr \
           file://sharc-alsa/2Ch_L440_R200_48kHz_16bit_6s.wav \
           file://sharc-alsa/LICENSE.md \
"

S = "${UNPACKDIR}"

inherit allarch

do_install() {
    install -d ${D}${nonarch_base_libdir}/firmware
    install -m 0644 ${UNPACKDIR}/LICENSE.adau1761 ${D}${nonarch_base_libdir}/firmware
    install -m 0644 ${UNPACKDIR}/adau1761.bin ${D}${nonarch_base_libdir}/firmware
    install -m 0644 ${UNPACKDIR}/sharc-alsa/LICENSE.md ${D}${nonarch_base_libdir}/firmware
    install -m 0644 ${UNPACKDIR}/sharc-alsa/icap-device-example.ldr ${D}${nonarch_base_libdir}/firmware
    install -m 0644 ${UNPACKDIR}/sharc-alsa/icap-sharc-alsa_Core1.ldr ${D}${nonarch_base_libdir}/firmware
    install -m 0644 ${UNPACKDIR}/sharc-alsa/icap-sharc-alsa_Core2.ldr ${D}${nonarch_base_libdir}/firmware

    install -d ${D}${datadir}/sounds/alsa
    install -m 0644 ${UNPACKDIR}/sharc-alsa/2Ch_L440_R200_48kHz_16bit_6s.wav ${D}${datadir}/sounds/alsa
}

# Keep the package names of the linux-firmware bbappend these files came from
PACKAGES = "linux-firmware-adau1761 linux-firmware-sharc-alsa"

FILES:linux-firmware-adau1761 += "${nonarch_base_libdir}/firmware/LICENSE.adau1761 \
                                  ${nonarch_base_libdir}/firmware/adau1761.bin \
"

FILES:linux-firmware-sharc-alsa += "${nonarch_base_libdir}/firmware/LICENSE.md \
                                    ${nonarch_base_libdir}/firmware/icap-device-example.ldr \
                                    ${nonarch_base_libdir}/firmware/icap-sharc-alsa_Core1.ldr \
                                    ${nonarch_base_libdir}/firmware/icap-sharc-alsa_Core2.ldr \
                                    ${datadir}/sounds/alsa/2Ch_L440_R200_48kHz_16bit_6s.wav \
"
