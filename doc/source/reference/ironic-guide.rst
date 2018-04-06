.. _ironic-guide:

===============
Ironic in Kolla
===============

Overview
~~~~~~~~
Ironic works well in Kolla, though it is not currently tested as part of Kolla
CI, so may be subject to instability. Due to the wide range of hardware and
drivers supported by Ironic, this document will show how to deploy a reference
setup using libvirt to act as a baremetal node.

Pre-requisites
~~~~~~~~~~~~~~
This guide assumes a standard multinode Kolla deployment, as defined by the
`multinode` inventory. We are using a flat network - `192.168.0.1/24`.

We are using a single host running libvirt, with kvm nesting enabled. On top of
that we have several guests hosting the Kolla deployment, along with an
additional VM acting as the baremetal target. We will refer to the baremetal
target as `virtual-baremetal`:

.. code-block:: bash

  $ virsh list
   Id    Name                  State
  ------------------------------------
   95    operator              running
   96    control01             running
   97    control02             running
   98    control03             running
   101   network01             running
   102   network02             running
   103   compute01             running
   104   compute02             running
   105   storage01             running
   106   storage02             running
   123   storage03             running
   128   virtual-baremetal     shut off

.. end

Pre-Deploy
~~~~~~~~~~
In order to prevent the libvirt dnsmasq from intercepting the DHCP boot
requests from the baremetal provisioning process, we recommend killing the
libvirt managed process and running your own:

.. code-block:: bash

  $ ps -ef | grep dnsmasq
  nobody    6833     1  0 Mar05 ?        00:00:08 /sbin/dnsmasq --conf-file=/var/lib/libvirt/dnsmasq/default.conf --leasefile-ro --dhcp-script=/usr/libexec/libvirt_leaseshelper
  root      6834  6833  0 Mar05 ?        00:00:00 /sbin/dnsmasq --conf-file=/var/lib/libvirt/dnsmasq/default.conf --leasefile-ro --dhcp-script=/usr/libexec/libvirt_leaseshelper

  $ kill 6834 6833

.. end

Create a file called 'dnsmasq.conf':

.. code-block:: ini

  strict-order
  domain=virbr0
  expand-hosts
  except-interface=lo
  bind-dynamic
  interface=virbr0
  dhcp-range=192.168.5.2,192.168.5.254
  dhcp-no-override
  dhcp-authoritative
  dhcp-lease-max=253
  dhcp-hostsfile=/var/lib/libvirt/dnsmasq/virbr1.hostsfile
  addn-hosts=/var/lib/libvirt/dnsmasq/virbr1.addnhosts

  dhcp-host=52:54:00:ff:15:55,ignore

.. end

The two lines to note here are `dhcp-range`, and `dhcp-host`. `dhcp-range`
should be set to the range defined by your flat network, ideally excluding a
range that you plan to use for the baremetal. `dhcp-host` needs to be set to
the MAC of the main interface from the baremetal node, which can be found using
the following command:

.. code-block:: bash

  $ virsh domiflist virtual-baremetal
  Interface  Type       Source     Model       MAC
  -------------------------------------------------------
  tap52      bridge     virbr0     virtio      52:54:00:ff:15:55

.. end

Start your custom dnsmasq:

.. code-block:: bash

  $ /sbin/dnsmasq --conf-file=dnsmasq.conf --no-daemon

.. end

In order for Ironic to be able to control the virtual baremetal node,
a BMC simulator called `virtualbmc` can be used:

.. code-block:: bash

  $ yum install python-pip python-devel libvirt-devel gcc
  $ pip install virtualbmc
  $ vbmc add instance-00000001 --port 6230 --username admin --password password --address 0.0.0.0
  $ vbmc start --libvirt-uri=qemu:///session instance-00000001

.. end

The dependencies required to install virtualbmc are shown for redhat based
systems, other distros may be slightly different.

Pre-deployment Configuration
~~~~~~~~~~~~~~~~~~~~~~~~~~~~

Enable Ironic in ``/etc/kolla/globals.yml``:

.. code-block:: yaml

   enable_ironic: "yes"

.. end

In the same file, also define a range of IP addresses that will be available to
assigned to newly provisioned baremetal nodes:

.. code-block:: yaml

   ironic_dnsmasq_dhcp_range: "192.168.5.100,192.168.5.110"

.. end

A deploy kernel and ramdisk must be placed in ``/etc/kolla/config/ironic/``:

.. code-block:: yaml

   $ curl https://tarballs.openstack.org/ironic-python-agent/coreos/files/coreos_production_pxe.vmlinuz \
     -o /etc/kolla/config/ironic/ironic-agent.kernel

   $ curl https://tarballs.openstack.org/ironic-python-agent/coreos/files/coreos_production_pxe_image-oem.cpio.gz \
     -o /etc/kolla/config/ironic/ironic-agent.initramfs

.. end


Post-deployment configuration
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

Run the deploy, and use the `init-runonce` script which is supplied as part of
kolla-ansible to initialise the cloud with some defaults:

.. code-block:: bash

  $ kolla-ansible deploy
  $ tools/init-runonce

.. end

Next we need to provide Ironic with a `cleaning network`:

.. code-block:: bash

  $ openstack network list
  +--------------------------------------+----------+--------------------------------------+
  | ID                                   | Name     | Subnets                              |
  +--------------------------------------+----------+--------------------------------------+
  | 1894b308-f147-4d33-b081-3bc6018ecd25 | demo-net | 970c9ea3-b926-4a56-922f-c94316eb8613 |
  | 521737a5-7fb4-4dd1-a5cd-429717f9c990 | public1  | 5f2e44c4-08ef-4290-9d91-ddfb7742cced |
  +--------------------------------------+----------+--------------------------------------+

.. end

Take the ID of the provider network, in this case `public1`, and add it to
``/etc/kolla/globals.yml``:

.. code-block:: yaml

  ironic_cleaning_network: "521737a5-7fb4-4dd1-a5cd-429717f9c990"

.. end

Then reconfigure Ironic:

.. code-block:: bash

  $ kolla-ansible reconfigure --tags ironic

.. end

You are now ready to use Ironic to provision your baremetal node.

Provisioning the baremetal
~~~~~~~~~~~~~~~~~~~~~~~~~~

From this point we can mostly follow the upstream `Ironic documentation
<docs.openstack.org/ironic>`__.

Add the deploy kernel and ramdisk to Glance:

.. code-block:: bash

  $ openstack image create --disk-format aki --container-format aki --public \
    --file /etc/kolla/config/ironic/ironic-agent.kernel deploy-vmlinuz

  $ openstack image create --disk-format ari --container-format ari --public \
    --file /etc/kolla/config/ironic/ironic-agent.initramfs deploy-initrd

.. end

Create the baremetal flavor:

.. code-block:: bash

  $ openstack flavor create --ram 512 --disk 1 --vcpus 1 my-baremetal-flavor
  $ nova flavor-key my-baremetal-flavor set resources:CUSTOM_BAREMETAL_RESOURCE_CLASS=1

.. end

Create the baremetal node and associate a port:

.. code-block:: bash

  $ openstack baremetal node create --driver ipmi --name baremetal-node \
    --driver-info ipmi_port=6230 --driver-info ipmi_username=admin \
    --driver-info ipmi_password=password \
    --driver-info ipmi_address=192.168.5.1 \
    --resource-class baremetal-resource-class --property cpus=1 \
    --property memory_mb=512 --property local_gb=1 \
    --property cpu_arch=x86_64 \
    --driver-info deploy_kernel=15f3c95f-d778-43ad-8e3e-9357be09ca3d \
    --driver-info deploy_ramdisk=9b1e1ced-d84d-440a-b681-39c216f24121

  $ openstack baremetal port create 52:54:00:ff:15:55 --node 57aa574a-5fea-4468-afcf-e2551d464412

.. end

Make sure in the above command to substitute correct values for the kernel,
ramdisk, and MAC address.

Boot the baremetal:

.. code-block:: bash

  $ openstack server create --image cirros --flavor my-baremetal-flavor \
    --key-name mykey --nic net-id=1894b308-f147-4d33-b081-3bc6018ecd25 demo1

.. end

Notes
~~~~~

Debugging DHCP
--------------
The following `tcpdump` command can be very useful when debugging why dhcp
requests may not be hitting Ironic's dnsmasq server:

.. code-block:: bash

  $ tcpdump -i virbr0 port 67 or port 68 or port 69 -e -n

.. end

VNC
---
When PXE booting, the output may not be shown on the console shown by
`virsh console`. In this case, the following snippet may be added to your
virtual baremetal libvirt configuration to enable a VNC graphical console:

.. code-block:: xml

  <graphics type='vnc' port='-1' autoport='yes' listen='0.0.0.0'>
    <listen type='address' address='0.0.0.0'/>
  </graphics>
  <video>
    <model type='cirrus' vram='16384' heads='1' primary='yes'/>
    <address type='pci' domain='0x0000' bus='0x00' slot='0x02' function='0x0'/>
  </video>

.. end

With this in place you should be able to observe the boot process in much more
detail by connecting to your libvirt host using any VNC client.

iptables
--------
Many stages in the Ironic process can end up been blocked by misconfigured
iptables rules. Be sure to review these on each node; in a demo setup it is
often useful to just nuke things entirely:

.. code-block:: xml

  $ ansible -i ~/multinode -m shell -a 'iptables -F' all

.. end

Configuring the Web Console
---------------------------
Configuration based off upstream `Node web console
<https://docs.openstack.org/ironic/latest/admin/console.html#node-web-console>`__.

Serial speed must be the same as the serial configuration in the BIOS settings.
Default value: 115200bps, 8bit, non-parity.If you have different serial speed.

Set ironic_console_serial_speed in ``/etc/kolla/globals.yml``:

.. code-block:: yaml

   ironic_console_serial_speed: 9600n8

.. end

Useful links
------------
* Upstream Ironic documentation: https://docs.openstack.org/ironic/latest/

* Ironic's devstack tooling, which uses largely the same methods as described
  in this guide: https://github.com/openstack/ironic/tree/master/devstack

* Tripleo's Ironic documentation:
  https://docs.openstack.org/tripleo-docs/latest/install/advanced_deployment/baremetal_overcloud.html

* dnsmasq man page: http://www.thekelleys.org.uk/dnsmasq/docs/dnsmasq-man.html

* Using a custom dnsmasq with libvirt:
  https://serverfault.com/questions/840163/custom-dnsmasq-or-custom-options-with-libvrt
