#!/usr/bin/env bash
# Builds the openSUSE Tumbleweed RPM of Quickshell in a container.
#
#   ./build-rpm.sh [-o RPMS] [-l LOGS] [-i IMAGE] SOURCES
#
# SOURCES is a git clone of Quickshell (with its tags, for the version).
# Binary and source RPMs end up in RPMS/<arch>/ (default: ./rpms).
#
# Environment: ENGINE (podman or docker, detected by default),
# RELEASE_SUFFIX (RPM release, default 0).

set -euo pipefail

tools=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
out=$PWD/rpms
logs=
image=registry.opensuse.org/opensuse/tumbleweed:latest

usage() {
	sed -n '2,10s/^# \{0,1\}//p' "${BASH_SOURCE[0]}" >&2
	exit "${1:-2}"
}

while getopts o:l:i:h opt; do
	case $opt in
		o) out=$OPTARG ;;
		l) logs=$OPTARG ;;
		i) image=$OPTARG ;;
		h) usage 0 ;;
		*) usage ;;
	esac
done
shift $((OPTIND - 1))
[[ $# == 1 ]] || usage
src=$(cd "$1" && pwd)

engine=${ENGINE:-$(command -v podman >/dev/null && echo podman || echo docker)}
release=${RELEASE_SUFFIX:-0}

# v0.3.2-11-g9b0f339 -> 0.3.2+git11.9b0f339: grows with commits and stays
# below the next version. Without a tag, start from the CMake version.
if desc=$(git -C "$src" describe --tags --long --match 'v[0-9]*' 2>/dev/null); then
	[[ $desc =~ ^v(.+)-([0-9]+)-g([0-9a-f]+)$ ]]
	version=${BASH_REMATCH[1]}+git${BASH_REMATCH[2]}.${BASH_REMATCH[3]}
else
	base=$(sed -nE 's/^project\(quickshell VERSION "([^"]+)".*/\1/p' "$src/CMakeLists.txt")
	version=$base+git$(git -C "$src" rev-list --count HEAD).$(git -C "$src" rev-parse --short HEAD)
fi
version=${version//-/.}
commit=$(git -C "$src" rev-parse HEAD)

work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
mkdir -p "$work/SOURCES" "$work/out" "$out"
git -C "$src" archive --format=tar.gz --prefix="quickshell-$version/" \
	-o "$work/SOURCES/quickshell-$version.tar.gz" HEAD
cp "$tools/quickshell.spec" "$work/"

echo "quickshell $version-$release ($commit), image $image, $engine"

log=$work/build.log
set +e
"$engine" run --rm --pull=always \
	-v "$work:/work:Z" \
	-v "$tools/container-build.sh:/container-build.sh:ro,Z" \
	-e QS_VERSION="$version" \
	-e QS_RELEASE="$release" \
	-e QS_COMMIT="$commit" \
	-e HOST_UID="$(id -u)" \
	-e HOST_GID="$(id -g)" \
	"$image" bash /container-build.sh 2>&1 | tee "$log"
status=${PIPESTATUS[0]}
set -e

if [[ -n $logs ]]; then
	mkdir -p "$logs"
	cp "$log" "$logs/"
fi
if [[ $status != 0 ]]; then
	echo "build failed ($status)" >&2
	exit "$status"
fi

cp -r "$work/out/." "$out/"
find "$out" -name '*.rpm' -printf '%P\n' | sort
