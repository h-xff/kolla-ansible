.. _osprofiler-guide:

===================
OSprofiler in Kolla
===================

Overview
========
OSProfiler provides a tiny but powerful library that is used by most
(soon to be all) OpenStack projects and their python clients.
It provides functionality to generate 1 trace per request, that goes
through all involved services. This trace can then be extracted and used
to build a tree of calls which can be quite handy for a variety of reasons
(for example in isolating cross-project performance issues).

Configuration on Kolla deployment
---------------------------------

Enable OSprofiler and Metering services in ``/etc/kolla/globals.yml``

.. code-block:: console

    enable_osprofiler: "yes"
    enable_ceilometer: "yes"
    enable_aodh: "yes"
    enable_panko: "yes"
    enable_mongodb: "yes"

Verify operation
----------------

Retrieve ``osprofiler_secret`` key present at ``/etc/kolla/passwords.yml``.

Profiler UUIDs can be created executing any OpenStack command with ``--profile``
option.
In example to get the OSprofiler trace UUID for ``openstack server create``.

.. code-block:: console

    $ openstack --os-profile <OSPROFILER_SECRET> \
      server create \
      --image cirros \
      --flavor m1.tiny \
      --key-name mykey \
      --nic net-id=${NETWORK_ID} \
      demo


The previous command will output the command to retrieve OSprofiler trace.

.. code-block:: console

    $ osprofiler trace show --html <TRACE_ID>

##TBD when panko is fixed in ceilometer

For more information about how OSprofiler works, see
`OSProfiler – Cross-project profiling library
<https://docs.openstack.org/developer/osprofiler/>`__.
