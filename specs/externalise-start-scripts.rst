..
 This work is licensed under a Creative Commons Attribution 3.0 Unported
 License.

 http://creativecommons.org/licenses/by/3.0/legalcode

===============================
Externalise Kolla Start Scripts
===============================

https://blueprints.launchpad.net/kolla/+spec/externalise-scripts

This spec proposes to move the scripts that are baked into the Kolla images
into a separate repository / package. This would make them potentially easier
to maintain, while making it possible for kolla-ansible to make use of non
Kolla images via bind mounts.

(Initially I proposed moving them to kolla-ansible itself, but quickly found
this would break things for a lot of dependants that use the Kolla images, but
not kolla-ansible. [1])

Problem description
===================

Currently Kolla wraps a lot of the logic needed to start services in scripts
baked into it's images. Likewise, the config files are copied in at runtime
using a helper script (`set_configs`).

This couples the images and deployment tooling quite tightly, making it
difficult for operators to substitute in their own or third party images.

Use cases
---------
* As an operator, I would like to use loci[0] images with kolla-ansible,
  however, kolla-ansible currently lacks the mechanisms to start / configure
  such images.

Proposed change
===============

This change proposes to move the various scripts (e.g. start.sh,
extend_start.sh, set_configs.py, etc.) into a new repository - `kolla-scripts`.
The repository will then be packaged and installed into the Kolla images
during build.

This means that for current consumers of Kolla images there is absolutely no
change, other than that if they want to make changes to these scripts they
should submit these to the new repository rather than directly to kolla.

Once this happens, it would then be possible to then tidy up a lot of these
scripts, i.e. they can be simplified / reduced in scope.

Security impact
---------------
None

Performance Impact
------------------
None

Implementation
==============

Assignee(s)
-----------

Primary assignee:
  pbourke

Milestones
----------

Target Milestone for completion:
  rocky

Work Items
----------

* Create a new repository under Kolla governance, that houses the scripts
  currently maintained under the 'kolla' repository. POC available at [2]

* Update the images to install this new repository so that the scripts are
  still available within the images as normal.

Testing
=======
The existing gate jobs should be sufficient to test this work, i.e. if things
continue to deploy, we have not broken anything.

Documentation Impact
====================
Documentation should be updated to reflect this change and to inform operators
how they might use this functionality.

References
==========
[0] https://github.com/openstack/loci
[1] http://lists.openstack.org/pipermail/openstack-dev/2018-April/129088.html
[2] https://github.com/brk3/kolla_scripts
