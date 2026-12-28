cat > rotate.sh <<'P'
#!/bin/bash
[ $# -eq 2 ] && [[ "$2" =~ ^[1-9][0-9]*$ ]] || { echo "usage: $0 DIR N" >&2; exit 2; }
cd "$1" || exit 2
ls -1 | grep -E '^backup-[0-9]{8}-[0-9]{4}\.tar\.gz$' | sort -r | tail -n +$(( $2 + 1 )) | while read -r f; do rm -f -- "$f"; echo "deleted $f"; done
P
chmod +x rotate.sh
