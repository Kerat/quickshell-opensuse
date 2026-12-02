#!/usr/bin/env bash
# Run inside the Tumbleweed container by build-rpm.sh: installs the spec's
# dependencies, then builds the RPMs into /work/out.

set -euo pipefail

defines=(
	--define "qs_version $QS_VERSION"
	--define "qs_release $QS_RELEASE"
	--define "qs_commit $QS_COMMIT"
)

# Mirrors picked by download.opensuse.org can lag behind the metadata they
# announce ("File ... not found on medium"): retry a few times.
retry() {
	local i
	for i in 1 2 3 4; do
		"$@" && return
		echo "attempt $i failed, retrying: $*" >&2
		sleep $((i * 30))
	done
	"$@"
}

# Only oss and update, through the openSUSE CDN rather than random mirrors.
zypper -n removerepo --all
zypper -n addrepo http://cdn.opensuse.org/tumbleweed/repo/oss/ oss
zypper -n addrepo http://cdn.opensuse.org/update/tumbleweed/ update
retry zypper -n --gpg-auto-import-keys refresh --force
retry zypper -n install --no-recommends rpm-build
# "cmake >= 3.20" becomes "cmake>=3.20", the form zypper understands.
mapfile -t deps < <(rpmspec -q --buildrequires "${defines[@]}" /work/quickshell.spec | tr -d ' ')
retry zypper -n install --no-recommends "${deps[@]}"

rpm -q libQt6Core6 libQt6Quick6 libQt6WaylandClient6

rpmbuild -ba "${defines[@]}" \
	--define "_topdir /tmp/rpmbuild" \
	--define "_sourcedir /work/SOURCES" \
	--define "_rpmdir /work/out" \
	--define "_srcrpmdir /work/out/src" \
	/work/quickshell.spec

rpm -qp --requires /work/out/*/quickshell-[0-9]*.rpm | grep -i qt6
chown -R "$HOST_UID:$HOST_GID" /work/out
