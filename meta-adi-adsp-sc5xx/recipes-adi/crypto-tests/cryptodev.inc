FILESEXTRAPATHS:prepend:adi-distro := "${THISDIR}/cryptodev-linux:"

NON_COMPAT_PACTH = "file://0001-Disable-installing-header-file-provided-by-another-p.patch"
SRC_URI:remove:adi-distro = "${@d.getVar('NON_COMPAT_PACTH')}"

SRC_URI:append:adi-distro = " \
    file://0001-Add-in-CRC32_HMAC-for-ADI-driver.patch \
"
