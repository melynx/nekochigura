# Copyright 2026 Gentoo Authors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit desktop optfeature unpacker xdg

# Build ID that upstream pairs with each version. Read both from
# https://antigravity-hub-auto-updater-974169037036.us-central1.run.app/manifest/latest-x64-linux.yml
EXECUTION_ID="6194469217894400"

MY_PN="${PN#google-}"
MY_PN="${MY_PN%-bin}"

DESCRIPTION="Google Antigravity 2.0, a desktop platform for working with agents"
HOMEPAGE="https://antigravity.google/"
SRC_URI="https://storage.googleapis.com/antigravity-public/antigravity-hub/${PV}-${EXECUTION_ID}/linux-x64/Antigravity.deb -> ${P}_amd64.deb"
S="${WORKDIR}"

LICENSE="all-rights-reserved"
SLOT="0"
KEYWORDS="~amd64"
REQUIRED_USE="elibc_glibc"
RESTRICT="bindist mirror strip"

BDEPEND="$(unpacker_src_uri_depends)"

RDEPEND="
	app-accessibility/at-spi2-core:2
	app-crypt/libsecret
	dev-libs/expat
	dev-libs/glib:2
	dev-libs/nspr
	dev-libs/nss
	media-libs/alsa-lib
	media-libs/libglvnd
	media-libs/mesa[gbm(+)]
	net-print/cups
	sys-apps/dbus
	sys-apps/util-linux
	virtual/udev
	x11-libs/cairo
	x11-libs/gtk+:3
	x11-libs/libX11
	x11-libs/libXScrnSaver
	x11-libs/libXcomposite
	x11-libs/libXdamage
	x11-libs/libXext
	x11-libs/libXfixes
	x11-libs/libXrandr
	x11-libs/libXtst
	x11-libs/libdrm
	x11-libs/libnotify
	x11-libs/libxcb
	x11-libs/libxkbcommon
	x11-libs/pango
	x11-misc/xdg-utils
"

QA_PREBUILT="opt/${MY_PN}/*"

src_prepare() {
	default

	# electron-updater reads resources/package-type to pick its Linux
	# backend. With "deb" it would download debs and try to install them
	# with dpkg; without the file it falls back to the AppImage updater,
	# which stays inactive unless $APPIMAGE is set. The AppArmor profile
	# only serves the deb's Ubuntu postinst.
	rm opt/Antigravity/resources/{package-type,apparmor-profile} || die
}

src_install() {
	# Relocated from /opt/Antigravity: nothing in the app references that
	# path, and the deb's postinst (alternatives, AppArmor, sandbox chmod)
	# does not apply here.
	dodir /opt
	cp -a opt/Antigravity "${ED}"/opt/${MY_PN} || die
	fowners -R root:root /opt/${MY_PN}

	# The deb ships chrome-sandbox 0755 and makes it setuid only when user
	# namespaces are unavailable. Keep it 0755: the fleet kernels allow
	# unprivileged user namespaces.
	fperms 0755 /opt/${MY_PN}/chrome-sandbox

	# Since 2.42.0 upstream names the executable, desktop file and icon
	# antigravity-app. Keep the command name antigravity.
	dosym -r /opt/${MY_PN}/${MY_PN}-app /usr/bin/${MY_PN}

	sed -i -e "s|^Exec=/opt/Antigravity/${MY_PN}-app|Exec=${MY_PN}|" \
		usr/share/applications/${MY_PN}-app.desktop || die
	domenu usr/share/applications/${MY_PN}-app.desktop
	newicon -s 512 usr/share/icons/hicolor/512x512/apps/${MY_PN}-app.png ${MY_PN}-app.png
}

pkg_postinst() {
	xdg_pkg_postinst

	optfeature "agent version control" dev-vcs/git
	optfeature "fast code search by agents" sys-apps/ripgrep
	optfeature "Connect to SSH Host" virtual/openssh

	elog "The Chromium sandbox needs unprivileged user namespaces"
	elog "(CONFIG_USER_NS=y, not restricted by sysctl); no setuid"
	elog "chrome-sandbox is installed. The in-app updater is inert here:"
	elog "updates arrive by bumping this ebuild."
}
