#!/usr/bin/env bash
# Universal uninstaller for kirin9000c-linux-audio.
# MIT License — kirin9000c-linux-audio
set -euo pipefail

if [ "$(id -u)" -ne 0 ]; then
    echo "请使用 root 或 sudo 运行: sudo $0 [--target /]" >&2
    exit 1
fi

TARGET="/"
while [ $# -gt 0 ]; do
    case "$1" in
        --target) TARGET="$2"; shift 2 ;;
        -h|--help) echo "用法: sudo $0 [--target <root>]"; exit 0 ;;
        *) echo "未知参数: $1" >&2; exit 1 ;;
    esac
done
TARGET="${TARGET%/}"

for base in /usr/share/alsa-card-profile/mixer /usr/share/pulseaudio/alsa-mixer; do
    rm -f "${TARGET}${base}/profile-sets/kirin9000c-huawei.conf"
    rm -f "${TARGET}${base}/paths"/kirin9000c-*.conf
done

rm -f \
    "${TARGET}/usr/lib/udev/rules.d/91-kirin9000c-audio.rules" \
    "${TARGET}/etc/udev/rules.d/91-kirin9000c-audio.rules" \
    "${TARGET}/usr/bin/kirin9000c-audio-verify"

if [ -z "$TARGET" ] && command -v udevadm >/dev/null 2>&1 && [ -r /proc/sys/kernel/random/boot_id ]; then
    udevadm control --reload-rules 2>/dev/null || true
    udevadm trigger --subsystem-match=sound --action=change 2>/dev/null || true
fi

echo "卸载完成！请重启音频服务或重启系统以恢复默认配置。"
