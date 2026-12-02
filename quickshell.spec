# Quickshell package for openSUSE Tumbleweed, built by build-rpm.sh.
# Version, release and commit are passed with --define by the script.

%{!?qs_version: %global qs_version 0}
%{!?qs_release: %global qs_release 0}
%{!?qs_commit: %global qs_commit unknown}

# Quickshell wants symbols in the binary for its crash reports: only debug
# info is removed in %%install, and automatic stripping is disabled.
%global debug_package %{nil}
%global __os_install_post %{nil}
%global __builder ninja

Name:           quickshell
Version:        %{qs_version}
Release:        %{qs_release}
Summary:        Toolkit for building desktop shells with QtQuick
License:        LGPL-3.0-only AND GPL-3.0-only
URL:            https://quickshell.org
Source0:        %{name}-%{version}.tar.gz

BuildRequires:  binutils
BuildRequires:  cmake >= 3.20
BuildRequires:  gcc-c++
BuildRequires:  ninja
BuildRequires:  pkgconfig
BuildRequires:  spirv-tools
BuildRequires:  cli11-devel
BuildRequires:  cmake(Qt6Core)
BuildRequires:  cmake(Qt6DBus)
BuildRequires:  cmake(Qt6Gui)
BuildRequires:  cmake(Qt6Network)
BuildRequires:  cmake(Qt6Qml)
BuildRequires:  cmake(Qt6Quick)
BuildRequires:  cmake(Qt6QuickControls2)
BuildRequires:  cmake(Qt6QuickPrivate)
BuildRequires:  cmake(Qt6ShaderTools)
BuildRequires:  cmake(Qt6WaylandClient)
BuildRequires:  cmake(Qt6WaylandClientPrivate)
BuildRequires:  cmake(Qt6Widgets)
BuildRequires:  vulkan-headers
BuildRequires:  cpptrace-devel
BuildRequires:  pkgconfig(egl)
BuildRequires:  pkgconfig(gbm)
BuildRequires:  pkgconfig(glib-2.0)
BuildRequires:  pkgconfig(gobject-2.0)
BuildRequires:  pkgconfig(jemalloc)
BuildRequires:  pkgconfig(libdrm)
BuildRequires:  pkgconfig(libpipewire-0.3)
BuildRequires:  pkgconfig(pam)
BuildRequires:  pkgconfig(polkit-agent-1)
BuildRequires:  pkgconfig(polkit-gobject-1)
BuildRequires:  pkgconfig(wayland-client)
BuildRequires:  pkgconfig(wayland-protocols) >= 1.41
BuildRequires:  pkgconfig(wayland-scanner)
BuildRequires:  pkgconfig(xcb)

# Quickshell uses Qt private API: it must run with the exact Qt version it
# was built against. Tumbleweed's rpm no longer has %%requires_eq, so this is
# the same thing: "Requires: <pkg> = <installed version>", or nothing while
# the package is not installed yet (rpmspec --buildrequires).
%define qs_requires_eq() %(LC_ALL=C rpm -q --qf 'Requires: %%{NAME} = %%{VERSION}' %1 2>/dev/null | grep '^Requires:' || :)
%qs_requires_eq libQt6Core6
%qs_requires_eq libQt6Gui6
%qs_requires_eq libQt6Qml6
%qs_requires_eq libQt6Quick6
%qs_requires_eq libQt6WaylandClient6
Requires:       qt6-declarative-imports
Requires:       qt6-wayland
Recommends:     libQt6Svg6
Recommends:     qt6-imageformats

%description
Quickshell is a toolkit for building status bars, widgets, lockscreens and
other desktop components using QtQuick, for Wayland and X11.

Built from commit %{qs_commit}.

%prep
%autosetup -p1

%build
%cmake \
    -DCMAKE_BUILD_TYPE=RelWithDebInfo \
    -DDISTRIBUTOR="GitHub (Kerat/quickshell-opensuse)" \
    -DGIT_REVISION=%{qs_commit} \
    -DINSTALL_QML_PREFIX=%{_lib}/qt6/qml
%cmake_build

%install
%cmake_install
strip --strip-debug %{buildroot}%{_bindir}/quickshell

%files
%license LICENSE LICENSE-GPL
%doc README.md BUILD.md changelog
%{_bindir}/quickshell
%{_bindir}/qs
%{_datadir}/applications/org.quickshell.desktop
%{_datadir}/icons/hicolor/scalable/apps/org.quickshell.svg
# qmldir and qmltypes, for qmlls
%{_libdir}/qt6/qml/Quickshell/

%changelog
