=====================
Fast-Forward-Upgrade
=====================

https://blueprints.launchpad.net/kolla-ansible/+spec/fast-forward-upgrades-support

Fast-Forward-Upgrade is the upgrade that move an environment from
release R to R+X in a single step, where X is strictly greater than
1 and for Fast-Forward-Upgrade is typically 3. This spec outline how
such upgrade can be orchestrated by Kolla-ansible[1].

Ex1. Between Newton and Queens OpenStack releases.
Ex2. Between Newton and Stein OpenStack releases.

Problem description
===================

OpenStack upgrade persieved by operators as problematic [2]. Whilst
Kolla-ansible upgrades have been improved greatly over recent cycles but many
operators are still shy to upgrade with each new release.

This often leads to a situation where environments remain on the release
used when first deployed. Eventually this release will come to the end of
its supported life (EOL), forcing operators to upgrade to the next supported
release. There can also be restrictions imposed on an environment that simply
do not allow upgrades to be performed ahead of the EOL of a given release,
forcing operators to again wait until the release hits EOL.

While it is possible to then linearly upgrade to a supported release with the
cadence of upstream releases, downstream distributions providing long-term
support (LTS) releases may not be able to provide the same path once the
initially installed release reaches EOL. Operators in such a situation may
also want to avoid running multiple lengthy linear upgrades to reach their
desired release.

Use Cases
---------
TODO

Proposed change
===============

Overview
--------

Allow upgrade without starting containers, run db syncs only.
Option to operators to choose upgrade type user per service.

So kolla-ansible support for fast-forward upgrades will first target `O` to `O+3`
upgrade i.e between Ocata and Rocky releases.

.. code-block:: bash

     Ocata     Pike      Queens     Rocky
    +-----+   +-----+   +-----+    +-----+
    |     |   | O+1 |   | O+2 |    |     |
    |  O  | ---------------------> | O+3 |
    |     |   |     |   |     |    |     |
    +-----+   +-----+   +-----+    +-----+


FFU Flow
--------

Existing Kolla Containers
-------------------------

With this feature, an operator may be able to stop service container without
stopping all services in a host.

This change is the starting point to start fast-forward upgrades support.
In next changes new flags will be introducced to disable stop dataplane
services during upgrades.

TODO: More contents to be added as background information of FFU w.r.t Kolla

Running Fast-Farward-Upgrade
----------------------------

TODO

Configuration
-------------

TODO

Limitations
-----------

TODO

Security Impact
---------------

N/A

End User Impact
---------------

   As it would be an offline upgrade so control plane would be down for the
   duration of upgrade.
   Data plane and workload would be remain active during upgrade.

Performance Impact
------------------

N/A

Other Deployment Impact
-----------------------

N/A

Alternatives
------------

   Operator can do normal upgrade going through each releases.

Implementation
==============

TODO

Assignee(s)
-----------

Primary assignees:

  Eduardo Gonzalez
  Surya Prakash Singh

Other contributors:
  ->

Milestones
----------

Target Milestone for completion: Stein 1

Work Items
----------

  Introduce fast_forward_upgrade_playbooks.yaml in RoleConfig
  Introduce fast_forward_upgrade_task in each service template

Testing
=======

TODO

Documentation Impact
====================

A new documentation reference page should be created for "Fast-Forward-Upgrade in Kolla".
This page will document how to enable or disable Fast-Forward-Upgrade.

References
==========

.. [1] https://wiki.openstack.org/wiki/Fast_forward_upgrades
.. [2] https://etherpad.openstack.org/p/BOS-forum-skip-level-upgrading
.. [3]
