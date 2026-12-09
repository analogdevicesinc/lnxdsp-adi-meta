USB_AUDIO = "\
	${@bb.utils.contains('DISTRO_FEATURES', 'adi_usb_gadget_audio', 'adi_usb_gadget_audio.inc', '', d)} \
"
require linux-adi.inc sharc_audio.inc ${USB_AUDIO}

LICENSE = "GPL-2.0-only"
LIC_FILES_CHKSUM = "file://COPYING;md5=6bc538ed5bd9a7fc9398086aedcd7e46"

DEPENDS += "u-boot-mkimage-native dtc-native u-boot-adi"

# Include kernel configuration fragments
SRC_URI:append = "\
	file://feature/cfg/nfs.cfg \
	file://feature/cfg/crypto.cfg \
	file://feature/cfg/tracepoints.cfg \
"
SRC_URI:remove:adsp-sc846-som-ezkit = "file://feature/cfg/tracepoints.cfg"

LINUX_VERSION = "6.18.31"
PV = "${LINUX_VERSION}+git"
KERNEL_BRANCH ?= "adsp-${LINUX_VERSION}-y"

SRCREV = "ed9005670afde13ad84c84894a5b986708809f19"


SRC_URI:append:adsp-sc594-som-ezkit = " file://feature/cfg/snd_ezkit.scc"
SRC_URI:append:adsp-sc589-ezkit = " file://feature/cfg/snd_ezkit.scc"
SRC_URI:append:adsp-sc584-ezkit = " file://feature/cfg/snd_ezkit.scc"
SRC_URI:append:adsp-sc573-ezlite = " file://feature/cfg/snd_ezkit.scc"
SRC_URI:append:adsp-sc589-mini = " file://feature/cfg/snd_mini.scc"

SRC_URI:append:adsp-sc598-som-ezkit = " file://feature/cfg/pkte.cfg"
SRC_URI:append:adsp-sc598-som-ezkit = ' file://0001-SC598-fix-stmmac-dma-split-header-crash.patch'
SRC_URI:append:adsp-sc598-som-ezkit = "${@bb.utils.contains('CMA_PATCH', '1', ' file://enable_cma.cfg', '', d)}"
SRC_URI:append = "${@bb.utils.contains('ADSP_DEBUG', '1', ' file://0001-Yocto-Debug-Build.patch', '', d)}"
SRC_URI:append = ' file://0001-snd-sc5xx-Matching-implementation-to-legacy.patch'
SRC_URI:append = " file://0001-ubi-block-Fix-reads-into-highmem-pages.patch"

do_install:append(){
	rm -rf ${D}/lib/modules/*-yocto-standard/modules.builtin.modinfo
}

