#!/bin/bash
# Usage: upload-pptx-as-slides.sh /path/to/file.pptx [Drive display name]
set -euo pipefail
export PATH="/opt/homebrew/bin:$PATH"

SRC="${1:-}"
NAME="${2:-}"
if [[ -z "$SRC" || ! -f "$SRC" ]]; then
  echo "Usage: $0 /path/to/file.pptx [display-name]" >&2
  exit 1
fi

SRC="$(cd "$(dirname "$SRC")" && pwd)/$(basename "$SRC")"
BASE="$(basename "$SRC")"
NAME="${NAME:-${BASE%.pptx}}"

WORK="$(mktemp -d /tmp/gws_upload.XXXXXX)"
cp "$SRC" "$WORK/$BASE"
cd "$WORK"

echo "Uploading as Google Slides: $NAME" >&2
# stdout is JSON; may be prefixed by keyring line on stderr
gws drive files create \
  --json "$(python3 -c "import json; print(json.dumps({'name':'''$NAME''','mimeType':'application/vnd.google-apps.presentation'}))")" \
  --upload "./$BASE" \
  --upload-content-type "application/vnd.openxmlformats-officedocument.presentationml.presentation"

echo "Edit URL: https://docs.google.com/presentation/d/<id from JSON>/edit" >&2
