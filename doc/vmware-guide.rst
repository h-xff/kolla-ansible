.. _vmware-guide:

====================
VMware in Kolla
====================

Overview
========
Kolla can deploy Nova and Neutron Service(s) for VMware vSphere.
Depending on the network architecture (NsxV or DVS) you choose, Kolla deploy
the following OpenStack services for VMware vSphere:

For VMware NsxV:
* nova-compute
* neutron-server

For VMware DVS:
* nova-compute
* neutron-server
* neutron-dhcp-agent
* neutron-metadata-agent

Kolla also support configure VMware datastore as Glance and Cinder backend,
and VMware metering in Ceilometer.

Because the `vmware-nsx<https://github.com/openstack/vmware-nsx>`__ driver for
neutron use completely different architecture than other type of virtualization,
it cannot coexist with other type of virtualization in one region. In neutron
vmware-nsx drivers, nova-compute and neutron-server act like a agent to translate
openstack actions into what vSphere API can understand. Neutron does not directly
take control of the Open vSwitch inside VMware environment but through API
exposed by vSphere.

For VMware DVS, Neutron DHCP agent does not attach to the Open vSwitch inside
VMware enviroment, but attach to the Open vSwitch brige called br-dvs on the
OpenStack side and sending DCHP response through VLAN. The same as the DCHP
agent, Neutron metadata agent attach to the br-dvs brige and work through VLAN.

.. note::

    VWware NSX-V also supports Neutron FWaaS and LBaaS services, but this is not
    integrated into Kolla yet. These features will be implemented in the future.

.. note::

    VMware NSX-DVS plugin does not support tenant network, so all the VM should
    attach to Provider VLAN/Flat networks.

Preparation for VMware environment with VMware NSX-V
====================================================

You should have a working NSX-V environment, this part is out of scope of Ansible
and should be done manually.
For more information, please see `VWware NSX-V documentaion <https://docs.vmware.com/en/VMware-NSX-for-vSphere/>`__.

.. note::

    In addition, it is important to modify the firewall rule of vSphere to make
    sure that VNC is accessible from outside VMware environment.

    On every VMware host, Edit /etc/vmware/firewall/vnc.xml as below:

.. code-block:: console

    <!-- FirewallRule for VNC Console -->
    <ConfigRoot>
    <service>
    <id>VNC</id>
    <rule id = '0000'>
    <direction>inbound</direction>
    <protocol>tcp</protocol>
    <porttype>dst</porttype>
    <port>
    <begin>5900</begin>
    <end>5999</end>
    </port>
    </rule>
    <rule id = '0001'>
    <direction>outbound</direction>
    <protocol>tcp</protocol>
    <porttype>dst</porttype>
    <port>
    <begin>0</begin>
    <end>65535</end>
    </port>
    </rule>
    <enabled>true</enabled>
    <required>false</required>
    </service>
    </ConfigRoot>

    Then refresh the firewall config by:

.. code-block:: console

    esxcli network firewall refresh

    Verify that the firewall config is applied:

.. code-block:: console

    esxcli network firewall ruleset list


Operations on Kolla deployer node for VMware NSX-V
==================================================

Enable VMware nova-compute plugin in  ``/etc/kolla/globals.yml``:

.. code-block:: console

    nova_compute_virt_type: "vmware"

Enable NSX-V neutron-server plugin in ``/etc/kolla/globals.yml``:

.. code-block:: console

    neutron_plugin_agent: "vmware_nsxv"

If you want to set VMware datastore as Cinder backend, enable it in ``/etc/kolla/globals.yml``:

.. code-block:: console

    enable_cinder: "yes"
    cinder_backend_vmwarevc_vmdk: "yes"

If you want to set VMware datastore as Glance backend, enable it in ``/etc/kolla/globals.yml``:

.. code-block:: console

    glance_backend_vmware: "yes"

VMWare options are required in ``/etc/kolla/globals.yml``, these option should be
configured correctly according to the NSX-V environment you installed before.

Options for nova-compute and ceilometer:

.. code-block:: console

    vmware_vcenter_host_ip: "127.0.0.1"
    vmware_vcenter_host_username: "admin"
    vmware_vcenter_host_password: "admin"
    vmware_vcenter_cluster_name: "cluster-1"
    vmware_vcenter_insecure: "True"
    vmware_vcenter_datastore_regex: ".*"

Option for Cinder VMware backend:

.. code-block:: console

    vmware_datastore_name: "TestDatastore"

Option for Glance VMware backend:

.. code-block:: console

    vmware_vcenter_name: "TestDatacenter"
    vmware_datastore_name: "TestDatastore"


Options for Neutron NSX-V support:

.. code-block:: console

    vmware_nsxv_user: "nsx_manager_user"
    vmware_nsxv_password: "nsx_manager_password"
    vmware_nsxv_manager_uri: "https://127.0.0.1"
    vmware_nsxv_cluster_moid: "TestCluster"
    vmware_nsxv_datacenter_moid: "TestDataCeter"
    vmware_nsxv_resource_pool_id: "TestRSGroup"
    vmware_nsxv_datastore_id: "TestDataStore"
    vmware_nsxv_external_network: "TestDVSPort-Ext"
    vmware_nsxv_vdn_scope_id: "TestVDNScope"
    vmware_nsxv_dvs_id: "TestDVS"
    vmware_nsxv_backup_edge_pool: "service:compact:1:2"
    vmware_nsxv_spoofguard_enabled: "false"
    vmware_nsxv_metadata_initializer: "false"
    vmware_nsxv_edge_ha: "false"


.. note::

    If you want to set vmware_vcenter_insecure or vmware_nsxv_insecure to false,
    CA files are required.
    For VCenter related services, put VCenter CA file in the kolla custom config
    directory on kolla deployer as /etc/kolla/config/vmware_ca.


Then you should start kolla-ansible deployment normally as KVM/QEMU deployment.


Preparation for VMware environment with VMware NSX-DVS
======================================================

Before deployment, you should have a working VMware vSphere environment. Create a
cluster and a vSphere Distributed Switch with all the host in the cluster attatched
to it.

For more information, please see `Setting Up Networking with vSphere Distributed Switches<http://pubs.vmware.com/vsphere-51/index.jsp#com.vmware.vsphere.networking.doc/GUID-375B45C7-684C-4C51-BA3C-70E48DFABF04.html>`__.

Operations on Kolla deployer node for VMware NSX-DVS
====================================================

Enable VMware nova-compute plugin in  ``/etc/kolla/globals.yml``:

.. code-block:: console

    nova_compute_virt_type: "vmware"

Enable NSX-V neutron-server plugin in ``/etc/kolla/globals.yml``:

.. code-block:: console

    neutron_plugin_agent: "vmware_dvs"

If you want to set VMware datastore as Cinder backend, enable it in ``/etc/kolla/globals.yml``:

.. code-block:: console
    enable_cinder: "yes"
    cinder_backend_vmwarevc_vmdk: "yes"

If you want to set VMware datastore as Glance backend, enable it in ``/etc/kolla/globals.yml``:

.. code-block:: console

    glance_backend_vmware: "yes"

VMware options are required in ``/etc/kolla/globals.yml``, these option should be
configured correctly according to the vSphere environment you installed before.
All option for nova, cinder, glance are the same as VMware-NSX, except the following
options.

Options for Neutron NSX-DVS support:

.. code-block:: console.

    vmware_dvs_host_ip: "192.168.1.1"
    vmware_dvs_host_port: "443"
    vmware_dvs_host_username: "admin"
    vmware_dvs_host_password: "password"
    vmware_dvs_dvs_name: "VDS-1"
    vmware_dvs_dhcp_override_mac: ""

Then you should start kolla-ansible deployment normally as KVM/QEMU deployment.

For more information on OpenStack vSphere, see
`VMware vSphere
<https://docs.openstack.org/ocata/config-reference/compute/hypervisor-vmware.html>`__,
`VMware-NSX package<https://github.com/openstack/vmware-nsx>`__.
