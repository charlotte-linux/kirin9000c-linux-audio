#!/usr/bin/env bash
# Universal Linux installer for kirin9000c-linux-audio (PipeWire ACP + PulseAudio + udev).
# MIT License — kirin9000c-linux-audio
set -euo pipefail

if [ "$(id -u)" -ne 0 ]; then
    echo "请使用 root 或 sudo 运行: sudo $0 [--target /] [--all]" >&2
    exit 1
fi

REPO_DIR="$(cd "$(dirname "$0")/.." && pwd)"
TARGET="/"
INSTALL_ALL=0

while [ $# -gt 0 ]; do
    case "$1" in
        --target) TARGET="$2"; shift 2 ;;
        --all) INSTALL_ALL=1; shift ;;
        -h|--help)
            cat <<EOF
用法: sudo $0 [--target <root>] [--all]
  --target <root>  目标系统根目录（默认: /；跨分区安装时可指定如 /mnt）
  --all            同时安装到 PipeWire (alsa-card-profile) 与 PulseAudio 目录
EOF
            exit 0
            ;;
        *) echo "未知参数: $1" >&2; exit 1 ;;
    esac
done
TARGET="${TARGET%/}"

install_mixer_dir() {
    local base="$1"
    install -Dm644 "$REPO_DIR/config/mixer/profile-sets/kirin9000c-huawei.conf" \
        "${TARGET}${base}/profile-sets/kirin9000c-huawei.conf"
    local p
    for p in "$REPO_DIR"/config/mixer/paths/kirin9000c-*.conf; do
        install -Dm644 "$p" "${TARGET}${base}/paths/$(basename "$p")"
    done
}

INSTALLED=0
if [ "$INSTALL_ALL" -eq 1 ] || [ -d "${TARGET}/usr/share/alsa-card-profile/mixer" ]; then
    echo "[+] 安装 PipeWire ALSA Card Profile 配置 -> ${TARGET}/usr/share/alsa-card-profile/mixer"
    install_mixer_dir "/usr/share/alsa-card-profile/mixer"
    INSTALLED=1
fi

if [ "$INSTALL_ALL" -eq 1 ] || [ -d "${TARGET}/usr/share/pulseaudio/alsa-mixer" ]; then
    echo "[+] 安装 PulseAudio ALSA Mixer 配置 -> ${TARGET}/usr/share/pulseaudio/alsa-mixer"
    install_mixer_dir "/usr/share/pulseaudio/alsa-mixer"
    INSTALLED=1
fi

if [ "$INSTALLED" -eq 0 ]; then
    echo "[+] 未检测到已安装的 mixer 目录，默认安装到 PipeWire 与 PulseAudio 标准路径..."
    install_mixer_dir "/usr/share/alsa-card-profile/mixer"
    install_mixer_dir "/usr/share/pulseaudio/alsa-mixer"
fi

UDEV_DIR="/usr/lib/udev/rules.d"
[ -d "${TARGET}/usr/lib/udev/rules.d" ] || UDEV_DIR="/etc/udev/rules.d"
echo "[+] 安装 udev 声卡识别规则 -> ${TARGET}${UDEV_DIR}/91-kirin9000c-audio.rules"
install -Dm644 "$REPO_DIR/config/udev/91-kirin9000c-audio.rules" \
    "${TARGET}${UDEV_DIR}/91-kirin9000c-audio.rules"

echo "[+] 安装自检脚本 -> ${TARGET}/usr/bin/kirin9000c-audio-verify"
install -Dm755 "$REPO_DIR/scripts/verify.sh" "${TARGET}/usr/bin/kirin9000c-audio-verify"

if [ -z "$TARGET" ] && command -v udevadm >/dev/null 2>&1 && [ -r /proc/sys/kernel/random/boot_id ]; then
    echo "[+] 重新加载 udev 规则并触发声卡事件..."
    udevadm control --reload-rules 2>/dev/null || true
    udevadm trigger --subsystem-match=sound --action=change 2>/dev/null || true
    echo "提示: 请执行以下命令刷新当前会话音频服务（或重启系统）："
    echo "  systemctl --user restart pipewire pipewire-pulse wireplumber  # PipeWire"
    echo "  systemctl --user restart pulseaudio                         # PulseAudio"
fi

echo "安装完成！可运行 kirin9000c-audio-verify 检查生效状态。"
