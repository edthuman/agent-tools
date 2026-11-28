#!/usr/bin/env bash
# Lines added/removed on the current branch compared with its merge-base with
# the base branch. Counts committed changes, uncommitted changes to tracked
# files, and new (untracked, not gitignored) files.
#
# Usage: diff-size.sh [--by-file | --total] [--plain | -p] [-C DIR] [BASE]
#   --by-file  One line per file: name +added -removed.
#              Files that share a name are shown with enough of their path to
#              tell them apart. This is the default.
#   --total    Total across all files, as one line, e.g. "+12 -3".
#   --plain, -p  Plain text: no colour codes, for piping or redirecting the
#              output.
#   -C DIR     Run as if started in DIR (default: current directory).
#   BASE       Base branch. Default: origin/HEAD, falling back to main, then master.

# Edit these to change the colours of the added and removed line counts.
# Hex RGB, without the leading #. Needs a true colour (24-bit) terminal.
ADDED_COLOUR="3fb950"
REMOVED_COLOUR="f85149"

# Hex "rrggbb" -> the escape code parameters for that foreground colour.
sgr() { printf '38;2;%d;%d;%d' "$((16#${1:0:2}))" "$((16#${1:2:2}))" "$((16#${1:4:2}))"; }

mode=by-file colour=1 dir=. base=""
while [ $# -gt 0 ]; do
  case "$1" in
    --by-file)    mode=by-file; shift ;;
    --total)      mode=total; shift ;;
    --plain|-p)   colour=0; shift ;;
    -C)           dir=${2:-.}; shift 2 ;;
    -*)           echo "diff-size: unknown option $1" >&2; exit 2 ;;
    *)            base=$1; shift ;;
  esac
done

root=$(git -C "$dir" rev-parse --show-toplevel 2>/dev/null) \
  || { echo "diff-size: not a git repository" >&2; exit 1; }

if [ -z "$base" ]; then
  base=$(git -C "$root" symbolic-ref --quiet --short refs/remotes/origin/HEAD 2>/dev/null)
  if [ -z "$base" ]; then
    for c in main master; do
      git -C "$root" rev-parse --verify --quiet "$c" >/dev/null && base=$c && break
    done
  fi
fi
[ -n "$base" ] || { echo "diff-size: could not determine base branch" >&2; exit 1; }

mb=$(git -C "$root" merge-base HEAD "$base" 2>/dev/null) \
  || { echo "diff-size: no merge-base with $base" >&2; exit 1; }

# Rows of "added<TAB>removed<TAB>path". Binary files have "-" for both counts.
rows=$(
  git -C "$root" -c core.quotepath=off diff --no-renames --numstat "$mb"
  git -C "$root" -c core.quotepath=off ls-files --others --exclude-standard |
  while IFS= read -r f; do
    counts=$(git -C "$root" diff --no-index --numstat -- /dev/null "$f" | cut -f1,2)
    printf '%s\t%s\n' "${counts:-0$(printf '\t')0}" "$f"
  done
)

printf '%s\n' "$rows" | awk -v mode="$mode" -v colour="$colour" \
  -v added_sgr="$(sgr "$ADDED_COLOUR")" -v removed_sgr="$(sgr "$REMOVED_COLOUR")" '
BEGIN { FS = "\t"; ESC = sprintf("%c", 27) }
NF >= 3 { n++; a[n] = $1; r[n] = $2; p[n] = $3 }

function suf(i, k,   parts, m, s, j) {
  m = split(p[i], parts, "/"); if (k > m) k = m
  s = parts[m - k + 1]
  for (j = m - k + 2; j <= m; j++) s = s "/" parts[j]
  return s
}
# Fewest trailing path components that make file i distinct from the others.
function depth(i,   m, k, j, ok) {
  m = split(p[i], tmp, "/")
  for (k = 1; k < m; k++) {
    ok = 1
    for (j = 1; j <= n; j++) if (j != i && suf(j, k) == suf(i, k)) { ok = 0; break }
    if (ok) return k
  }
  return m
}
function spaces(c,   s) { s = ""; while (c-- > 0) s = s " "; return s }
function left(s, w)  { return s spaces(w - length(s)) }
function right(s, w) { return spaces(w - length(s)) s }
function added(s)   { return colour ? ESC "[" added_sgr "m" s ESC "[0m" : s }
function removed(s) { return colour ? ESC "[" removed_sgr "m" s ESC "[0m" : s }

END {
  for (i = 1; i <= n; i++) {
    if (a[i] != "-") ta += a[i]
    if (r[i] != "-") tr += r[i]
  }
  if (mode == "total") { print added("+" ta + 0) " " removed("-" tr + 0); exit }
  if (n == 0) { print "No changes"; exit }

  for (i = 1; i <= n; i++) {
    name[i] = suf(i, depth(i))
    pa[i] = (a[i] == "-") ? "bin" : "+" a[i]
    pr[i] = (r[i] == "-") ? ""    : "-" r[i]
  }
  for (i = 1; i <= n; i++) {
    if (length(name[i]) > wn) wn = length(name[i])
    if (length(pa[i]) > wa) wa = length(pa[i])
    if (length(pr[i]) > wr) wr = length(pr[i])
  }
  for (i = 1; i <= n; i++) {
    print left(name[i], wn) "  " added(right(pa[i], wa)) "  " removed(right(pr[i], wr))
  }
}'
