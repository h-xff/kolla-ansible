.. _resource-constraints:

==============================
Resource-Constraints  in Kolla
==============================

Overview
~~~~~~~~
Now you can even restrict the resoure usage of deployed containers.
For now resource constraints can be applied only to Nova.

Pre-deployment Configuration
~~~~~~~~~~~~~~~~~~~~~~~~~~~~

If kolla/ubuntu-source-nova-libvirt:queens is the name of container.

Then go to Dimensions options section in ``/etc/kolla/globals.yml``:

.. code-block:: yaml

   nova_libvirt_dimensions:
    cpuset_cpus: "0"

.. end

In the similar fashion you can apply constraints to the respective container
the syntax used will be as follows

.. code-block:: yaml

 <container_name>_dimensions:
    blkio_weight:
    cpu_period:
    cpu_quota:
    cpu_shares:
    cpuset_cpus:
    cpuset_mems:
    mem_limit:
    mem_reservation:
    memswap_limit:
    kernel_memory:

.. end

Reference Docs
~~~~~~~~~~~~~~

`Limit a Container's Resources <https://docs.docker.com/config/containers/resource_constraints/>`_

The options are

.. code-block:: console

    cpu_period
    cpu_quota
    cpu_shares
    cpuset_cpus
    cpuset_mems
    mem_limit
    mem_reservation
    memswap_limit
    kernel_memory
    blkio_weight

.. end

Deployment
~~~~~~~~~~
Run the deploy as usual:

.. code-block:: console

  $ kolla-ansible deploy

.. end
