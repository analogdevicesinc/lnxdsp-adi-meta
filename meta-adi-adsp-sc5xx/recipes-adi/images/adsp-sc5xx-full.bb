inherit adsp-sc5xx

SUMMARY = "Full image for Analog Devices ADSP-SC5xx boards"
LICENSE = "MIT"

IMAGE_FSTYPES:remove = "erofs-lz4hc.ubi flash nand xspi"

FILE_SYSTEM_TOOLS = "\
	e2fsprogs \
"

SOUND = " \
	alsa-utils \
	alsa-lib \
	rpmsg-utils \
	dbus \
"

UTILS = " \
    iperf3 \
    netperf \
    cpufrequtils \
    uftrace \
    ltrace \
    strace \
    bonnie++ \
    python3 \
"

IMAGE_INSTALL += " \
    ${UTILS} \
   	${FILE_SYSTEM_TOOLS} \
	${SOUND} \
	ltp \
	linuxptp \
	linux-firmware-rtl8192su \
	linux-firmware-adau1761 \
	libopus \
	opus-tools \
"
