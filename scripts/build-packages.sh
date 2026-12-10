#!/usr/bin/env bash
# Build universal release artifacts: noarch RPM, all DEB, source tarball, and SHA256SUMS.
# MIT License — kirin9000c-linux-audio
set -euo pipefail

REPO_DIR="$(cd "$(dirname "$0")/.." && pwd)"
VERSION="$(awk '/^Version:/ {print $2; exit}' "$REPO_DIR/packaging/kirin9000c-linux-audio.spec")"
PKG_NAME="kirin9000c-linux-audio"

WORK="$(mktemp -d /tmp/kirin9000c-audio-pkg.XXXXXX)"
trap "rm -rf \"$WORK\"" EXIT

mkdir -p "$REPO_DIR/dist"
rm -f "$REPO_DIR"/dist/${PKG_NAME}* "$REPO_DIR/dist/SHA256SUMS"

# 1. Source tarball
STAGE="$WORK/${PKG_NAME}-${VERSION}"
mkdir -p "$STAGE"
cp -a "$REPO_DIR"/{LICENSE,README.md,config,scripts,packaging} "$STAGE/"
tar -C "$WORK" -czf "$REPO_DIR/dist/${PKG_NAME}-${VERSION}.tar.gz" "${PKG_NAME}-${VERSION}"

# 2. Universal noarch RPM (Fedora / openSUSE / RHEL / Mageia)
if command -v rpmbuild >/dev/null 2>&1; then
    mkdir -p "$WORK/rpm"/{BUILD,RPMS,SOURCES,SPECS,SRPMS}
    cp "$REPO_DIR/dist/${PKG_NAME}-${VERSION}.tar.gz" "$WORK/rpm/SOURCES/"
    cp "$REPO_DIR/packaging/${PKG_NAME}.spec" "$WORK/rpm/SPECS/"
    DIST_DEFINE="${RPM_DIST:-%{nil}}"
    rpmbuild --define "_topdir $WORK/rpm" --define "dist $DIST_DEFINE" -bb "$WORK/rpm/SPECS/${PKG_NAME}.spec"
    cp -a "$WORK"/rpm/RPMS/noarch/${PKG_NAME}-*.rpm "$REPO_DIR/dist/"
else
    echo "[SKIP] rpmbuild 未安装，跳过 RPM 构建"
fi

# 3. Universal _all.deb (Debian / Ubuntu / Armbian / Deepin)
if command -v dpkg-deb >/dev/null 2>&1; then
    DEB_ROOT="$WORK/deb"
    mkdir -p "$DEB_ROOT/DEBIAN"
    for base in /usr/share/alsa-card-profile/mixer /usr/share/pulseaudio/alsa-mixer; do
        install -Dm644 "$REPO_DIR/config/mixer/profile-sets/kirin9000c-huawei.conf" \
            "$DEB_ROOT${base}/profile-sets/kirin9000c-huawei.conf"
        for p in "$REPO_DIR"/config/mixer/paths/kirin9000c-*.conf; do
            install -Dm644 "$p" "$DEB_ROOT${base}/paths/$(basename "$p")"
        done
    done
    install -Dm644 "$REPO_DIR/config/udev/91-kirin9000c-audio.rules" \
        "$DEB_ROOT/usr/lib/udev/rules.d/91-kirin9000c-audio.rules"
    install -Dm755 "$REPO_DIR/scripts/verify.sh" "$DEB_ROOT/usr/bin/kirin9000c-audio-verify"
    install -Dm644 "$REPO_DIR/README.md" "$DEB_ROOT/usr/share/doc/${PKG_NAME}/README.md"
    install -Dm644 "$REPO_DIR/LICENSE" "$DEB_ROOT/usr/share/doc/${PKG_NAME}/copyright"

    cat > "$DEB_ROOT/DEBIAN/control" <<EOF
Package: ${PKG_NAME}
Version: ${VERSION}-1
Section: sound
Priority: optional
Architecture: all
Maintainer: kirin9000c-linux-audio contributors
Description: Native PipeWire (ACP) & PulseAudio ALSA audio routing for Huawei Kirin 9000C
 Distro-agnostic ALSA Card Profile and udev rules for Huawei Kirin 9000C
 (analog-less-machine-card / asp-codec-codecless / hwcxext_codec).
 Fixes frozen ASP audio DMA (hw_ptr=0) and enables automatic jack switching
 across Front/Rear Headphones, Speaker, HDMI, DisplayPort, and microphones.
EOF

    cat > "$DEB_ROOT/DEBIAN/postinst" <<'EOF'
#!/bin/sh
set -e
if command -v udevadm >/dev/null 2>&1 && [ -r /proc/sys/kernel/random/boot_id ]; then
    udevadm control --reload-rules >/dev/null 2>&1 || true
    udevadm trigger --subsystem-match=sound --action=change >/dev/null 2>&1 || true
fi
EOF
    cat > "$DEB_ROOT/DEBIAN/postrm" <<'EOF'
#!/bin/sh
set -e
if command -v udevadm >/dev/null 2>&1 && [ -r /proc/sys/kernel/random/boot_id ]; then
    udevadm control --reload-rules >/dev/null 2>&1 || true
    udevadm trigger --subsystem-match=sound --action=change >/dev/null 2>&1 || true
fi
EOF
    chmod 755 "$DEB_ROOT/DEBIAN/postinst" "$DEB_ROOT/DEBIAN/postrm"
    dpkg-deb --build --root-owner-group "$DEB_ROOT" "$REPO_DIR/dist/${PKG_NAME}_${VERSION}-1_all.deb"
else
    echo "[SKIP] dpkg-deb 未安装，跳过 DEB 构建"
fi

# 4. SHA256SUMS
(
    cd "$REPO_DIR/dist"
    sha256sum ${PKG_NAME}* > SHA256SUMS
)
echo ""
echo "全部产物构建完成："
ls -lh "$REPO_DIR/dist/"
echo ""
cat "$REPO_DIR/dist/SHA256SUMS"
