# Files directory
FILESEXTRAPATHS:prepend:adi-distro := "${THISDIR}/files:"

# Sources
SRC_URI:append:adi-distro = " \
    file://interfaces \
"
