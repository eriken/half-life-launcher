#!/bin/bash
# Notarizes a .zip or .dmg with Apple and staples the result.
#
# Usage: scripts/notarize.sh <file to submit> [file to staple]
#   The file to staple defaults to the submitted file. For an app, submit a
#   zip of it and staple the .app.
# Environment:
#   NOTARY_KEY, NOTARY_KEY_ID, NOTARY_ISSUER
#       App Store Connect API key file (.p8), its key ID and issuer ID.
#   NOTARY_WAIT_MINUTES   How long to wait for Apple's verdict (default 15).
#
# Every step has its own time limit and prints progress, so a stalled upload
# or a slow queue shows up in the log instead of hanging silently.
set -euo pipefail

FILE="$1"
STAPLE="${2:-$1}"
WAIT_MINUTES="${NOTARY_WAIT_MINUTES:-15}"
AUTH=(--key "$NOTARY_KEY" --key-id "$NOTARY_KEY_ID" --issuer "$NOTARY_ISSUER")

# Runs a command, killing it after the given number of seconds.
with_timeout() {
	local seconds="$1"
	shift
	perl -e 'alarm shift; exec @ARGV' "$seconds" "$@"
}

json_field() { plutil -extract "$1" raw -o - - 2>/dev/null; }

ID=""
for attempt in 1 2 3; do
	echo "==> Uploading $(basename "$FILE") (attempt $attempt of 3)"
	if OUT="$(with_timeout 300 xcrun notarytool submit "$FILE" "${AUTH[@]}" --output-format json)"; then
		ID="$(json_field id <<<"$OUT" || true)"
		[ -n "$ID" ] && break
	fi
	echo "    upload failed or took over 5 minutes" >&2
	[ "$attempt" = 3 ] && exit 1
	sleep 10
done
echo "==> Submission $ID, waiting up to $WAIT_MINUTES minutes"

DEADLINE=$((SECONDS + WAIT_MINUTES * 60))
while :; do
	STATUS="$(with_timeout 60 xcrun notarytool info "$ID" "${AUTH[@]}" --output-format json \
		| json_field status || echo "unknown")"
	echo "    $(date -u +%H:%M:%S) $STATUS"
	case "$STATUS" in
		Accepted) break ;;
		Invalid | Rejected)
			xcrun notarytool log "$ID" "${AUTH[@]}" || true
			exit 1 ;;
	esac
	if [ "$SECONDS" -ge "$DEADLINE" ]; then
		echo "error: Apple hasn't finished after $WAIT_MINUTES minutes." >&2
		echo "Check later with: xcrun notarytool info $ID" >&2
		exit 1
	fi
	sleep 20
done

echo "==> Stapling $(basename "$STAPLE")"
for attempt in 1 2 3; do
	with_timeout 120 xcrun stapler staple "$STAPLE" && break
	[ "$attempt" = 3 ] && exit 1
	echo "    stapling failed, retrying" >&2
	sleep 15
done
