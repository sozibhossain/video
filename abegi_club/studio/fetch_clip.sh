#!/bin/zsh
# usage: fetch_clip.sh <share_url> <out.mp4>
set -e
D=$(mktemp -d)
"/Applications/Google Chrome.app/Contents/MacOS/Google Chrome" --headless=new --disable-gpu --user-data-dir=$D/profile --virtual-time-budget=20000 --dump-dom "$1" > $D/dom.html 2>/dev/null
SRC=$(grep -oE '<video[^>]*class="display-video"[^>]*>' $D/dom.html | grep -oE 'src="[^"]*"' | head -1 | sed -e 's/^src="//' -e 's/"$//' -e 's/&amp;/\&/g')
[ -n "$SRC" ] || { echo "no video src"; exit 1; }
curl -sL -m 120 -o "$2" -w "%{http_code} %{size_download} bytes %{content_type}\n" "$SRC"
