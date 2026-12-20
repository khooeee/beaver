# Decides whether `gh-merge --auto` merges a pull request now. Agents run it
# right after opening or updating one. Source it after gh-common.sh,
# beaver-conf.sh and gh-admin-merge.sh.
#
# Merges only when the project's beaver.conf sets autoMerge = true and nothing
# needs the user first. Otherwise reports "HELD: <url>: <reason>" and leaves
# the pull request open. A hold is not a failure. It holds when:
# - autoMerge is not true;
# - the pull request is a draft, or a reviewer requested changes;
# - the main worktree has its branch checked out, so the user is trying it;
# - a check failed or is still running.

AUTO_FLAG=0

held() { say "HELD: $1: $2"; }

# Returns 0 to merge now. Otherwise reports why and returns 1.
# Usage: auto_merge_ready <dir> <number> <url> <branch> <review> <draft>
auto_merge_ready() {
  local dir=$1 num=$2 url=$3 branch=$4 review=$5 draft=$6 buckets
  if [[ $(merge_setting "$dir" autoMerge) != true ]]; then
    held "$url" "autoMerge is off in $(basename "$dir")'s beaver.conf"; return 1
  fi
  if [[ $draft == true ]]; then held "$url" "it is a draft"; return 1; fi
  if [[ $review == CHANGES_REQUESTED ]]; then held "$url" "a reviewer requested changes"; return 1; fi
  if [[ $(git -C "$dir" branch --show-current) == "$branch" ]]; then
    held "$url" "it is checked out in the main worktree"; return 1
  fi
  if ! buckets=$(check_buckets "$dir" "$num"); then
    held "$url" "could not read its checks: $(last_err)"; return 1
  fi
  case $'\n'$buckets$'\n' in
    *$'\n'fail$'\n'*|*$'\n'cancel$'\n'*) held "$url" "a check failed"; return 1 ;;
    *$'\n'pending$'\n'*) held "$url" "checks are still running"; return 1 ;;
  esac
}
