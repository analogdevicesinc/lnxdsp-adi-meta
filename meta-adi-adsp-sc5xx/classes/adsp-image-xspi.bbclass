inherit adsp-genimage

IMAGE_TYPES:append = " xspi"
IMAGE_TYPEDEP:xspi = "erofs-lz4hc"

IMAGE_CMD:xspi = "adsp_genimage xspi"

do_image_xspi[depends] += " \
    genimage-native:do_populate_sysroot \
    mtd-utils-native:do_populate_sysroot \
    ${ADSP_GENIMAGE_DEPENDS} \
"
do_image_xspi[file-checksums] += "${ADSP_GENIMAGE_DIR}/xspi.cfg:True"
