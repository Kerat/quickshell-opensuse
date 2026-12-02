#!/usr/bin/env bash
# Run inside the Tumbleweed container by build-rpm.sh: installs the spec's
# dependencies, then builds the RPMs into /work/out.

set -euo pipefail

defines=(
	--define "qs_version $QS_VERSION"
	--define "qs_release $QS_RELEASE"
	--define "qs_commit $QS_COMMIT"
)

# While Tumbleweed publishes a snapshot, its repomd.xml can announce files
# that are not there yet ("File ... not found on medium"): retry for about
# ten minutes.
retry() {
	local i
	for i in 1 2 3 4 5 6; do
		"$@" && return
		echo "attempt $i failed, retrying: $*" >&2
		sleep $((i * 30))
	done
	"$@"
}

# Only oss and update. cdn.opensuse.org redirects most files to a regional
# mirror and caches that redirect for hours, so a mirror lagging behind the
# snapshot keeps failing; downloadcontent.opensuse.org is the origin and
# serves the files itself, so fall back to it.
use_repos() {
	zypper -n removerepo oss update >/dev/null 2>&1 || :
	zypper -n addrepo "http://$1/tumbleweed/repo/oss/" oss
	zypper -n addrepo "http://$1/update/tumbleweed/" update
	zypper -n --gpg-auto-import-keys refresh --force
}
zypper -n removerepo --all
use_repos cdn.opensuse.org || retry use_repos downloadcontent.opensuse.org
# The image can come from a newer snapshot than the published repository
# (libsystemd0 newer than the systemd-devel it needs): align it first.
retry zypper -n dist-upgrade --no-recommends
retry zypper -n install --no-recommends rpm-build
# "cmake >= 3.20" becomes "cmake>=3.20", the form zypper understands. Kept in
# a variable first so that a spec error stops the script.
buildrequires=$(rpmspec -q --buildrequires "${defines[@]}" /work/quickshell.spec)
mapfile -t deps < <(tr -d ' ' <<<"$buildrequires")
retry zypper -n install --no-recommends "${deps[@]}"

rpm -q libQt6Core6 libQt6Quick6 libQt6WaylandClient6

rpmbuild -ba "${defines[@]}" \
	--define "_topdir /tmp/rpmbuild" \
	--define "_sourcedir /work/SOURCES" \
	--define "_rpmdir /work/out" \
	--define "_srcrpmdir /work/out/src" \
	/work/quickshell.spec

# The package must pin the exact Qt version (see qs_requires_eq in the spec).
rpm -qp --requires /work/out/x86_64/quickshell-[0-9]*.rpm | grep -E '^libQt6Quick6 = [0-9]'
chown -R "$HOST_UID:$HOST_GID" /work/out
