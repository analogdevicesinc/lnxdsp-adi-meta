U-Boot Environment
==================

Introduction
------------

This page contains information about using and working with the U-Boot
environment.

About the Environment
---------------------

The U-Boot environment is a text-based key-value store within U-Boot,
used to store information such as board-specific commands, run-time
configuration options, network information and settings, filesystem
settings and more.

Some Examples include: - The board’s IP address - can be set manually or
by DHCP - The boot commands, such as ``spiboot`` and ``nfsboot``, and the
kernel arguments they pass - Autoboot options,
such as the boot delay and key used to stop autoboot

On ADSP boards, U-Boot does not store the environment: it starts with the
default environment built into U-Boot on every boot (``Loading Environment
from nowhere... OK``). Changes made at the U-Boot prompt last until the next
reset.

More information on the environment, and many of the environment
variables used by U-Boot, see `Environment
Variables <https://docs.u-boot.org/en/latest/usage/environment.html>`__
in the U-Boot docs.

Interacting with the Environment
--------------------------------

``env`` command
~~~~~~~~~~~~~~~

U-Boot provides the ``env`` command to interact with the environment.
The basic commands are:

-  ``env set <name> [value]`` (alias ``setenv``) - set value ``name`` to
   ``value``, or deletes ``name`` if ``value`` is not present.

-  ``env print [name]`` (alias ``printenv``) - print value ``name``, or
   the whole environment if ``name`` is not present.

-  ``env default (-a | name ...)`` - set one or more values specified by
   ``name`` to their default values, or reset the entire environment if
   ``-a`` specified.

-  ``env load`` and ``env save`` (alias ``saveenv``) - load/save the
   environment from persistent storage. ADSP boards have none, so
   ``saveenv`` prints ``Saving Environment to nowhere... not possible``.

For a full command listing, see `env
command <https://docs.u-boot.org/en/latest/usage/cmd/env.html>`__ in the
U-Boot docs.

The ``edit <name>`` command is also provided to interactively edit the
contents of environment variable ``name``.

Using Environment Variables
~~~~~~~~~~~~~~~~~~~~~~~~~~~

There are two main ways to use environment variables: - The ``run``
command will execute the contents of a variable. For example, the
``spiboot`` command is stored as an environment variable, so is
executed using ``run spiboot``. - Using curly-brace notation,
similarly to Unix shells. For example, ``wget ${loadaddr}
${serverip}:/fitImage`` will download the ``fitImage`` to the address
stored in ``loadaddr``, from the server whose IP is stored in
``serverip``.

The Persistent Environment
--------------------------

The ADSP boards' U-Boot configurations do not set
``CONFIG_ENV_IS_IN_SPI_FLASH`` or any other environment location, so U-Boot
builds with ``CONFIG_ENV_IS_NOWHERE``: boot media are programmed from Linux,
not from U-Boot. To change the environment permanently, change the default
environment and rebuild U-Boot.

The Default Environment
-----------------------

As previously described, U-Boot loads the default environment on every
boot. This is defined by plain-text environment files in U-Boot’s source.

Values common to all ADSP boards, such as the boot commands, are defined in
:git-u-boot:`adi_boot.env <adi-u-boot-2025.10.y:include/env/adi/adi_boot.env>`.
Each board has its own environment file under ``board/adi/`` that sets the
board specific options, selects the supported boot methods and includes
``adi_boot.env`` - for example, for SC598, in
:git-u-boot:`sc598-som-ezkit.env <adi-u-boot-2025.10.y:board/adi/sc598-som-ezkit/sc598-som-ezkit.env>`.

The default environment can also be manually loaded using the
``env default`` command, described in the `env command <#env-command>`__
section.

Setting Default Boot Method
----------------------------

The default boot method (i.e., boot used by autoboot or executed after
issuing ``boot`` within U-Boot shell) is set by ``CONFIG_BOOTCOMMAND`` in the
board's U-Boot defconfig: ``run spiboot``, or ``run ramboot`` on the
ADSP-SC573. To use another boot
method until the next reset, run the following within U-Boot:

.. code-block:: console

   => setenv bootcmd 'run <boot method>'
   => boot

Boot method can be set to the following, where the board supports it:

* ``spiboot``
* ``ospiboot`` (ADSP-SC594, ADSP-SC598 EZ-KIT and ADSP-SC846)
* ``nandboot`` (ADSP-SC846 EZ-KIT with SPI NAND)
* ``ramboot``
* ``nfsboot``
* ``mmcboot``
* ``usbboot`` (not ADSP-SC846)

Important Notes
~~~~~~~~~~~~~~~

* ``spiboot`` and ``ospiboot`` select the flash to read from themselves, in
  ``sfdev`` and ``ospidev``.
* ``nfsboot`` and ``ramboot`` download the ``fitImage`` with ``wget``, from the
  web server at ``serverip`` on port ``httpdstp`` (8000 by default). Run
  ``dhcp``, or set ``ipaddr`` and ``serverip``, first.
