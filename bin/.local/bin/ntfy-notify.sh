#!/bin/sh
# Invoked by `ntfy subscribe` (LaunchAgent net.buttcode.ntfy-subscribe) for
# each message on the alerts topic; NTFY_* vars are set by the ntfy CLI.
# Priority >= 4 (Alertmanager critical/error while firing) gets an audible
# alarm; resolved notices arrive quietly.
PRIORITY="${NTFY_PRIORITY:-3}"
if [ "$PRIORITY" -ge 4 ] 2>/dev/null; then SOUND=Sosumi; else SOUND=default; fi
exec /opt/homebrew/bin/terminal-notifier \
  -title "${NTFY_TITLE:-ntfy}" \
  -message "${NTFY_MESSAGE}" \
  -sound "$SOUND" \
  -group "ntfy-${NTFY_ID}" \
  -open "https://ntfy.buttcode.com"
