# SPDX-License-Identifier: MIT
#
# Local deviations from oe-core's archiver class.
#
# The class deliberately has a name of its own: a class named "archiver" in
# this layer would only be used if meta-emos came before openembedded-core in
# BBPATH, otherwise it is silently ignored.
#
# Variables:
#   EM_ARCHIVER_EXCLUDE - Patterns passed to tar --exclude when creating the
#                         patched source archive. Besides oe-core's defaults
#                         it excludes .git: depending on how the fetcher
#                         unpacked a git source, .git is either a shared clone
#                         pointing to DL_DIR on the build host or a complete
#                         shallow repository.

inherit archiver

EM_ARCHIVER_EXCLUDE ?= "temp patches .pc .git"

# create_tarball() from oe-core's archiver class with configurable excludes.
# oe-core's function cannot be overridden: python functions share one global
# namespace.
def em_archiver_create_tarball(d, srcdir, suffix, ar_outdir):
    import subprocess

    # Make sure we are only creating a single tarball for gcc sources
    if (d.getVar('SRC_URI') == ""):
        return

    # For the kernel archive, srcdir may just be a link to the
    # work-shared location. Use os.path.realpath to make sure
    # that we archive the actual directory and not just the link.
    srcdir = os.path.realpath(srcdir)

    compression_method = d.getVarFlag('ARCHIVER_MODE', 'compression')
    if compression_method == "xz":
        compression_cmd = "xz %s" % d.getVar('XZ_DEFAULTS')
    elif compression_method == "gz":
        compression_cmd = "gzip"
    elif compression_method == "bz2":
        compression_cmd = "bzip2"
    else:
        bb.fatal("Unsupported compression_method: %s" % compression_method)

    bb.utils.mkdirhier(ar_outdir)
    if suffix:
        filename = '%s-%s.tar.%s' % (d.getVar('PF'), suffix, compression_method)
    else:
        filename = '%s.tar.%s' % (d.getVar('PF'), compression_method)
    tarname = os.path.join(ar_outdir, filename)

    bb.note('Creating %s' % tarname)
    dirname = os.path.dirname(srcdir)
    basename = os.path.basename(srcdir)
    exclude = " ".join("--exclude='%s'" % p for p in (d.getVar('EM_ARCHIVER_EXCLUDE') or "").split())
    tar_cmd = "tar %s -cf - %s | %s > %s" % (exclude, basename, compression_cmd, tarname)
    subprocess.check_call(tar_cmd, cwd=dirname, shell=True)

# do_ar_patched() from oe-core's archiver class, using em_archiver_create_tarball().
# Positive condition instead of an early return: prepends and appends of other
# classes are concatenated with this function into a single one.
python do_ar_patched() {
    if d.getVarFlag('ARCHIVER_MODE', 'src') == 'patched':
        # Get the ARCHIVER_OUTDIR before we reset the WORKDIR
        ar_outdir = d.getVar('ARCHIVER_OUTDIR')
        if not is_work_shared(d):
            ar_workdir = d.getVar('ARCHIVER_WORKDIR')
            d.setVar('WORKDIR', ar_workdir)
        bb.note('Archiving the patched source...')
        em_archiver_create_tarball(d, d.getVar('S'), 'patched', ar_outdir)
}
