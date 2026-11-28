# Diff Size

Lines added and removed on your current branch, compared with the branch it was created from, as a command and as a line in Claude Code's status line.

```
$ diffs
a/index.ts    +2  -1
b/index.ts    +1  -0
new.txt       +3  -0
```

## Requirements

- **bash** (3.2+)
- **git**
- **jq** (status line only)

## True Colour

The added and removed counts are coloured with hex values, so your terminal will need to support true colour (24-bit RGB) to show them as intended. Terminals without true colour may show different colours or simply ignore the colours set.

## Installation

From the `diff-size/` folder:

```
./install.sh
```

This symlinks `diffs` into `~/.local/bin` (override with `DIFFS_INSTALL_DIR`). The symlink points at this repo, so `git pull` updates it. If `~/.local/bin` isn't on your `PATH`, the installer tells you what to add. Re-running it is safe.

## Arguments

```
diffs [--by-file | --total] [--plain | -p] [-C DIR] [BASE]
```

| Argument | Description |
|----------|-------------|
| `--by-file` | One line per file. This is the default |
| `--total` | Total across all files, as one line, e.g. `+12 -3` |
| `--plain`, `-p` | Plain text, with no colour. Colours are escape codes that clutter the text when you pipe or redirect the output, e.g. `diffs -p > changes.txt` |
| `-C DIR` | Run as if started in `DIR` |
| `BASE` | Branch to compare against. Defaults to `origin/HEAD`, then `main`, then `master` |

Files are shown by name only. If two changed files share a name, enough of their path is shown to tell them apart.

## Status line

`diff-size/statusline.sh` prints the branch name on the left and the combined `+added -removed` on the right, lining up with the usage bars. It prints nothing outside a git repository, and shortens the branch name if the terminal is narrow.

Claude Code only runs one `statusLine` command, so to show it alongside the usage bars you should chain the two in your `settings.json`. Each script reads the session JSON from stdin, so capture it once and pass it to both, replacing <PROJECT_ROOT> with the path to this repo:

```json
{
  "statusLine": {
    "type": "command",
    "command": "bash -c 'in=$(cat); echo \"$in\" | <PROJECT_ROOT>/usage-tracker/statusline.sh \"SESSION:Context\"; echo \"$in\" | <PROJECT_ROOT>/diff-size/statusline.sh'"
  }
}
```

Lines appear in the order the commands are written.

### Scope

The scope of the `settings.json` file you add the command to dictates which projects show the status line. Add it to a global `.claude/settings.json` to show it in all Claude Code sessions, or to a project's `.claude/settings.json` or `.claude/settings.local.json` to limit it to that project.

> [!NOTE]
> Where multiple `settings.json` files pointing to a project have `statusLine` commands set — the most specific one is used.

## How it works

`diff-size.sh` compares your working folder with the point where the current branch diverged from the base branch (`git merge-base`), and counts:
- committed changes
- uncommitted changes to tracked files
- new files that aren't gitignored

Binary files are listed as `bin` and not counted.

Renamed files are shown as `old_name > new_name` and only the lines that actually changed are counted, so moving a file doesn't inflate the totals. Renames are detected the way git detects them: the file has to be at least about half unchanged, and a move only counts once the new file is staged (`git add`). Until then it shows as a deleted file plus a new one, as it does in `git status`.

`diffs` and the status line both use `diff-size.sh`, so their figures always match.

## Customisation

### Colours

The colours of the added and removed counts are set at the top of `diff-size.sh`:

```bash
ADDED_COLOUR="3fb950"
REMOVED_COLOUR="f85149"
```

Each is a hex RGB value without the leading `#`. Changes apply to both `diffs` and the status line.
