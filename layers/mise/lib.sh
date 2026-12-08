# Shared by up.sh and down.sh. Temporary: in Fitout these become a `mise`
# kind plus `mise-runtime`, `mise-tool` and `mise-version` layers.

state="${XDG_STATE_HOME:-$HOME/.local/state}/ws-setup/layers/mise"
items_state="$state/items"
list="$here/../../artifacts/mise/layers.txt"

mise_bin="$HOME/.local/bin/mise"
global_config="${XDG_CONFIG_HOME:-$HOME/.config}/mise/config.toml"
env_file="${XDG_CONFIG_HOME:-$HOME/.config}/environment.d/mise.conf"
# Everything mise itself creates, recorded if absent before up.
mise_paths=(
  "$mise_bin"
  "${XDG_CONFIG_HOME:-$HOME/.config}/mise"
  "${XDG_DATA_HOME:-$HOME/.local/share}/mise"
  "${XDG_CACHE_HOME:-$HOME/.cache}/mise"
  "${XDG_STATE_HOME:-$HOME/.local/state}/mise"
  "${XDG_CONFIG_HOME:-$HOME/.config}/environment.d"
  "$env_file"
)

items() {  # prints "kind name spec" for every line of the list
  grep -vE '^\s*(#|$)' "$list"
}

# The config key mise uses for a spec: drop @version and [options].
spec_key() { local s="${1%@*}"; echo "${s%%\[*}"; }

# The tool's current entry in the global config, or nothing.
global_value() {
  [ -f "$global_config" ] || return 0
  python3 -I - "$global_config" "$1" <<'EOF'
import sys, tomllib
tools = tomllib.load(open(sys.argv[1], "rb")).get("tools", {})
v = tools.get(sys.argv[2])
if isinstance(v, dict): v = v.get("version")
if isinstance(v, list): v = v[0]
if v: print(v)
EOF
}

installed_versions() {  # installed versions of a tool, one per line
  "$mise_bin" ls --installed --json "$1" 2>/dev/null |
    python3 -I -c 'import json,sys; [print(v["version"]) for v in json.load(sys.stdin)]' 2>/dev/null || true
}
