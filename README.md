# Quickshell for openSUSE Tumbleweed

This repository builds [Quickshell](https://quickshell.org) as an RPM for
openSUSE Tumbleweed and publishes it as a zypper repository on GitHub Pages.
It does not contain Quickshell's sources: the workflow fetches them from
[quickshell-mirror/quickshell](https://github.com/quickshell-mirror/quickshell).

## Installation

```sh
sudo zypper ar -f https://kerat.github.io/quickshell-opensuse/quickshell.repo
sudo zypper in quickshell
```

Quickshell uses Qt private API: the package requires the exact Qt version it
was built against. The workflow rebuilds it every day as soon as Tumbleweed
changes its Qt version.

## How it works

- `quickshell.spec`: the RPM spec.
- `build-rpm.sh`: builds the RPM in a Tumbleweed container (podman or
  docker) from a Quickshell clone; `container-build.sh` is the part run
  inside the container.
- `.github/workflows/opensuse-rpm.yml`: runs every day and rebuilds the RPM
  only if upstream master has a new commit or Tumbleweed has a new Qt version,
  then publishes the repository on GitHub Pages. To rebuild after changing
  the spec or the scripts, run it manually with "force".

Local build:

```sh
git clone https://github.com/quickshell-mirror/quickshell.git src
./build-rpm.sh -o rpms src
```

## GitHub settings

- Settings > Pages > Source: **GitHub Actions**.
- Optional variables: `SOURCE_REPO`, `SOURCE_REF` (upstream repository and
  branch).
- Optional secrets to sign the repository: `REPO_GPG_PRIVATE_KEY`,
  `REPO_GPG_PASSPHRASE`.
