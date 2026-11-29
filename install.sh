#!/bin/sh
# Install or update the Workbench template from this folder into Zeron.
# Keeps your screens/shell/workbench_config.luau if you already have one.
# Then pick "Workbench" in Zeron's Settings → Templates and press Keep.
set -eu
here=$(cd "$(dirname "$0")" && pwd)
dest="$HOME/.zeron/templates/workbench"
config="screens/shell/workbench_config.luau"

mkdir -p "$dest"
if [ -f "$dest/$config" ]; then
	rsync -a --exclude '.*' --exclude "$config" "$here/screens" "$here/zeron-template.json" "$dest/"
else
	rsync -a --exclude '.*' "$here/screens" "$here/zeron-template.json" "$dest/"
fi
cp "$here/zeron.patch" "$dest/.workbench.patch"
echo "Installed to $dest. In Zeron: Settings → Templates → Workbench, then Keep."
