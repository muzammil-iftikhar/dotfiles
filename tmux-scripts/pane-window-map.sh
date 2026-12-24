#!/usr/bin/env bash
# Remember which window each pane belongs to, so the global pane-exited hook
# can rebalance the window that actually lost a pane (tmux 3.4 global hooks
# run with the active window as context, not the affected one).

map_file() {
  local socket="${TMUX%%,*}"
  printf '%s/pane-window-%s.map' "${TMPDIR:-/tmp}" "$(printf '%s' "$socket" | tr -c 'A-Za-z0-9._-' '_')"
}

case "${1:-}" in
  seed)
    tmux list-panes -a -F '#{pane_id} #{window_id}' > "$(map_file)"
    ;;
  record)
    f="$(map_file)"
    [ -f "$f" ] || : > "$f"
    (
      flock -x 9
      grep -v "^${2:-} " "$f" > "$f.tmp.$$" 2>/dev/null || true
      printf '%s %s\n' "${2:-}" "${3:-}" >> "$f.tmp.$$"
      mv "$f.tmp.$$" "$f"
    ) 9>"$f.lock"
    ;;
  exited)
    f="$(map_file)"
    win="$(awk -v p="${2:-}" '$1 == p {print $2}' "$f" 2>/dev/null)"
    if [ -n "$win" ]; then
      # spread only the surviving siblings in that window
      tmux select-layout -E -t "$win" 2>/dev/null || true
    fi
    ;;
esac
