#!/bin/sh
# Installs or updates holloww for the current user. Your library and settings are stored elsewhere and stay.
set -eu

source_dir="$(cd "$(dirname "$0")" && pwd)"
data_dir="${XDG_DATA_HOME:-$HOME/.local/share}"
app_dir="$HOME/.local/opt/holloww"

rm -rf "$app_dir"
mkdir -p "$app_dir" "$HOME/.local/bin" "$data_dir/applications" "$data_dir/icons/hicolor/scalable/apps"
cp -r "$source_dir/holloww" "$source_dir/lib" "$source_dir/data" "$app_dir/"
ln -sf "$app_dir/holloww" "$HOME/.local/bin/holloww"

cp "$source_dir/dev.lxuu.holloww.svg" "$data_dir/icons/hicolor/scalable/apps/"
sed "s|^Exec=.*|Exec=\"$app_dir/holloww\"|" "$source_dir/dev.lxuu.holloww.desktop" \
  > "$data_dir/applications/dev.lxuu.holloww.desktop"

echo "holloww is installed in $app_dir and appears in your app menu."
