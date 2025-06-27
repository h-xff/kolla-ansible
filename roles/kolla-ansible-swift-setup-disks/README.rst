Prepare XFS disk for Swift service.

**Role Variables**

.. zuul:rolevar:: kolla_ansible_swift_setup_disks_file_path
   Path to allocated file used as Swift data storage.

.. zuul:rolevar:: kolla_ansible_swift_setup_disks_file_size
   Disk image size (default: 10G).