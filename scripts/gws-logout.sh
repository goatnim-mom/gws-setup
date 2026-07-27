#!/bin/bash
# Clear gws user session but keep OAuth client_secret.json
set -euo pipefail
export PATH="/opt/homebrew/bin:$PATH"

if command -v gws >/dev/null 2>&1; then
  gws auth logout 2>/dev/null || true
fi

CFG="${GOOGLE_WORKSPACE_CLI_CONFIG_DIR:-$HOME/.config/gws}"
rm -f "$CFG/credentials.enc" \
      "$CFG/credentials.json" \
      "$CFG/token_cache.json"

echo "Logged out. client_secret.json kept at: $CFG/client_secret.json"
echo "Next: gws auth login -s drive,slides  (pick the NEW Google account)"
if [[ -f "$CFG/client_secret.json" ]]; then
  echo "OK: client_secret present"
else
  echo "WARN: no client_secret.json — create Desktop OAuth client first"
fi
