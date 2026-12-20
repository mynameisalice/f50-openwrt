#!/bin/sh
set -eu

GIST_FILE=/etc/mihomo/gist.url
OVERRIDE=/etc/mihomo/f50-override.yaml
CONF=/etc/mihomo/config.yaml
BACKUP=/etc/mihomo/config.yaml.prev
RAW_TMP=/tmp/mihomo-gist-raw.yaml
MERGED_TMP=/tmp/mihomo-gist-merged.yaml

trap 'rm -f "$RAW_TMP" "$MERGED_TMP"' EXIT

MODE="url"
URL=""
LOCAL_FILE=""

if [ "${1:-}" = "--file" ]; then
	MODE="file"
	LOCAL_FILE="${2:-}"
	if [ -z "$LOCAL_FILE" ] || [ ! -r "$LOCAL_FILE" ]; then
		echo "Usage: $0 --file <local_yaml_path>" >&2
		exit 1
	fi
elif [ -n "${1:-}" ]; then
	URL="$1"
elif [ -f "$GIST_FILE" ]; then
	URL="$(tr -d ' \t\r\n' < "$GIST_FILE")"
fi

if [ "$MODE" = "url" ]; then
	if [ -z "$URL" ]; then
		echo "Usage: $0 <raw_gist_url> | --file <local_yaml_path>" >&2
		echo "Or save the raw Gist URL in $GIST_FILE first." >&2
		exit 1
	fi
	curl -fsSL --max-time 30 "$URL" -o "$RAW_TMP"
else
	cp "$LOCAL_FILE" "$RAW_TMP"
fi

# Strip CR line endings safely
tr -d '\r' < "$RAW_TMP" > "$MERGED_TMP"
mv "$MERGED_TMP" "$RAW_TMP"

if [ ! -r "$OVERRIDE" ]; then
	echo "Missing override file: $OVERRIDE" >&2
	exit 1
fi

{
	echo "# Auto-merged by f50-mihomo-update-gist"
	cat "$OVERRIDE"
	echo ""
	awk '
	BEGIN {
		skip = 0
		in_dns = 0
		seen_dns_listen = 0
	}
	function flush_dns() {
		if (in_dns && !seen_dns_listen) {
			print "  listen: 127.0.0.1:1053"
		}
		in_dns = 0
		seen_dns_listen = 0
	}
	/^[A-Za-z0-9_-]+:/ {
		if (in_dns) {
			flush_dns()
		}
		key = $0
		sub(/:.*/, "", key)
		if (key ~ /^(port|socks-port|mixed-port|redir-port|tproxy-port|allow-lan|bind-address|interface-name|external-controller|external-ui|secret|tun)$/) {
			skip = 1
			next
		}
		skip = 0
		if (key == "dns") {
			in_dns = 1
			seen_dns_listen = 0
		}
		print $0
		next
	}
	{
		if (skip) {
			next
		}
		if (in_dns && $0 ~ /^[ \t]+listen:/) {
			print "  listen: 127.0.0.1:1053"
			seen_dns_listen = 1
			next
		}
		print $0
	}
	END {
		if (in_dns) {
			flush_dns()
		}
	}
	' "$RAW_TMP"
} > "$MERGED_TMP"

/usr/local/bin/mihomo -t -d /etc/mihomo -f "$MERGED_TMP"

if [ -f "$CONF" ]; then
	cp "$CONF" "$BACKUP"
	chmod 600 "$BACKUP"
fi

mv "$MERGED_TMP" "$CONF"
chmod 600 "$CONF"

if [ "$MODE" = "url" ] && [ -n "${1:-}" ]; then
	printf '%s\n' "$URL" > "$GIST_FILE"
	chmod 600 "$GIST_FILE"
fi

/etc/init.d/f50-mihomo restart
sha256sum "$CONF"
echo "Updated and restarted f50-mihomo successfully."
