#!/bin/bash
set -euo pipefail

folder="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
feed="$folder/../docs/c_a546/feed.xml"
candidate=$(mktemp "$feed.XXXXXX")
trap 'rm -f "$candidate"' EXIT
python3 "$folder/fetch_halley.py" "$feed" > "$candidate"
xmlstarlet val --well-formed "$candidate"
chmod 644 "$candidate"
mv "$candidate" "$feed"
