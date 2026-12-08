# Finds app data that appeared after a layer went up. Sourced by layer scripts.
#
#   app_data_snapshot FILE           record what's in the usual app-data folders
#   app_data_new FILE PATTERN        print entries added since, whose names
#                                    match PATTERN (extended regex, any case)

app_data_list() {
  local dir
  for dir in "$HOME/.config" "$HOME/.cache" "$HOME/.local/share" \
             "$HOME/.local/state" "$HOME/.var/app"; do
    [ -d "$dir" ] && find "$dir" -mindepth 1 -maxdepth 1 -print
  done
  # Dot-folders and dot-files directly in the home folder.
  find "$HOME" -mindepth 1 -maxdepth 1 -name '.*' -print
  return 0
}

app_data_snapshot() {
  app_data_list | sort > "$1"
}

app_data_new() {
  app_data_list | sort | comm -13 "$1" - |
    while read -r path; do
      if basename "$path" | grep -qiE "$2"; then echo "$path"; fi
    done
}
