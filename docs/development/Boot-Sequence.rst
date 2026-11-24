Boot Sequence
=============

Introduction
------------

This page aims to outline the boot sequence of ADSP-SC5xx platforms.

Overview
--------

The Boot ROM is responsible for initial start up - when the board powers on,
the cores are brought online, and the ARM core will begin executing from the
Boot ROM.

The Boot ROM will then boot the system according to the Boot Mode - set by a
rotary switch on the carrier boards, or 3 pins on the SoC more generally. Boot
modes 0 through 6 are available, with 7 reserved. They are defined in the HRM
of the relevant SoC (Table 47-15 for the SC598, for example) as follows:

.. list-table:: Boot Modes
   :header-rows: 1
   :widths: 10 10 10 10 15 45

   * - Number (SC57x) :adi:`(HRM) <media/en/dsp-documentation/processor-manuals/adsp-sc57x-2157x_hwr.pdf#page=2696>`
     - Number (SC58x) :adi:`(HRM) <media/en/dsp-documentation/processor-manuals/SC58x-2158x-hrm.pdf#page=3440>`
     - Number (SC591/2/4) :adi:`(HRM) <media/en/dsp-documentation/processor-manuals/adsp-2159x-sc591-592-594-hrm.pdf#page=2951>`
     - Number (SC596/8) :adi:`(HRM) <media/en/dsp-documentation/processor-manuals/adsp-sc595-sc596-sc598-hrm.pdf#page=3501>`
     - Boot Source
     - Description
   * - 0
     - 0
     - 0
     - 0
     - No Boot
     - The processor does not boot. Rather the boot kernel executes some of
       the preboot operations then enters an endless WFI/IDLE state. Used
       generally when there is no other boot source available, e.g. during
       first setup or if the usual boot source is corrupted, or in debugging.
       JTAG or another debugging connection can then be used to boot the
       system.
   * - 1
     - 1
     - 1
     - 1
     - SPI Controller Boot
     - Boot from the onboard SPI Flash memory. The most commonly used mode
       to boot U-Boot and Linux.
   * - 2
     - 2
     - 2
     - 2
     - SPI Target Boot
     - Boot from the SPI interface, configured as a target.
   * - 3
     - 7
     - 3
     - 3
     - UART Boot
     - Boot through the UART interface, configured as a target.
   * - 4
     - 6
     - 4
     - 4
     - LINKPORT Boot
     - Boot through the LINKPORT peripheral, configured as a target. Only
       available on some systems.
   * - \-
     - \-
     - 5
     - 5
     - OSPI Controller Boot
     - Boot from the onboard Octal SPI Flash memory. Only available on
       systems with OSPI.
   * - \-
     - \-
     - \-
     - 6
     - eMMC Controller Boot
     - Boot from an eMMC chip or card.
   * - 5,6,7
     - 3,4,5
     - 6,7
     - 7
     - Reserved
     - \-

Note, there are *Controller* and *Target* boot modes. In *Target* boot modes,
the processor functions as a target to a host device. In these modes, the host
device usually applies the reset sequence and waits until the processor is
ready to boot, depending on the peripheral in use, and transmits the boot
stream data to the processor. In *Controller* boot modes, the processor
controls the peripheral and requests data via the peripheral as and when
required.

Below is a flowchart that gives an overview of the U-Boot/Linux boot process in
some of these modes.

.. figure:: https://github.com/user-attachments/assets/e16d6c26-9f5b-429f-9f43-d78f8f6edb3e
   :alt: Boot Order Overview Flowchart

   Boot Order Overview Flowchart

SHARC Core initialisation
-------------------------

There are two main ways the SHARC cores can be brought online, both of which use the `remoteproc framework <https://docs.kernel.org/staging/remoteproc.html>`_:

- In U-Boot, using the ``rproc`` command, leaving communication with the
  Linux Kernel to the rpmsg framework.
- Within Linux, using the Linux remoteproc driver.

U-Boot
~~~~~~

U-Boot does not perform any initialisation during boot - instead, the ``rproc``
command is used after booting into the U-Boot shell. When the ``rproc init``
command is run, U-Boot will probe any available SHARC cores and initialise
them. They can then be brought online by loading firmware with ``rproc load
...`` and ``rproc start <n>``.

Currently, only ``init``, ``list``, ``start`` and ``load`` are supported by
U-Boot for ADSP-SC5xx. No documentation for these commands exists online, but
the following is the help information from the U-Boot shell for these commands:

.. code-block:: none

   rproc - Control operation of remote processors in an SoC

   Usage:
   rproc  [init|list|load|start|stop|reset|is_running|ping]
                    Where:
                   [addr] is a memory address
                   <id> is a numerical identifier for the remote processor
                        provided by 'list' command.
                   Note: Remote processors must be initalized prior to usage
                   Note: Services are dependent on the driver capability
                         'list' command shows the capability of each device

           Subcommands:
           init <id> - Enumerate and initalize the remote processor.
                             if id is not passed, initialize all the remote prcessors
           list   - list available remote processors
           load <id> [addr] [size]- Load the remote processor with binary
                             image stored at address [addr] in memory
           start <id>      - Start the remote processor(must be loaded)

`Technical information on U-Boot's remoteproc support <https://docs.u-boot.org/en/latest/develop/driver-model/remoteproc-framework.html>`_ is available in the U-Boot developer documentation.

Linux
~~~~~

Overview
^^^^^^^^

After the system has booted the kernel and mounted the initramfs, the
remoteproc driver is initialised. It first probes the cores, before loading
default firmware (located in ``/lib/firmware``, both in the initramfs and in
the normal root filesystem), set by each core's ``firmware-name`` device tree
property. By default this is ``adi/rpmsg_echo_sharc_core<n>.ldr``, or
``adi/rpmsg_echo_sharc_core1.elf`` on the ADSP-SC846.

The rpmsg interface is then brought online to enable communication with the
cores, creating a communication channel for each core.

The firmware of the cores can be controlled from within Linux using the
remoteproc interface, under ``/sys/class/remoteproc/remoteproc<core n>/``. For
example usage, see the "Using Linux (remoteproc)" section in the
:doc:`../examples/SHARC‐ALSA-Example`.

In More Detail
^^^^^^^^^^^^^^

- Initial bring-up occurs within the probe function of the ADI remoteproc driver - :git-linux:`adi_remoteproc_probe <ed9005670afde13ad84c84894a5b986708809f19:drivers/remoteproc/adi_remoteproc.c#L998>`. This makes a number of calls to the core Linux remoteproc driver:

  - :git-linux:`devm_rproc_alloc <ed9005670afde13ad84c84894a5b986708809f19:drivers/remoteproc/remoteproc_core.c#L2628>` to allocate a remoteproc handle
  - :git-linux:`rproc_add <ed9005670afde13ad84c84894a5b986708809f19:drivers/remoteproc/remoteproc_core.c#L2290>` to register the device, which also calls :git-linux:`rproc_validate <ed9005670afde13ad84c84894a5b986708809f19:drivers/remoteproc/remoteproc_core.c#L2233>` to ensure the device can be started by the driver.

    - e.g. if the device is offline and has no start function, ``rproc_validate`` will fail.
    - If this succeeds, ``<device name> is available`` is printed.
    - Finally, :git-linux:`rproc_boot <ed9005670afde13ad84c84894a5b986708809f19:drivers/remoteproc/remoteproc_core.c#L1909>` is triggered, and the core is powered up.

After ``rproc_boot``, firmware loading begins. ``adi/rpmsg_echo_sharc_core<core n>.ldr``
is loaded from the initramfs by
:git-linux:`request_firmware <ed9005670afde13ad84c84894a5b986708809f19:drivers/base/firmware_loader/main.c#L950>` (from Linux's generic firmware loader driver), then
:git-linux:`rproc_start <ed9005670afde13ad84c84894a5b986708809f19:drivers/remoteproc/remoteproc_core.c#L1267>` is called, passing the loaded firmware. The firmware is then
loaded onto the core over DMA, using
:git-linux:`ldr_load <ed9005670afde13ad84c84894a5b986708809f19:drivers/remoteproc/adi_remoteproc.c#L333>`, as well as the resource table (which was loaded during probing).
ELF firmware, such as the ADSP-SC846 default, is loaded with
:git-linux:`rproc_elf_load_segments <ed9005670afde13ad84c84894a5b986708809f19:drivers/remoteproc/remoteproc_elf_loader.c#L160>` instead.
Finally, the core is reset and started, and begins running the default
firmware.
