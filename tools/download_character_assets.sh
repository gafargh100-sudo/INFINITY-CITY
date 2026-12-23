#!/data/data/com.termux/files/usr/bin/bash
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
DEST="$ROOT/assets/characters"
mkdir -p "$DEST"
command -v curl >/dev/null 2>&1 || { echo "curl is required. Install it with: pkg install curl"; exit 1; }
download() {
  local url="$1" file="$2"
  echo "Downloading $file ..."
  curl -fL --retry 3 --connect-timeout 20 "$url" -o "$DEST/$file"
  test -s "$DEST/$file"
}
download "https://cdn.mint.gg/owned-artifacts/0b6b76619b7d387795458c8d842a054d549526ba7d8f7626550691be3c62f440" "young_black_man.glb"
download "https://cdn.mint.gg/owned-artifacts/e3a8386f46cb84bb27adab28ce66e482caf567cd03018992d8cc393978854574" "young_black_woman.glb"
download "https://cdn.mint.gg/owned-artifacts/66a66d41a30b6a5bd779dc4ee29fdd227531e837ae01ad8a8e3ba9b9f8fb3c6b" "realistic_human_male.glb"
echo "Downloaded character assets to $DEST"
