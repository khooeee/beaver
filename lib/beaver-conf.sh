# Reads a project's merge settings from the beaver.conf committed at its root
# on the default branch, as of the last fetch. Source it after gh-common.sh.
#
# The file uses git config syntax:
#
#   [merge]
#       autoMerge = true
#       adminMerge = true
#
# Reading the default branch rather than a pull request's branch means a pull
# request cannot turn a setting on for itself, and the main worktree's current
# branch does not matter. A missing file, key or invalid value counts as unset.

# Prints true, false, or unset.
# Usage: merge_setting <project dir> <autoMerge|adminMerge>
merge_setting() {
  local base blob
  base=$(default_branch "$1" 2>/dev/null) || { echo unset; return; }
  blob="refs/remotes/origin/$base:beaver.conf"
  git -C "$1" cat-file -e "$blob" 2>/dev/null || { echo unset; return; }
  git -C "$1" config --blob "$blob" --get --bool "merge.$2" 2>/dev/null || echo unset
}
