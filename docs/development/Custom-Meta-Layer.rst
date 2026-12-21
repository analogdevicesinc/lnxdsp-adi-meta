Creating a Custom Meta Layer
============================

Introduction
------------

Yocto builds are organised into layers: collections of metadata (recipes,
configuration files, and patches) that each address a specific concern. The ADI
release ships several layers covering the BSP, kernel, drivers, and example
images. Any customisation that belongs to your product, whether adding
packages, patching upstream recipes, or tweaking configuration, should live in
a separate layer that you own and maintain independently of the ADI sources.

This guide creates a minimal ``meta-custom`` layer, registers it with the build
system, and walks through a simple recipe to confirm everything is working.

Prerequisites
-------------

A working Yocto build environment is assumed. If you don't have one set up yet,
follow the
:doc:`Getting Started guide <../getting-started/Getting-Started-with-ADSP‐SC598-(Linux-for-ADSP‐SC5xx-Processors-main)>`
before continuing.

The examples here use the SC598 SOM EZKit (``adsp-sc598-som-ezkit``). The steps
are identical for any other supported board.

Creating the Layer
------------------

Open a kas shell first so the Yocto tools are available:

.. shell::

   $cd ~/adsp-sc598-som-ezkit-yocto-build
   $. .venv/bin/activate
   $KAS_MACHINE=adsp-sc598-som-ezkit kas shell config/kas/adsp-sc5xx.yml

The shell starts in ``build/``. Create the layer in a new ``sources``
directory of the workspace:

.. shell::

   $bitbake-layers create-layer ../sources/meta-custom

This generates the basic skeleton:

.. code-block:: text

   sources/meta-custom/
   ├── conf/
   │   └── layer.conf
   ├── recipes-example/
   │   └── example/
   │       └── example_0.1.bb
   ├── COPYING.MIT
   └── README

``layer.conf`` is populated with defaults for ``BBFILE_COLLECTIONS``,
``BBFILES``, and ``LAYERSERIES_COMPAT``. No changes are needed there to get
started.

Registering the Layer
---------------------

Add the layer to ``build/conf/bblayers.conf``:

.. shell::

   $bitbake-layers add-layer ../sources/meta-custom

To confirm it was registered:

.. shell::

   $bitbake-layers show-layers

``meta-custom`` should appear in the list alongside the existing layers.

kas regenerates ``bblayers.conf``. To retain the layer in subsequent sessions,
exit the kas shell and create ``custom.yml`` in the workspace. The
``meta-adi`` entry points kas at the ``config`` checkout, because
``kas/adsp-sc5xx.yml`` otherwise takes ``meta-adi`` to be the directory of the
top-level configuration file, which is now the workspace:

.. code-block:: yaml

   header:
     version: 14
     includes:
       - config/kas/adsp-sc5xx.yml
   repos:
     meta-adi:
       path: config
     meta-custom:
       path: sources/meta-custom
       layers:
         .:

Then reopen the shell with this configuration:

.. shell::

   $KAS_MACHINE=adsp-sc598-som-ezkit kas shell custom.yml

A Simple Recipe
---------------

The example below installs a small shell script onto the target. It covers the
essentials of a recipe: declaring a license, referencing local source files,
and installing them into the correct location on the target filesystem.

Create the recipe directory and a ``files`` subdirectory for local sources:

.. shell::

   $mkdir -p ../sources/meta-custom/recipes-custom/hello-adi/files

Create ``../sources/meta-custom/recipes-custom/hello-adi/files/hello-adi.sh``:

.. code-block::

   #!/bin/sh
   echo "Hello from ADSP-SC598"

Create the recipe file at
``../sources/meta-custom/recipes-custom/hello-adi/hello-adi_1.0.bb``:

.. code-block::

   SUMMARY = "Custom example script"
   LICENSE = "MIT"
   LIC_FILES_CHKSUM = "file://${COMMON_LICENSE_DIR}/MIT;md5=0835ade698e0bcf8506ecda2f7b4f302"

   SRC_URI = "file://hello-adi.sh"

   S = "${UNPACKDIR}"

   do_install() {
       install -d ${D}${bindir}
       install -m 0755 ${S}/hello-adi.sh ${D}${bindir}/hello-adi
   }

Including the Recipe in the Image
----------------------------------

Recipes are not automatically included in an image. The simplest way to add
``hello-adi`` to a build is to append to ``IMAGE_INSTALL`` in
``build/conf/auto.conf``:

.. code-block::

   IMAGE_INSTALL:append = " hello-adi"

Then build:

.. shell::

   $bitbake adsp-sc5xx-minimal

Once the board is booted, the script will be at ``/usr/bin/hello-adi``:

.. code-block:: text

   root@adsp-sc598-som-ezkit:~# hello-adi
   Hello from ADSP-SC598

Using bbappend
--------------

A ``bbappend`` file lets you modify an existing recipe without touching it
directly, keeping your changes cleanly separated in ``meta-custom``. The ``%``
wildcard in the filename matches any version of the recipe.

As a simple example, the board's hostname can be changed by appending to
``base-files``, which is the recipe responsible for ``/etc/hostname``. Create
``../sources/meta-custom/recipes-core/base-files/base-files_%.bbappend``:

.. code-block::

   hostname = "myadspdevboard"

After rebuilding and booting, the shell prompt will reflect the change:

.. code-block:: text

   root@myadspdevboard:~#

For a more complete image recipe example, see ``adsp-custom-ramdisk`` in the
:doc:`FAQ <../faq/Frequently-Asked-Questions>`.

Patching the Kernel
-------------------

The same bbappend mechanism is used to carry kernel patches in your layer. This
is how you keep product-specific kernel changes out of the ADI sources and
under your own version control.

The kernel source is available inside the Yocto build tree after the first
build, or can be cloned separately as described in :doc:`Linux Kernel
Development <Linux-Kernel-Development>`. Make your change, commit it, then
generate a patch file with ``git format-patch``. The ADI distros treat a patch
without an ``Upstream-Status`` tag as a fatal QA error (``Missing
Upstream-Status in patch``), so add one to the commit message;
``Inappropriate [product specific]`` suits a change that won't be sent
upstream:

.. shell::

   $git commit -a -m "init: add custom build tag" \
   $   -m "Upstream-Status: Inappropriate [product specific]"
   $git format-patch -1 -o ~/my-patches/

As a minimal example, adding a ``pr_info`` call near the top of
``start_kernel()`` in ``init/main.c`` produces a message visible in ``dmesg``
on every boot:

.. code-block:: c

   pr_info("Custom build: ADSP-SC598 production image\n");

The patch file generated by ``git format-patch`` will look something like this:

.. code-block:: text

   From a1b2c3d4e5f6 Mon Sep 17 00:00:00 2001
   From: Your Name <your.name@example.com>
   Date: Mon, 01 Jan 2024 00:00:00 +0000
   Subject: [PATCH] init: add custom build tag

   Upstream-Status: Inappropriate [product specific]
   ---
    init/main.c | 1 +
    1 file changed, 1 insertion(+)

   diff --git a/init/main.c b/init/main.c
   --- a/init/main.c
   +++ b/init/main.c
   @@ -... @@
   +	pr_info("Custom build: ADSP-SC598 production image\n");

Copy the patch into the layer under a ``linux-adi`` subdirectory next to the
bbappend:

.. shell::

   $mkdir -p ../sources/meta-custom/recipes-kernel/linux/linux-adi
   $cp ~/my-patches/0001-init-add-custom-build-tag.patch \
   $   ../sources/meta-custom/recipes-kernel/linux/linux-adi/

Create ``../sources/meta-custom/recipes-kernel/linux/linux-adi_%.bbappend``:

.. code-block::

   FILESEXTRAPATHS:prepend := "${THISDIR}/${PN}:"

   SRC_URI:append = " file://0001-init-add-custom-build-tag.patch"

``FILESEXTRAPATHS:prepend`` tells BitBake to look for ``file://`` references in
the ``linux-adi/`` subdirectory next to the bbappend before searching anywhere
else.

Rebuild the kernel and boot the board. The message will appear in the early
boot log:

.. code-block:: text

   root@adsp-sc598-som-ezkit:~# dmesg | grep "Custom build"
   [    0.000000] Custom build: ADSP-SC598 production image

Using the BSP Layer with Your Own Distro
----------------------------------------

``meta-adi-adsp-sc5xx`` holds both the board support and the ADI reference
distros, ``adi-distro-glibc`` and ``adi-distro-musl`` (``adi-security`` is in
``meta-adi-adsp-sc5xx-security``). The reference distros add ``adi-distro`` to
``DISTROOVERRIDES``, and the layer's bbappends for recipes from other layers,
such as ``base-files``, ``systemd``, ``busybox``, ``openssh``, ``rng-tools``
and ``alsa-lib``, only take effect with that override. With your own
``DISTRO``, those recipes build as they do upstream: there is no ADI login
banner, no systemd watchdog or ``ttySC0`` getty settings, and BusyBox uses its
upstream configuration.

To apply the ADI settings anyway, add the override to your distro
configuration:

.. code-block::

   DISTROOVERRIDES:append = ":adi-distro"

Alternatively, copy only the bbappends you need into your own layer, and drop
their ``:adi-distro`` qualifiers, otherwise they have no effect.

The ``adsp-sc5xx-*`` images are evaluation images. They set the root password
to ``adi`` and enable the ``allow-root-login`` image feature, so SSH accepts root logins.
Use your own image recipe for a production image.

``linux-adi``, ``u-boot-adi``, ``adsp-boot``, ``rpmsg-echo-example`` and the
``adsp-sc5xx-*`` images inherit the ``adsp-sc5xx-compatible`` class, whose
``COMPATIBLE_MACHINE`` lists the ADI reference machines. BitBake skips these
recipes for any other ``MACHINE``, so for a custom board extend
``COMPATIBLE_MACHINE`` in a bbappend in your layer, for example
``linux-adi_%.bbappend``:

.. code-block::

   COMPATIBLE_MACHINE:append = "|my-sc598-board"
