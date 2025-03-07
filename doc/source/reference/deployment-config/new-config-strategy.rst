.. _new-config-strategy:

=====================================
New Configuration Management Strategy
=====================================

To enhance operator experience and provide better traceability for deployments, a new configuration management strategy has been introduced. This strategy allows for saving, listing, and reusing specific deployment configurations.

The core idea is to treat a deployment's configuration as an immutable snapshot that can be versioned and managed. This snapshot includes the contents of ``/etc/kolla``, the inventory files used, and metadata about the environment, such as the versions of ``kolla-ansible``, ``ansible-collection-kolla`` and ``ansible``.

These snapshots are stored in a dedicated directory and can be managed via a new set of ``kolla-ansible config`` commands. This approach provides a reliable way to track configuration changes or roll back to a previous state more quickly.

Original state of generating config
-----------------------------------

Previously every time a new configuration is generated, it replaces the old configuration on the host. This can lead to potential issues with tracking changes and rolling back to previous configurations if needed. 
If a rollback is required, the operator would need to manually restore the configuration from a backup or recreate it, which can be a long and complicated process.


New state of generating config
------------------------------

Now a configuration is generated on the deployment host and archived together with its metadata. This allows for easy retrieval and restoration of previous configurations, improving the overall management of deployment settings.

A new set of commands has been introduced to facilitate the management of these configuration snapshots. Each snapshot has its own unique UUID.


Transition phase
----------------

Currently this new config is in an experimental phase. And lives side-by-side with the original configuration approach. The CLI has been altered in a way to not break any backwards compatibility. 

So if you do not want to experiment with the new configuration approach, you can continue using the old commands with no the scripts you might have or commands you remember.

If you use the following commands, you will be using the old configuration approach:

.. code-block:: console

    kolla-ansible genconfig
    kolla-ansible deploy

But if you wish to try the new configuration approach, you can use:

.. code-block:: console

    kolla-ansible config generate -m "Initial deployment"
    kolla-ansible deploy --config-id <CONFIG_ID>


Command-Line Interface
----------------------

A new command group, ``kolla-ansible config``, has been added to manage configuration snapshots.

``kolla-ansible config generate``
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
Generates a new configuration snapshot on the deployment host. It archives the contents of ``/etc/kolla`` along with metadata. An optional comment can be added to describe the configuration.

.. code-block:: console

    kolla-ansible config generate -m "Initial deployment with Neutron"

``kolla-ansible config list``
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
Lists all saved configuration snapshots, showing their ID, creation date, and comment.

.. code-block:: console

    kolla-ansible config list

``kolla-ansible config details --config-id <CONFIG_ID>``
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
Shows detailed metadata for a specific configuration snapshot, including versions of Kolla Ansible and Ansible.

.. code-block:: console

    kolla-ansible config details --config-id <CONFIG_ID>

``kolla-ansible config copy --config-id <CONFIG_ID>``
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
Copies a specific pre-generated configuration to the remote nodes.

.. code-block:: console

    kolla-ansible config copy --config-id <CONFIG_ID>

``kolla-ansible config validate``
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
Validates the configuration files for the enabled OpenStack services. This command helps to ensure that the configuration is correct before applying it. 
This command has not been altered by this change, only the command's context has been updated. Both old and new format of the command will yield the same result.

.. code-block:: console

    kolla-ansible config validate
    kolla-ansible validate-config

The following commands are not yet implemented:

*   ``kolla-ansible config export``
*   ``kolla-ansible config import``
*   ``kolla-ansible config destroy``
*   ``kolla-ansible config diff``