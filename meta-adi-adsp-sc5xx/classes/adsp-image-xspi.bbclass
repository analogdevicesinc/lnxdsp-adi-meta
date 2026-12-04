# "xspi" image type: xspi.img, the whole octal SPI (xSPI) NOR flash, laid out
# by the board's xspi.cfg (adsp-genimage.bbclass) as the device tree
# partitions it. The rootfs partition holds the EROFS rootfs in a static UBI
# volume named "rootfs", built by genimage for the eraseblock size of the
# xSPI flash, which differs from that of the SPI flash rootfs.ubi is built
# for.

inherit adsp-genimage

IMAGE_TYPES += "xspi"
IMAGE_TYPEDEP:xspi = "erofs-lz4hc"

IMAGE_CMD:xspi = "adsp_genimage xspi"

do_image_xspi[depends] += " \
    genimage-native:do_populate_sysroot \
    mtd-utils-native:do_populate_sysroot \
    ${ADSP_GENIMAGE_DEPENDS} \
"
do_image_xspi[file-checksums] += "${ADSP_GENIMAGE_DIR}/xspi.cfg:True"
