Name:           kirin9000c-linux-audio
Version:        1.0.0
Release:        1%{?dist}
Summary:        Native PipeWire (ACP) & PulseAudio ALSA audio routing for Huawei Kirin 9000C
License:        MIT
BuildArch:      noarch
Source0:        kirin9000c-linux-audio-%{version}.tar.gz

%description
Distro-agnostic open-source ALSA Card Profile (ACP) and udev configuration for
Huawei Kirin 9000C (analog-less-machine-card / asp-codec-codecless /
hwcxext_codec) running on Linux with PipeWire or PulseAudio.

Fixes frozen ASP audio DMA (hw_ptr=0 / asp_dma_irq=0 causing media players such
as Haruna/mpv to stall on the first frame) by natively enabling
AUDIO_INTF2_SWITCH, AUDIO_INTF3_SWITCH, DP_AUDIO_SWITCH and jack-based routing
for Front Headphones, Rear Line-Out, Speaker, HDMI, DisplayPort, Headset Mic,
Rear Mic, Line-In, and Internal Mic without hacky boot/resume amixer scripts.

%prep
%setup -q -n kirin9000c-linux-audio-%{version}

%build
# Pure configuration files and verification script

%install
rm -rf %{buildroot}
for base in /usr/share/alsa-card-profile/mixer /usr/share/pulseaudio/alsa-mixer; do
    install -Dm644 config/mixer/profile-sets/kirin9000c-huawei.conf \
        %{buildroot}${base}/profile-sets/kirin9000c-huawei.conf
    for p in config/mixer/paths/kirin9000c-*.conf; do
        install -Dm644 "$p" %{buildroot}${base}/paths/$(basename "$p")
    done
done
install -Dm644 config/udev/91-kirin9000c-audio.rules \
    %{buildroot}/usr/lib/udev/rules.d/91-kirin9000c-audio.rules
install -Dm755 scripts/verify.sh %{buildroot}/usr/bin/kirin9000c-audio-verify
install -Dm644 README.md %{buildroot}/usr/share/doc/%{name}/README.md
install -Dm644 LICENSE %{buildroot}/usr/share/licenses/%{name}/LICENSE

%post
if command -v udevadm >/dev/null 2>&1 && [ -r /proc/sys/kernel/random/boot_id ]; then
    udevadm control --reload-rules >/dev/null 2>&1 || true
    udevadm trigger --subsystem-match=sound --action=change >/dev/null 2>&1 || true
fi

%postun
if command -v udevadm >/dev/null 2>&1 && [ -r /proc/sys/kernel/random/boot_id ]; then
    udevadm control --reload-rules >/dev/null 2>&1 || true
    udevadm trigger --subsystem-match=sound --action=change >/dev/null 2>&1 || true
fi

%files
%license /usr/share/licenses/%{name}/LICENSE
%doc /usr/share/doc/%{name}/README.md
/usr/bin/kirin9000c-audio-verify
/usr/lib/udev/rules.d/91-kirin9000c-audio.rules
/usr/share/alsa-card-profile/mixer/profile-sets/kirin9000c-huawei.conf
/usr/share/alsa-card-profile/mixer/paths/kirin9000c-*.conf
/usr/share/pulseaudio/alsa-mixer/profile-sets/kirin9000c-huawei.conf
/usr/share/pulseaudio/alsa-mixer/paths/kirin9000c-*.conf

%changelog
* Thu Dec 10 2026 kirin9000c-linux-audio contributors - 1.0.0-1
- Initial release: native PipeWire (ACP) & PulseAudio ALSA profile-set, 9 mixer paths (Front/Rear Headphones, Speaker, HDMI, DP, Headset/Rear/Internal Mic, Line-In), udev auto-matching rule, and kirin9000c-audio-verify CLI.
