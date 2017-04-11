.. _hyperv-guide:

===============
Nova-HyperV in Kolla
===============

Overview
========
Currently, Kolla can deploy the following OpenStack services for Hyper-V:

* nova-compute
* neutron-hyperv-agent
* wsgate

It is possible to use Hyper-V as a compute node within an OpenStack Deployment.
The nova-compute service runs as openstack-compute, a 64-bit service directly
upon the Windows platform with the Hyper-V role enabled. The necessary Python
components as well as the nova-compute service are installed directly onto
the Windows platform. Windows Clustering Services are not needed for
functionality within the OpenStack infrastructure.

The wsgate is the FreeRDP-WebConnect service that is used for accessing 
virtual machines from Horizon web interface.


NOTE

HyperV services are not currnetly deployed as containers. This functionality
is in development. The current implementation installs OpenStack services
via MSIs.

Preparation for Hyper-V node
============================

Ansible communicates with Hyper-V host via WinRM protocol. An HTTPS WinRM
listener needs to be configured on the Hyper-V host, which can be easily
created with
`this PowerShell script
<https://github.com/ansible/ansible/blob/devel/examples/scripts/ConfigureRemotingForAnsible.ps1>`__.


A virtual switch has to be created with which Hyper-V virtual machines
communicate with OpenStack. To quickly enable an interface to be used as a
Virtual Interface the following PowerShell may be used:

.. code-block:: console

    PS C:\> $if = Get-NetIPAddress -IPAddress 192* | Get-NetIPInterface
    PS C:\> New-VMSwitch -NetAdapterName $if.ifAlias -Name YOUR_BRIDGE_NAME -AllowManagementOS $false

NOTE

It is very important to make sure that when you are using a Hyper-V node with only 1 NIC the
-AllowManagementOS option is set on True, otherwise you will lose connectivity to the Hyper-V node.


To prepare the Hyper-V node to be able to attach to volumes provided by cinder you must
first make sure the Windows iSCSI initiator service is running and started automatically.

.. code-block:: console

    PS C:\> Set-Service -Name MSiSCSI -StartupType Automatic
    PS C:\> Start-Service MSiSCSI



Preparation for Kolla deployer node
===================================

Hyper-V role is required, enable it in ``/etc/kolla/globals.yml``:

.. code-block:: console

    enable_hyperv: "yes"

Hyper-V options are also required in ``/etc/kolla/globals.yml``:

.. code-block:: console

    hyperv_username: <HyperV username>
    hyperv_password: <HyperV password>
    vswitch_name: <HyperV virtual switch name>
    nova_msi_url: "https://www.cloudbase.it/downloads/HyperVNovaCompute_Beta.msi" 

The virtual switch is the same one created on the HyperV setup part.
For nova_msi_url, different Nova MSI (Mitaka/Netwton/Ocata) versions can be found on
Cloudbase website.


Add the Hyper-V node in ``ansible/inventory`` file:

.. code-block:: console

    [hyperv] 
    <HyperV IP>

    [hyperv:vars] 
    ansible_user=<HyperV user>
    ansible_password=<HyperV password>
    ansible_port=5986
    ansible_connection=winrm
    ansible_winrm_server_cert_validation=ignore


Post deployment
===============

Neutron-server needs networking-hyperv driver to properly communicate with neutron-hyperv-agent.
This can be done with a custom built image or manually by installing the driver with pip inside 
neutron_server container:

.. code-block:: console

    pip install "networking-hyperv>=3.0.0,<4.0.0"

This will install Ocata release of networking-hyperv driver. For other releases, please check the
`git release page of the project
<https://github.com/openstack/networking-hyperv.git>`__.

To enable the driver, edit ``ml2.conf`` for neutron_server and neutron_openvswitch_agent and restart
the containers after:

.. code-block:: console

    [ml2]
    mechanism_drivers = openvswitch,hyperv
    extension_drivers = port_security

NOTE 

Networking-hyperv driver does currently support flat and vlan network types, and not
vxlan or gre.

HyperV also supports Open vSwitch as mechanism driver, but nova-hyperv role does not currently deploy it.
It can be installed manually on the HyperV side and will work seamlessly with the OpenStack deployment.


Verify Operations
=================

OpenStack HyperV services can be inspected and managed from PowerShell:

.. code-block:: console

    PS C:\> Get-Service nova-compute
    PS C:\> Get-Service neutron-hyperv-agent

.. code-block:: console

    PS C:\> Restart-Service nova-compute
    PS C:\> Restart-Service neutron-hyperv-agent


For more information on OpenStack HyperV, see
`Hyper-V virtualization platform
<https://docs.openstack.org/ocata/config-reference/compute/hypervisor-hyper-v.html>`__.
