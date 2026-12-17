Frequently Asked Questions
===========================

This page answers common questions about developing with Linux for ADSP-SC5xx processors. For additional support, visit the :ez:`EngineerZone forum <linux-software-drivers>` or check the `GitHub issues <https://github.com/analogdevicesinc/lnxdsp-adi-meta/issues>`_.

How do I add packages to my Linux filesystem?
----------------------------------------------

Adding Custom Packages
~~~~~~~~~~~~~~~~~~~~~~

To add a package (for example, ``ethtool``) to your target image, first locate the Yocto Project recipe through the `OpenEmbedded Layer Index <https://layers.openembedded.org/layerindex/branch/master/recipes/>`_.

.. image:: https://github.com/analogdevicesinc/lnxdsp-adi-meta/assets/110021710/7bfec7fc-df8f-4bad-819c-a7484dbb2075
   :width: 600
   :alt: OpenEmbedded Layer Index search example

Method 1: Using auto.conf (Recommended)
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

Add the package to your image by appending this line to ``conf/auto.conf``:

.. code-block::

   IMAGE_INSTALL:append = " ethtool"

.. note::
   Always include a space before the package name when using ``:append`` to
   avoid concatenation with the previous entry.

Method 2: Using a Custom Recipe
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

Alternatively, add the package directly to your custom recipe file:

.. code-block:: diff

   diff --git a/meta-custom/recipes-custom/images/adsp-custom-ramdisk.bb b/meta-custom/recipes-custom/images/adsp-custom-ramdisk.bb
   index a98b1f9..e070e6f 100644
   --- a/meta-custom/recipes-custom/images/adsp-custom-ramdisk.bb
   +++ b/meta-custom/recipes-custom/images/adsp-custom-ramdisk.bb
   @@ -6,6 +6,8 @@ IMAGE_INSTALL = " \
        packagegroup-core-boot \
        linux-firmware-fastboot \
        fastboot-listener \
   +    ethtool \
   "
   DISTRO_FEATURES = " ram"

Build the Image
~~~~~~~~~~~~~~~

Build your image to include the new package, from the workspace created in the
Getting Started guide:

.. shell::

   $KAS_MACHINE=adsp-sc598-som-ezkit kas build config/kas/adsp-sc5xx.yml --target adsp-custom-ramdisk

If the recipe is in your own layer, use the kas configuration that includes it
instead, see :doc:`Creating a Custom Meta Layer
<../development/Custom-Meta-Layer>`.

The package will be deployed into the Linux filesystem during the build
process.

**See also:** :doc:`Linux Kernel Development <../development/Linux-Kernel-Development>`

How do I debug a SHARC application while running Linux on ARM?
---------------------------------------------------------------

Overview
~~~~~~~~

When debugging SHARC applications using CrossCore Embedded Studio (CCES) while
Linux runs on the ARM core, you must configure the debug session carefully to
avoid interfering with Linux execution. Since the ARM core boots first and
starts Linux, the system is already running when you connect the debugger.

Required Debug Session Settings
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

To debug SHARC cores safely while Linux runs on ARM:

1. **Do not load preloads or applications to the ARM core** - Prevents memory corruption
2. **Disable processor reset** - Keeps Linux running
3. **Disable semihosting** - Avoids interference with Linux system calls

Step 1: Do Not Load ARM Core Applications
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

**Problem:** By default, CCES attempts to load applications onto the ARM core,
which overwrites the L2 and L3 memory used by Linux.

**Solution:** When creating the debug session:

* Remove any preload or initcode binaries for the ARM core
* Ensure no application is loaded to the ARM core
* This preserves the memory regions reserved for Linux

.. note::
   This assumes you're using the default memory configuration or have correctly
   partitioned memory between cores. See :doc:`Configuring System Memory <../development/Configuring-System-Memory-When-Using-Linux-and-SHARC-Applications>`.

Step 2: Disable Processor Reset on Reload
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

**Problem:** CCES resets the entire processor when starting a debug session,
which erases Linux from memory.

**Solution:** In the debug session settings:

* Uncheck **"Reset on reload"**
* This allows the debug session to attach without resetting the system

Step 3: Disable Semihosting
~~~~~~~~~~~~~~~~~~~~~~~~~~~~

**Problem:** CCES uses ARM Supervisor Call (SVC) instructions for host
communication. Linux also uses these instructions for system calls, causing
severe performance degradation or crashes when semihosting is enabled.

**Solution:** In the debug session settings:

* Uncheck **"Use semihosting"**
* This prevents the emulator from halting on every SVC instruction

**Result:** Linux continues running normally while you debug SHARC
applications.

How do I use my own development repositories?
----------------------------------------------

This guide explains how to configure your Yocto build to use custom Git
repositories, allowing you to work with your own forks or private repositories.

Prerequisites
~~~~~~~~~~~~~

Ensure your host PC is properly configured: :doc:`Setting Up Your Host PC <../getting-started/Setting-Up-Your-Host-PC-(Linux-for-ADSP‐SC5xx-Processors-6.x.x)>`.

Step 1: Download Source Code
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

.. shell::

   $mkdir ~/linux-dsp-own-repos
   $cd ~/linux-dsp-own-repos
   $python3 -m venv .venv
   $. .venv/bin/activate
   $pip install kas
   $git clone https://github.com/analogdevicesinc/lnxdsp-adi-meta.git meta-adi
   $cd meta-adi

If you maintain a fork of ``lnxdsp-adi-meta``, use its URL instead.

Step 2: Configure kas
~~~~~~~~~~~~~~~~~~~~~

.. shell::

   $export KAS_MACHINE=adsp-sc598-som-ezkit
   $kas checkout kas/adsp-sc5xx.yml

.. note::
   Pinned configurations for selected older releases are available under
   ``kas/releases/``. These fetch the release's pinned meta-adi revision
   rather than using your local checkout.

Step 3: Configure Kernel and U-Boot Repositories
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

Point U-Boot and Linux kernel recipes to your custom repositories by adding
``build/conf/auto.conf`` (preserved by kas):

.. code-block::

   # Add to build/conf/auto.conf
   UBOOT_GIT_URI = "git://$YOUR_REPO_PATH/u-boot.git"
   UBOOT_BRANCH = "main"
   SRCREV:pn-u-boot-adi = "${AUTOREV}"
   KERNEL_GIT_URI = "git://$YOUR_REPO_PATH/linux.git"
   KERNEL_BRANCH = "main"
   SRCREV:pn-linux-adi = "${AUTOREV}"

Replace ``$YOUR_REPO_PATH`` with your repository locations and adjust branch
names as needed.

The recipes pin ``SRCREV`` to a specific commit, so setting only the branch
still fetches that commit. ``${AUTOREV}`` builds the latest commit on your
branch. To build a fixed commit instead, set ``SRCREV:pn-u-boot-adi`` and
``SRCREV:pn-linux-adi`` to that commit hash.

The kernel build checks that the source matches ``LINUX_VERSION`` from the
``linux-adi`` recipe. If your branch is based on a different kernel version,
also set ``LINUX_VERSION:pn-linux-adi`` to that version (for example
``"6.12.0"``), otherwise ``do_kernel_version_sanity_check`` fails.

Step 4: Build with Custom Repositories
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

Configure your build environment and start building:

.. shell::

   $cd ~/linux-dsp-own-repos/meta-adi
   $. ../.venv/bin/activate
   $KAS_MACHINE=adsp-sc598-som-ezkit kas shell kas/adsp-sc5xx.yml -c 'bitbake adsp-sc5xx-minimal'

**Common build targets:**

* ``u-boot-adi`` - U-Boot bootloader
* ``linux-adi`` - Linux kernel
* ``adsp-sc5xx-minimal`` - Minimal root filesystem image
* ``adsp-sc5xx-full`` - Full-featured root filesystem image

**Benefits of using custom repositories:**

* Maintain proprietary modifications
* Implement custom versioning and branching strategies
* Enable CI/CD integration with your development workflow
* Control access and review processes

How do I allocate a peripheral to the SHARC cores?
---------------------------------------------------

Understanding Peripheral Allocation
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

By default, all peripherals are allocated to the ARM core. The ARM core, as the
booting processor, manages **pinmux** (pin multiplexing) configuration for all
peripherals. Only one core should configure the pinmux to avoid conflicts.

Peripheral allocation is controlled through Linux device tree files, located in
the kernel source at ``arch/arm/boot/dts`` (ARM) or ``arch/arm64/boot/dts/adi``
(ARM64). Each platform has:

* A family-level device tree (e.g., ``sc57x.dtsi``)
* A board-specific device tree (e.g., ``sc573-ezlite.dts``)

Example: Default Configuration
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

Family-level device tree (``sc57x.dtsi``):

.. code-block:: dts

   lp0: linkport@0 {
       compatible = "linkport0";
       interrupt-parent = <&gic>;
       interrupts = <GIC_SPI 77 IRQ_TYPE_LEVEL_HIGH>,
                    <GIC_SPI 78 IRQ_TYPE_LEVEL_HIGH>;
       clock-div = <2>;
       status = "disabled";
   };

Board-specific device tree (``sc573-ezlite.dts``) enables the peripheral, with
the pins described by the ``lp0_default`` group under ``&pinctrl``:

.. code-block:: dts

   &lp0 {
       pinctrl-names = "default";
       pinctrl-0 = <&lp0_default>;
       status = "okay";
   };

Allocating a Peripheral to SHARC
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

To allocate a peripheral to SHARC cores, modify the board-specific device tree.
The ARM core still configures the pinmux but doesn't interact with the
peripheral otherwise.

**Example: Allocating Linkport0 to SHARC**

**Step 1:** Disable the peripheral in Linux by setting ``status = "disabled"``
in the board device tree:

.. code-block:: dts

   &lp0 {
       status = "disabled";
   };

**Step 2:** Have the pin controller claim the peripheral's pins itself, as a
pinctrl hog, so that Linux configures the pinmux at boot even though no Linux
driver uses the pins:

.. code-block:: dts

   &pinctrl {
       pinctrl-names = "default";
       pinctrl-0 = <&lp0_default>;
   };

If the board device tree has no pin group for the peripheral, add one under
``&pinctrl`` with the ``pinmux`` macros from
``include/dt-bindings/pinctrl/adi,adsp-<soc>-pinctrl.h``, as the existing
groups do.

**Result:** Linux configures the pinmux at boot but doesn't access the
peripheral. The SHARC core can use Linkport0 exclusively without interference.

.. note::
   After modifying device trees, rebuild the kernel and deploy the updated
   device tree blob (DTB) to your target. The changes take effect on the next
   boot.

**See also:** :doc:`Configuring System Memory <../development/Configuring-System-Memory-When-Using-Linux-and-SHARC-Applications>`
for memory partitioning between cores.

.. _faq-identify-som-carrier-revisions:

How do I identify my SOM and Carrier board revisions?
------------------------------------------------------

SOM Board Revision
~~~~~~~~~~~~~~~~~~

The revision number is located on the top side of the SOM board, on the
opposite side from the USB UART port connector.

.. image:: /images/som_adsp_sc598.jpg
   :alt: ADSP-SC598 SOM
   :width: 600

.. image:: /images/som_board_revision.png
   :alt: SOM Board Revision
   :width: 600

On the ADSP-SC846 SOM, the revision is printed on the top near the edge of the
connector.

.. image:: /images/som_rev_sc846.jpg
   :alt: ADSP-SC846 SOM Board Revision
   :width: 600

Carrier Board Revision
~~~~~~~~~~~~~~~~~~~~~~

Revision numbers are on the bottom part of the carrier board.

.. image:: /images/carrier_ezkit.jpg
   :alt: Carrier EZKIT
   :width: 600

.. image:: /images/carrier_board_revision.png
   :alt: Carrier Board Revision
   :width: 600

On the EZ-KIT 2 carrier (``EV-SOMCRR2-EZKIT``), the revision is printed in the
corner on the top of the board.

.. image:: /images/ezkit2_rev.jpg
   :alt: EZ-KIT 2 Carrier Board Revision
   :width: 600
