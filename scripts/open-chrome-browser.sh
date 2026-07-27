#!/bin/bash
# Use as: export BROWSER=/path/to/open-chrome-browser.sh
# Opens OAuth URLs in already-running Google Chrome (avoids second profile).
exec /usr/bin/open -a "Google Chrome" "$1"
