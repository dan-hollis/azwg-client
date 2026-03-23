#!/bin/bash
set -e

cleanup() {
    echo "Shutting down AmneziaWG interfaces..."
    for conf in /etc/amnezia/amneziawg/*.conf; do
        [ -f "$conf" ] || continue
        name=$(basename "${conf}" .conf)
        awg-quick down "$name" 2>/dev/null || true
    done
    exit 0
}
trap cleanup TERM INT

conf_files=$(find /etc/amnezia/amneziawg -maxdepth 1 -type f -o -type l -name "*.conf")
if [[ -z "$conf_files" ]]; then
    echo "ERROR: No config files found in /etc/amnezia/amneziawg/"
    exit 1
fi

while IFS= read -r azwg_conf; do
    name=$(basename "$azwg_conf" .conf)
    echo "Bringing up awg interface ${name} from config file $(basename "$azwg_conf")"
    chmod 600 "$azwg_conf" 2>/dev/null || true
    awg-quick up "$name"
done <<< "$conf_files"

echo "All AmneziaWG interface(s) are up."

# Keep container alive; sleep in background so trap can fire
sleep infinity &
wait $!
