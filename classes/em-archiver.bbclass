# SPDX-License-Identifier: MIT
#
# Local deviations from oe-core's archiver class.
#
# The class deliberately has a name of its own: a class named "archiver" in
# this layer would only be used if meta-emos came before openembedded-core in
# BBPATH, otherwise it is silently ignored.

inherit archiver
