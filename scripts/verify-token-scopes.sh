#!/bin/bash
# Print live OAuth scopes for current gws credentials.
set -euo pipefail
export PATH="/opt/homebrew/bin:$PATH"

TMP="$(mktemp)"
cleanup() { rm -f "$TMP"; }
trap cleanup EXIT

if ! gws auth export --unmasked >"$TMP" 2>/dev/null; then
  echo "gws auth export failed — run gws auth login first" >&2
  exit 1
fi

python3 - <<'PY' "$TMP"
import json, sys, urllib.parse, urllib.request
from pathlib import Path
raw = Path(sys.argv[1]).read_text()
d = json.loads(raw[raw.find("{"):])
need = ["client_id", "client_secret", "refresh_token"]
for k in need:
    if k not in d:
        raise SystemExit(f"missing {k} in export")
data = urllib.parse.urlencode({
    "client_id": d["client_id"],
    "client_secret": d["client_secret"],
    "refresh_token": d["refresh_token"],
    "grant_type": "refresh_token",
}).encode()
req = urllib.request.Request("https://oauth2.googleapis.com/token", data=data, method="POST")
tok = json.loads(urllib.request.urlopen(req).read().decode())
scope = tok.get("scope") or ""
print("scopes:")
for s in sorted(scope.split()):
    print(" ", s)
wanted = {
    "https://www.googleapis.com/auth/presentations",
    "https://www.googleapis.com/auth/drive.file",
    "https://www.googleapis.com/auth/drive",
}
have = set(scope.split())
ok = bool(have & wanted)
print("drive/slides usable:", "YES" if ok else "NO — re-login after Data Access scopes + 모두 선택")
raise SystemExit(0 if ok else 2)
PY
