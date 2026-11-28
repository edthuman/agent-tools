#!/usr/bin/env bash
# Claude Code status line segment: branch name on the left, "+added -removed"
# for the branch on the right. Reads the session JSON on stdin. Prints nothing
# outside a git repository.
#
# Usage: statusline.sh

input=$(cat)
dir=$(printf '%s' "$input" | jq -r '.workspace.current_dir // .cwd // empty')
dir=${dir:-.}

git -C "$dir" rev-parse --git-dir >/dev/null 2>&1 || exit 0

branch=$(git -C "$dir" branch --show-current)
[ -n "$branch" ] || branch=$(git -C "$dir" rev-parse --short HEAD 2>/dev/null)

diff=$("$(dirname "$0")/diff-size.sh" -C "$dir" --total) || exit 0
plain=$(printf '%s' "$diff" | sed $'s/\033\\[[0-9;]*m//g')

# Keep width in sync with usage-tracker/statusline.sh
# Shorten the branch name if it won't fit
width=$(( ${COLUMNS:-80} - 4 ))
room=$(( width - ${#plain} - 1 ))
if (( room < 2 )); then
  branch=""
elif (( ${#branch} > room )); then
  branch="${branch:0:room-1}…"
fi

gap=$(( width - ${#branch} - ${#plain} ))
(( gap < 1 )) && gap=1
printf '%s%*s%s\n' "$branch" "$gap" "" "$diff"
