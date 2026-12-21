RPMsg
================

Introduction
------------

This guide introduces RPMsg, the inter-processor communication protocol that
enables ADSP-SC5xx processors to seamlessly coordinate between the ARM Cortex-A
cores running Linux and the SHARC+ DSP cores running bare-metal or RTOS
applications. Understanding RPMsg is essential for building applications that
leverage the full heterogeneous computing capabilities of your ADSP-SC5xx
platform.

RPMsg allows different processors on the same system-on-chip to communicate
efficiently through shared memory, even when they're running different
operating systems or execution environments. For example, your Linux
application on the ARM core can send audio processing commands to SHARC+ DSP
cores and receive results back—all through standardized RPMsg channels.

**What you'll learn:**

* How RPMsg works and its fundamental architecture
* The boot process and how processors establish communication roles
* RPMsg integration with Linux and the remoteproc framework
* Setting up and testing RPMsg communication using Yocto

.. note::
   This guide provides an introduction to RPMsg concepts and basic testing. For deeper implementation details, refer to the specific project documentation for `Linux RPMsg driver <https://docs.kernel.org/staging/rpmsg.html>`_, `OpenAMP <https://www.openampproject.org/>`_, or `RPMsg-Lite <https://github.com/analogdevicesinc/rpmsg-lite>`__.

What is RPMsg?
--------------

RPMsg is a communication protocol for heterogeneous inter-processor
communication. These processors are often on the same SoC but isolated from
each other via software (for instance, a board may boot up Linux with an ARM
processor while additional microcontrollers (remote processors) run an RTOS or
some bare-metal application).

RPMsg Working
-------------

Considering one of ADI's DSP offerings as an example: the :adi:`ADSP-SC598 <en/products/adsp-sc598.html>`. This board contains 2 SHARC+ processing cores
and 1 Arm Cortex A55, where the Arm processor is used to run Linux and is
isolated, via software, from both the SHARC cores. All processors however share
the memory provided to the system (L2 and L3).

In this scenario, we will aim to establish communication between a SHARC core
and the cortex-A55. Both sides will require clients to handle RPMsg related
activity. For the Arm processor, since it is running Linux, the kernel includes
support for RPMsg via a `dedicated driver
<https://docs.kernel.org/staging/rpmsg.html>`_.

The latter, however, is currently assumed to be running bare-metal applications/RTOS only. Due to this, a lightweight, bare-metal library called `rpmsg-lite <https://github.com/analogdevicesinc/rpmsg-lite.git>`_ is utilized. It implements a subset of features from Linux's RPMsg implementation to allow devices such as small MCUs to utilize this framework.

Although RPMsg-based communication is possible between any combination of
processors (Arm-SHARC/SHARC-SHARC), the following is discussed with respect to
Arm-SHARC interactions.

Fundamental workings
~~~~~~~~~~~~~~~~~~~~

The communication takes place via shared memory, and hence, these processors
share and know certain regions in the common memory space to search for the
relevant data structures. Depending on which processor gets access to the
memory first, it will assume the role of the "main" processor, while the other
assumes the role of the "sub" processor. The main processor populates the MCAPI
region with relevant data structures (such as the resource table) indicating
its presence as well as determines the memory regions to be used for the
inter-processor communication. Once the "sub" boots up, it discovers the MCAPI
region has already been populated, parses the data structures and sets a flag
in the region to indicate that it is ready to establish communication.

It is now assumed that the role of the main processor was assumed by the Arm
chip. Since the Arm processor needs to communicate to the SHARC core, it will
have to go through the following steps and establish a channel:

* Establish an RPMsg endpoint
* Announce its presence to the remote processor (sends the source address and endpoint name)
* Remote processor then establishes its own endpoint and a channel using the metadata obtained from the announcement

It should be noted that a channel is a software concept and hence, a single
device can have multiple channels. Each channel is tied to endpoints, which are
then tied to particular function callbacks. Once created, they do not need to
be re-established.

.. image:: https://github.com/analogdevicesinc/lnxdsp-adi-meta/assets/141642367/9e08142a-147c-4aed-8c1f-48e48a80a461
   :width: 400

When the Arm processor wants to communicate via the abovementioned channel, it
populates the shared memory region associated with the channel and triggers an
interrupt on the SHARC core via the TRU, notifying it about the change made.
The SHARC core can now update its values and process the new changes
accordingly. The inverse is also true when a SHARC core wants to communicate to
the Arm processor.

RPMsg and Linux
~~~~~~~~~~~~~~~

Before discussing the RPMsg interaction between a SHARC core running a
baremetal application and an Arm core running linux, it is essential that the
boot process of the machine in focus is discussed since it also provides a
couple of options to the user, allowing changing the "main" and "sub"
processors.

Boot process
^^^^^^^^^^^^

When a board is powered up, the following takes place:

* The processors reads the bootrom and runs some pre-requisite tasks before each boot
* The processor then loads the first stage bootloader(SPL) from a fixed memory address
* SPL then passes the control to the second stage bootloader, or the full version of U-Boot in this case

.. image:: https://github.com/analogdevicesinc/lnxdsp-adi-meta/assets/141642367/5343408e-6fd5-4c8c-b539-116dd58dde1b
   :width: 400

After this point, there are two paths that the user can take:

1. Let linux boot as normal

   During initialization of the remoteproc driver, MCAPI region is populated,
   and the SHARC processor is initialized, forcing it to take the role of "sub"

2. Parse and Load the firmware for the SHARC core and run it

   This will enable the MCAPI region to be populated by the SHARC core and will
   allow it to assume the role of "main"

.. image:: https://github.com/analogdevicesinc/lnxdsp-adi-meta/assets/141642367/ddbfcefe-d151-4151-9201-e31f464c488b
   :width: 800

.. note::

   In both cases, the SHARC core is initialized by sending a binary to it and
   running it.

Once the MCAPI interface has been populated and metadata exchanged, the RPMsg
driver initializes similarly to the previous section. For security purposes,
Linux creates RPMsg devices for each RPMsg channel. These are dynamically
created, following which, the system continues to boot as usual.

It is recommended that the source code for the respective driver is referred to
from the :git-linux:`analogdevicesinc/linux <>` repository for a deeper
understanding.

Testing
-------

Testing can be conducted via following methods:

1. Include relevant packages in your Yocto distribution
2. Build from scratch using the RPMsg guides listed in the `rpmsg-utils <https://github.com/analogdevicesinc/rpmsg-utils>`_ and `rpmsg-examples <https://github.com/analogdevicesinc/rpmsg-examples>`_ repositories.

Since this is an introductory guide, it will only document the former approach.
For a more in-depth usage, it is encouraged for the user to refer to the
abovementioned repositories.

RPMsg with yocto
~~~~~~~~~~~~~~~~

1. In the ``conf/auto.conf`` file within the build directory, append the
   following: ``IMAGE_INSTALL:append = " rpmsg-utils "``. kas regenerates
   ``conf/local.conf``, so changes made there are lost.

.. note::

   Make sure the build uses the ``linux_only_audio`` audio mode. It is enabled
   by default by ``kas/adsp-sc5xx.yml``; if you selected another audio mode in
   ``conf/auto.conf``, remove it.

2. Booting into Linux, the following messages should be visible in the kernel boot log:

.. code-block:: text

   [    2.287157] adi_remoteproc 28240000.sharc: Resource table set, enable rpmsg
   [    2.294342] remoteproc remoteproc0: sharc is available
   [    2.299856] remoteproc remoteproc0: powering up sharc
   [    2.305201] adi_remoteproc 28a40000.sharc: Resource table set, enable rpmsg
   [    2.312092] remoteproc remoteproc0: Booting fw image adi/rpmsg_echo_sharc_core1.ldr, size 53120
   [    2.320872] remoteproc remoteproc1: sharc is available
   [    2.330718] remoteproc remoteproc1: powering up sharc
   [    2.344852] remoteproc remoteproc1: Booting fw image adi/rpmsg_echo_sharc_core2.ldr, size 53120

.. note::

   As it can be seen, the first boot method (as documented above) is utilized
   here, where remoteproc is responsible for populating the MCAPI region, load
   and execute the required firmware into the SHARC cores.

.. code-block:: text

   [    2.355468] virtio_rpmsg_bus virtio0: creating channel sharc-echo addr 0x120
   [    2.362579] virtio_rpmsg_bus virtio0: creating channel sharc-echo-cap addr 0x160
   [    2.369907] virtio_rpmsg_bus virtio0: creating channel sharc-echo addr 0x121
   [    2.376928] virtio_rpmsg_bus virtio0: creating channel sharc-echo-cap addr 0x161
   ...

.. note::

   These messages indicate that RPMsg has now created channels dynamically with
   the SHARC cores using the virtio framework (establishing shared memory
   communication). ``virtio0`` is SHARC core 1 and ``virtio1`` is SHARC core
   2, and ``addr`` is the address of the SHARC endpoint of the channel.

3. Find the endpoints of the SHARC firmware.

   The SHARC firmware announces its endpoints when it starts, and their
   addresses differ between boards and firmware builds, so look them up on
   the target instead of reusing the addresses shown here. Linux creates a
   device for each announced channel under ``/sys/bus/rpmsg/devices``, named
   ``virtio<n>.<channel>.<local address>.<SHARC endpoint>``, with the SHARC
   endpoint address in decimal:

.. shell::

   $ls /sys/bus/rpmsg/devices | grep sharc-echo
    virtio0.sharc-echo-cap.-1.352
    ...
    virtio0.sharc-echo.-1.288
    ...
    virtio1.sharc-echo-cap.-1.384
    ...
    virtio1.sharc-echo.-1.320
    ...

Each core can announce several endpoints for a channel; any of them can be
used. The ADSP-SC598 example firmware above announces 32 of each, for example
``virtio0.sharc-echo.-1.288`` to ``virtio0.sharc-echo.-1.319``. The same
address is in the ``dst`` file of the device, in hexadecimal:

.. shell::

   $cat /sys/bus/rpmsg/devices/virtio0.sharc-echo.-1.288/dst
    0x120

4. Bind the endpoint to the RPMsg char driver, which creates a ``/dev/rpmsg<n>``
   device for it, and find which device was created from the ``rpmsg``
   directory of the endpoint:

.. shell::

   $dev=virtio0.sharc-echo.-1.288
   $echo rpmsg_chrdev > /sys/bus/rpmsg/devices/$dev/driver_override
   $echo $dev > /sys/bus/rpmsg/drivers/rpmsg_chrdev/bind
   $ls /sys/bus/rpmsg/devices/$dev/rpmsg
    rpmsg0

.. note::

   ``rpmsg-bind-chardev -p virtio0.sharc-echo.-1. -n 1 -e 288 -s 100`` binds
   the endpoint the same way, where ``-e`` is the SHARC endpoint. With this
   kernel it also prints ``Can't find rpmsg_ctrl for virtio0.sharc-echo.-1.288``
   and ignores ``-s``, but the ``/dev/rpmsg<n>`` device is still created. The
   ``<n>`` numbers are given out in the order the endpoints are bound, so
   always check the ``rpmsg`` directory rather than assuming one.

5. Test the mechanism with an echo example, sending the message to the device
   of the endpoint. Repeat the binding for the ``sharc-echo-cap`` channel and
   for ``virtio1`` to test the capitalized echo and the second core.

.. shell::

   $echo hello | rpmsg-xmit -n 5 /dev/rpmsg0
    hello => echo from Core1

``test_rpmsg_echo.sh``, installed with the echo example, does all of the above:
it finds the lowest ``sharc-echo`` and ``sharc-echo-cap`` endpoint of each
core, binds it, and sends it a message:

.. shell::

   $test_rpmsg_echo.sh hello
    virtio0.sharc-echo.-1.288 (SHARC endpoint 288, /dev/rpmsg0):
    hello => echo from Core1
    virtio0.sharc-echo-cap.-1.352 (SHARC endpoint 352, /dev/rpmsg1):
    HELLO => capitalized echo from Core1
    virtio1.sharc-echo.-1.320 (SHARC endpoint 320, /dev/rpmsg2):
    hello => echo from Core2
    virtio1.sharc-echo-cap.-1.384 (SHARC endpoint 384, /dev/rpmsg3):
    HELLO => capitalized echo from Core2

It prints ``no reply`` for an endpoint that doesn't answer within 2 seconds.
