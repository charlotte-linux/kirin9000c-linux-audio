#!/usr/bin/env bash
# Read-only health check for kirin9000c-linux-audio (PipeWire ACP / PulseAudio).
# MIT License — kirin9000c-linux-audio
set -u

PASS=0
WARN=0
FAIL=0

pass() { printf '[PASS] %s\n' "$1"; PASS=$((PASS + 1)); }
warn() { printf '[WARN] %s\n' "$1"; WARN=$((WARN + 1)); }
fail() { printf '[FAIL] %s\n' "$1"; FAIL=$((FAIL + 1)); }

echo "=== Kirin 9000C Linux Audio Self-Check (v1.0.0) ==="
echo "Kernel: $(uname -r)"

# 1. Check udev rule & mixer files
if [ -f /usr/lib/udev/rules.d/91-kirin9000c-audio.rules ] || [ -f /etc/udev/rules.d/91-kirin9000c-audio.rules ]; then
    pass "Found 91-kirin9000c-audio.rules"
else
    fail "Missing 91-kirin9000c-audio.rules"
fi

MIXER_OK=0
if [ -f /usr/share/alsa-card-profile/mixer/profile-sets/kirin9000c-huawei.conf ]; then
    pass "Found PipeWire ACP profile-set (/usr/share/alsa-card-profile/mixer/profile-sets/kirin9000c-huawei.conf)"
    MIXER_OK=1
fi
if [ -f /usr/share/pulseaudio/alsa-mixer/profile-sets/kirin9000c-huawei.conf ]; then
    pass "Found PulseAudio profile-set (/usr/share/pulseaudio/alsa-mixer/profile-sets/kirin9000c-huawei.conf)"
    MIXER_OK=1
fi
if [ "$MIXER_OK" -eq 0 ]; then
    fail "Missing kirin9000c-huawei.conf in both PipeWire ACP and PulseAudio mixer directories"
fi

# 2. Check sound card & udev properties
CARD_NUM=""
if [ -r /proc/asound/cards ]; then
    CARD_NUM="$(awk '/analog-less-machine|hwcxext/ {gsub(/[^0-9]/,"",$1); print $1; exit}' /proc/asound/cards)"
fi

if [ -n "$CARD_NUM" ]; then
    pass "Detected Kirin 9000C audio card: card${CARD_NUM}"
    if command -v udevadm >/dev/null 2>&1 && [ -e "/sys/class/sound/card${CARD_NUM}" ]; then
        UINFO="$(udevadm info -q property -p "/sys/class/sound/card${CARD_NUM}" 2>/dev/null || true)"
        if printf '%s\n' "$UINFO" | grep -qE '^(ACP_PROFILE_SET|PULSE_PROFILE_SET)=kirin9000c-huawei\.conf$'; then
            pass "udev assigned kirin9000c-huawei.conf to card${CARD_NUM}"
        else
            warn "udev has not assigned kirin9000c-huawei.conf to card${CARD_NUM} yet (run: sudo udevadm control --reload-rules && sudo udevadm trigger -s sound)"
        fi
    fi

    # 3. Check ASP interface switches
    if command -v amixer >/dev/null 2>&1; then
        for sw in 'AUDIO_INTF2_SWITCH Switch' 'AUDIO_INTF3_SWITCH Switch' 'DP_AUDIO_SWITCH Switch'; do
            val="$(amixer -c "$CARD_NUM" cget name="$sw" 2>/dev/null | awk -F= '/: values=/{print $2; exit}' || true)"
            if [ -n "$val" ]; then
                if [ "$sw" = "AUDIO_INTF2_SWITCH Switch" ] && [ "$val" = "on" ]; then
                    pass "${sw} = on (analog ASP DMA routing active)"
                elif [ "$sw" = "AUDIO_INTF2_SWITCH Switch" ]; then
                    warn "${sw} = ${val} (will turn on automatically when analog profile is active)"
                else
                    pass "${sw} = ${val}"
                fi
            fi
        done
    fi
else
    warn "No analog-less-machine / hwcxext sound card detected in /proc/asound/cards"
fi

# 4. Check live PipeWire / PulseAudio ports if session is active
if command -v pactl >/dev/null 2>&1; then
    CARDS_OUT="$(pactl list cards 2>/dev/null || true)"
    if printf '%s\n' "$CARDS_OUT" | grep -q 'kirin9000c-output-'; then
        pass "Audio server loaded kirin9000c-huawei.conf ports (PipeWire/PulseAudio active)"
    elif [ -n "$CARDS_OUT" ]; then
        warn "Audio server is running but has not loaded kirin9000c ports yet (restart pipewire/wireplumber or pulseaudio)"
    fi
fi

echo "--- Summary: PASS=$PASS WARN=$WARN FAIL=$FAIL ---"
[ "$FAIL" -eq 0 ]
