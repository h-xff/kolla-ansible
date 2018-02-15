..
 This work is licensed under a Creative Commons Attribution 3.0 Unported
 License.

 http://creativecommons.org/licenses/by/3.0/legalcode

..
 This template should be in ReSTructured text. The filename in the git
 repository should match the launchpad URL, for example a URL of
 https://blueprints.launchpad.net/kolla/+spec/awesome-thing should be named
 awesome-thing.rst . Please do not delete any of the sections in this
 template. If you have nothing to say for a whole section, just write: None
 For help with syntax, see http://www.sphinx-doc.org/en/stable/rest.html
 To test out your formatting, see http://www.tele3.cz/jbar/rest/rest.html

=================================
Moving to ceph-ansible for Kolla
=================================

Include the URL of your launchpad blueprint:

https://blueprints.launchpad.net/kolla/+spec/example

It has been discussed within the Kolla community that we should look at moving
from our own orchestration and containers for Ceph to those provided by the
'ceph-ansible' project. This spec proposes how this should happen.

Problem description
===================

Ceph is a complex project that exists outside of OpenStack. As new versions of
Ceph are released, the Kolla community have had to spend time and resources
ensuring that our implementation is up to date, upgrade works correctly, etc,
in addition to the multiple OpenStack services we support. Meanwhile, there are
other existing projects that work just on Ceph, and can potentially do this
much better. ceph-ansible is one such project that is part of the official Ceph
project namespace[0]. This gives us a reasonable degree of certainty that it
can provide a more complete and well maintained implementation of Ceph than
Kolla can provide on it's own.

Security impact
---------------
From a high level this should not have any security impact. It is possible
security would be even improved over what we have now, due to the active
community maintaining the ceph-ansible project[1].

Performance Impact
------------------
We see no potential performance impact. The time for deploying ceph-ansible may
end up being slightly longer or shorter when compared to Kolla's Ceph, but the
difference should not be big.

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

1. Mark the current implementation of Ceph in Kolla as deprecated in the Queens
   cycle. The ceph-ansible implementation should be ready for the release of
   Rocky.

2. Provide concise documentation on how a Kolla operator should go about
   deploying ceph-ansible in a way that's consistent with Kolla best practices.

3. Ensure we have a sensible and easy to follow upgrade path for those
   currently running Kolla's implementation of Ceph in production.

4. The current Kolla gates for Ceph will need to be updated.

Testing
=======
See work item number 4 above.

Documentation Impact
====================
See work item number 2 above.

References
==========
[0] http://docs.ceph.com/ceph-ansible/master/
[1] https://github.com/ceph/ceph-ansible/graphs/contributors
