inherit core-image extrausers adsp-sc5xx-compatible adsp-fit-generation adsp-image-flash adsp-image-emmc adsp-image-nand adsp-image-usb adsp-image-xspi

SUMMARY = "Minimal image for Analog Devices ADSP-SC5xx boards"
LICENSE = "MIT"

INITRD_NAME = "adsp-sc5xx-ramdisk-${MACHINE}.cpio.gz"

SHARC_ALSA_BINARIES = "${@bb.utils.contains_any('DISTRO_FEATURES', 'adi_sharc_alsa_audio', 'sharc-audio', '', d)}"
HYBRID_BINARIES = "${@bb.utils.contains_any('DISTRO_FEATURES', 'adi_hybrid_audio', 'hybrid-audio', '', d)}"
LINUX_ONLY_BINARIES = "${@bb.utils.contains_any('DISTRO_FEATURES', 'linux_only_audio', 'rpmsg-echo-example', '', d)}"

ICC = " \
	rpmsg-utils \
	${SHARC_ALSA_BINARIES} \
	${HYBRID_BINARIES} \
	${LINUX_ONLY_BINARIES} \
"

CRYPTO = " \
    openssl \
    openssl-bin \
    cryptodev-linux \
    cryptodev-module \
"

IMAGE_INSTALL = " \
    packagegroup-core-boot \
    packagegroup-base \
    ${CORE_IMAGE_EXTRA_INSTALL} \
    alsa-utils \
    openssh \
    openssl \
    iproute2 \
    iproute2-tc \
    ncurses \
    util-linux \
    rng-tools \
    spidev-test \
    spitools \
    mtd-utils \
    mtd-utils-ubifs \
    e2fsprogs \
    ${ICC} \
    ${CRYPTO} \
    libgpiod libgpiod-tools \
"

# printf "%q" $(mkpasswd -m sha256crypt adi)
PASSWD_ROOT = "\$5\$j9T8zDE13LXUGyc6\$utDvGwFWR.kt/AKwwbHnXC14HJBqbcWwvLoDDLMQrc8"
EXTRA_USERS_PARAMS = "usermod -p '${PASSWD_ROOT}' root;"

TOOLCHAIN_HOST_TASK:append = " nativesdk-openocd-adi"
TOOLCHAIN_HOST_TASK:append = " nativesdk-ldr-adi"

IMAGE_FSTYPES:append = " tar.xz erofs-lz4hc.ubi ext4"

# The images of the machine's boot media (ADSP_GENIMAGE_TYPES, see
# adsp-genimage.bbclass)
IMAGE_FSTYPES:append = "${@bb.utils.contains('ADSP_GENIMAGE_TYPES', 'flash', ' flash', '', d)}"
IMAGE_FSTYPES:append = "${@bb.utils.contains('ADSP_GENIMAGE_TYPES', 'emmc', ' emmc', '', d)}"
IMAGE_FSTYPES:append = "${@bb.utils.contains('ADSP_GENIMAGE_TYPES', 'nand', ' nand', '', d)}"
IMAGE_FSTYPES:append = "${@bb.utils.contains('ADSP_GENIMAGE_TYPES', 'usb', ' usb', '', d)}"
IMAGE_FSTYPES:append = "${@bb.utils.contains('ADSP_GENIMAGE_TYPES', 'xspi', ' xspi', '', d)}"

# sc573-ezlite has limited SPI flash; the minimal image is too large for its
# rootfs partition, so EROFS is only produced for the tiny image on that machine.
IMAGE_FSTYPES:remove:adsp-sc573-ezlite = "erofs-lz4hc.ubi flash"

# Keep the freedesktop MIME database out of the rootfs. Nothing here consumes
# MIME types, but wrynose pulls the database in along two independent weak
# edges, so both have to be named:
#
#   systemd       RRECOMMENDS systemd-mime       (systemd_259.5.bb, new in wrynose)
#   glib-2.0      RRECOMMENDS shared-mime-info   (glib.inc)
#
# and mime.bbclass then injects a *hard* RDEPENDS on shared-mime-info-data into
# any package shipping ${datadir}/mime/packages/*.xml, which systemd-mime does.
# Excluding only one edge leaves the other pulling the data back in; on
# adsp-sc5xx-minimal the systemd edge alone was worth 12 LEBs, both together 66.
#
# glib itself stays, and should: libgpiod RDEPENDS on glib-2.0-utils, so glib is
# a genuine runtime dependency of this image rather than MIME collateral.
BAD_RECOMMENDATIONS += "systemd-mime shared-mime-info"

# libcrypto RRECOMMENDS the OpenSSL legacy provider (DES, MD4, RC4 and others),
# which adi-distro-shared.conf builds for crypto-tests. Keep it out of the images
# unless something RDEPENDS on it.
BAD_RECOMMENDATIONS += "openssl-ossl-module-legacy"

ADSP_SC5XX_INIT_SCRIPT := "${THISDIR}/files/init"

install_init_script(){
    # Create firmware directory in rootfs and install init script
    install -d ${IMAGE_ROOTFS}/usr/firmware
    install -m 755 ${ADSP_SC5XX_INIT_SCRIPT} ${IMAGE_ROOTFS}/usr/firmware/init
}

ROOTFS_POSTPROCESS_COMMAND += "install_init_script"
do_rootfs[file-checksums] += "${ADSP_SC5XX_INIT_SCRIPT}:True"

do_create_programming_images(){
    PROG_DIR="${DEPLOY_DIR_IMAGE}/programming-images/${IMAGE_BASENAME}"
    rm -rf ${PROG_DIR}
    install -d ${PROG_DIR}

    # Copy U-boot ldr images
    if [ -f ${DEPLOY_DIR_IMAGE}/u-boot-spl.ldr ]; then
        cp ${DEPLOY_DIR_IMAGE}/u-boot-spl.ldr ${PROG_DIR}/
    fi
    if [ -f ${DEPLOY_DIR_IMAGE}/u-boot.ldr ]; then
        cp ${DEPLOY_DIR_IMAGE}/u-boot.ldr ${PROG_DIR}/
    fi

    # Copy fitImage
    if [ -f ${DEPLOY_DIR_IMAGE}/fitImage ]; then
        cp ${DEPLOY_DIR_IMAGE}/fitImage ${PROG_DIR}/
    fi

    # Copy rootfs.ubi
    if [ -f ${DEPLOY_DIR_IMAGE}/${IMAGE_BASENAME}-${MACHINE}.rootfs.erofs-lz4hc.ubi ]; then
        cp ${DEPLOY_DIR_IMAGE}/${IMAGE_BASENAME}-${MACHINE}.rootfs.erofs-lz4hc.ubi ${PROG_DIR}/rootfs.ubi
    fi

    if [ -f ${DEPLOY_DIR_IMAGE}/${IMAGE_BASENAME}-${MACHINE}.rootfs.ext4 ]; then
        cp ${DEPLOY_DIR_IMAGE}/${IMAGE_BASENAME}-${MACHINE}.rootfs.ext4 ${PROG_DIR}/rootfs.ext4
    fi

    # Copy the whole eMMC image
    if [ -f ${DEPLOY_DIR_IMAGE}/${IMAGE_BASENAME}-${MACHINE}.rootfs.emmc ]; then
        cp ${DEPLOY_DIR_IMAGE}/${IMAGE_BASENAME}-${MACHINE}.rootfs.emmc ${PROG_DIR}/emmc.img
    fi

    # Copy the SPI NAND image
    if [ -f ${DEPLOY_DIR_IMAGE}/${IMAGE_BASENAME}-${MACHINE}.rootfs.nand ]; then
        cp ${DEPLOY_DIR_IMAGE}/${IMAGE_BASENAME}-${MACHINE}.rootfs.nand ${PROG_DIR}/nand.img
    fi

    # Copy the whole SPI flash image
    if [ -f ${DEPLOY_DIR_IMAGE}/${IMAGE_BASENAME}-${MACHINE}.rootfs.flash ]; then
        cp ${DEPLOY_DIR_IMAGE}/${IMAGE_BASENAME}-${MACHINE}.rootfs.flash ${PROG_DIR}/flash.img
    fi

    # Copy the whole xSPI flash image
    if [ -f ${DEPLOY_DIR_IMAGE}/${IMAGE_BASENAME}-${MACHINE}.rootfs.xspi ]; then
        cp ${DEPLOY_DIR_IMAGE}/${IMAGE_BASENAME}-${MACHINE}.rootfs.xspi ${PROG_DIR}/xspi.img
    fi

    # Copy the whole USB image
    if [ -f ${DEPLOY_DIR_IMAGE}/${IMAGE_BASENAME}-${MACHINE}.rootfs.usb ]; then
        cp ${DEPLOY_DIR_IMAGE}/${IMAGE_BASENAME}-${MACHINE}.rootfs.usb ${PROG_DIR}/usb.img
    fi

    echo "Programming images created in: ${PROG_DIR}"
    ls -la ${PROG_DIR}
}

addtask create_programming_images after do_image_complete before do_build

do_create_programming_images[depends] += "\
    virtual/bootloader:do_deploy \
    virtual/kernel:do_deploy \
"

do_create_programming_images[vardeps] += "KERNEL_DEVICETREE IMAGE_BASENAME MACHINE"
