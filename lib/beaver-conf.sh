# Reads a project's merge settings from the beaver.conf at the root of its main
# worktree. Source it after gh-common.sh.
#
# The file uses git config syntax:
#
#   [merge]
#       autoMerge = true
#       adminMerge = true
#
# It reads the file on disk, not the copy on GitHub, so a project can keep an
# uncommitted or gitignored beaver.conf. The file is whatever the main
# worktree's current branch and local edits make it. A missing file, key or
# invalid value counts as unset.

# Prints true, false, or unset.
# Usage: merge_setting <project dir> <autoMerge|adminMerge>
merge_setting() {
  git config --file "$1/beaver.conf" --get --bool "merge.$2" 2>/dev/null || echo unset
}
