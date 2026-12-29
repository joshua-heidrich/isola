#!/usr/bin/env bash
# GNOME Online Accounts bridge for the quick settings island.
#   get    -> prints the Google account's email ("" if none)
#   manage -> opens GNOME Settings on the Online Accounts panel (works
#             outside a GNOME session via the desktop override)
# The same GOA store feeds the calendar island (gcal-agenda.py).
set -euo pipefail
case "${1:-get}" in
  get)
    gdbus call --session --dest org.gnome.OnlineAccounts \
      --object-path /org/gnome/OnlineAccounts \
      --method org.freedesktop.DBus.ObjectManager.GetManagedObjects 2>/dev/null \
      | python3 -c "
import re, sys
s = sys.stdin.read()
# Pair provider types with identities per account block
for m in re.finditer(r\"'ProviderType': <'([^']*)'>.*?'PresentationIdentity': <'([^']*)'>\", s):
    if m.group(1) == 'google':
        print(m.group(2))
        break
" || true
    ;;
  manage)
    uwsm app -- env XDG_CURRENT_DESKTOP=GNOME gnome-control-center online-accounts \
      >/dev/null 2>&1 &
    disown
    ;;
esac
