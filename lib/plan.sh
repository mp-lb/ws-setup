# Plan-then-execute for layer scripts. Sourced by down.sh (and later up.sh).
#
#   plan_add CMD ARGS...   queue a step; nothing runs yet
#   plan_run "$@"          show every queued step, then run them all.
#                          --dry-run: show and stop.
#                          --yes:     don't ask for confirmation.

plan=()        # each step, quoted for eval
plan_shown=()  # the same steps, readable

# Scripts that ask questions call this first, so a run without a keyboard
# (a pipe, or Claude Code's ! prompt) stops with a clear message instead of
# exiting silently at the first question.
require_terminal() {
  if [ ! -t 0 ]; then
    echo "$(basename "$0") asks questions, so run it in a terminal." >&2
    echo "(--dry-run shows the plan without asking; down.sh --yes skips the questions.)" >&2
    exit 1
  fi
}

plan_add() {
  plan+=("$(printf '%q ' "$@")")
  plan_shown+=("$*")
}

plan_flag() {  # plan_flag NAME "$@": succeeds if --NAME is among the args
  local want="--$1" arg
  shift
  for arg in "$@"; do [ "$arg" = "$want" ] && return 0; done
  return 1
}

plan_run() {
  if [ ${#plan[@]} -eq 0 ]; then
    echo "Nothing to do."
    exit 0
  fi
  echo "Plan:"
  printf '  %s\n' "${plan_shown[@]}"
  if plan_flag dry-run "$@"; then
    echo "Dry run: nothing changed."
    exit 0
  fi
  if ! plan_flag yes "$@"; then
    read -r -p "Run these ${#plan[@]} step(s)? [y/N] " reply
    [[ "$reply" == [Yy]* ]] || { echo "Cancelled. Nothing changed."; exit 0; }
  fi
  local step
  for step in "${plan[@]}"; do
    eval "$step"
  done
}
