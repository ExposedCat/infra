#!/usr/bin/env bash
set -euo pipefail

script=$(realpath "${BASH_SOURCE[0]}")
source_dir=$(dirname "$(dirname "$script")")/config
action=${1:-check}
case "$action" in
    install|check) ;;
    *) echo "Usage: $0 {install|check}" >&2; exit 2 ;;
esac

if [[ $(hostname) != server ]]; then
    echo 'This infrastructure setup must run on the machine named server.' >&2
    exit 1
fi

sources=(
    "$source_dir/avahi/avahi-daemon.conf"
    "$source_dir/systemd/resolved.conf.d/60-mdns.conf"
)
targets=(
    /etc/avahi/avahi-daemon.conf
    /etc/systemd/resolved.conf.d/60-mdns.conf
)

check_registration() {
    [[ $(busctl --system call org.freedesktop.Avahi / \
        org.freedesktop.Avahi.Server GetHostNameFqdn) == 's "server.local"' ]] &&
    [[ $(busctl --system call org.freedesktop.Avahi / \
        org.freedesktop.Avahi.Server GetState) == 'i 2' ]]
}

if [[ $action == check ]]; then
    for i in "${!targets[@]}"; do
        if ! cmp -s "${sources[$i]}" "${targets[$i]}"; then
            echo "Installed configuration differs: ${targets[$i]}" >&2
            exit 1
        fi
    done
    systemctl is-enabled --quiet avahi-daemon.service
    systemctl is-active --quiet avahi-daemon.service systemd-resolved.service
    check_registration
    echo 'Server configuration matches; Avahi has registered server.local.'
    exit 0
fi

if (( EUID != 0 )); then
    exec sudo bash "$script" install
fi

# Validate all sources and required services before modifying anything.
for source in "${sources[@]}"; do
    [[ -r $source ]] || { echo "Cannot read $source" >&2; exit 1; }
done
command -v busctl >/dev/null
command -v avahi-daemon >/dev/null
systemctl is-active --quiet systemd-resolved.service

backup=$(mktemp -d /var/tmp/infra-host-config.XXXXXXXX)
chmod 0700 "$backup"
changed=()
resolved_changed=false
for i in "${!targets[@]}"; do
    if ! cmp -s "${sources[$i]}" "${targets[$i]}"; then
        changed+=("$i")
        if [[ -e ${targets[$i]} ]]; then
            cp -a -- "${targets[$i]}" "$backup/$i"
        fi
        if [[ $i == 1 ]]; then resolved_changed=true; fi
    fi
done

rollback_on_failure() {
    result=$?
    trap - EXIT
    if (( result != 0 )); then
        set +e
        for i in "${changed[@]}"; do
            if [[ -e $backup/$i ]]; then
                cp -a -- "$backup/$i" "${targets[$i]}"
            else
                rm -f -- "${targets[$i]}"
            fi
        done
        if $resolved_changed; then systemctl restart systemd-resolved.service; fi
        systemctl restart avahi-daemon.service
        echo "Installation failed; restored previous configuration. Backup: $backup" >&2
    fi
    exit "$result"
}
trap rollback_on_failure EXIT

for i in "${changed[@]}"; do
    install -D -o root -g root -m 0644 "${sources[$i]}" "${targets[$i]}"
    if command -v restorecon >/dev/null; then restorecon "${targets[$i]}"; fi
done
systemctl enable avahi-daemon.service
if $resolved_changed; then systemctl restart systemd-resolved.service; fi
if (( ${#changed[@]} > 0 )) || ! check_registration; then
    systemctl restart avahi-daemon.service
fi

# Avahi must finish probing, rather than merely start its process.
for attempt in {1..20}; do
    if check_registration; then
        echo "Installed; Avahi has registered server.local. Backup: $backup"
        exit 0
    fi
    sleep 0.5
done
echo 'Avahi could not register server.local; there may be a real name conflict.' >&2
exit 1
