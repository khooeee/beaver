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
# - a check failed, is still running, or has not started yet.

AUTO_FLAG=0

held() { say "HELD: $1: $2"; }

# True when a workflow on origin/<ref> runs for pull requests. GitHub takes a
# few seconds to list a new pull request's checks, so an empty list can mean
# they have not started yet. Reads the ref as of the last fetch or push.
# Usage: checks_pull_requests <dir> <ref>
checks_pull_requests() {
  git -C "$1" grep -qE \
    "^[[:space:]]*(on:.*[^[:alnum:]_]|-[[:space:]]*)?[\"']?pull_request(_target)?([^[:alnum:]_]|\$)" \
    "refs/remotes/origin/$2" -- .github/workflows 2>/dev/null
}

# Returns 0 to merge now. Otherwise reports why and returns 1.
# Usage: auto_merge_ready <dir> <number> <url> <branch> <review> <draft>
auto_merge_ready() {
  local dir=$1 num=$2 url=$3 branch=$4 review=$5 draft=$6 buckets base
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
  # Also read the default branch, so a pull request cannot drop its own checks.
  base=$(default_branch "$dir" 2>/dev/null)
  if [[ -z $buckets ]] &&
     { checks_pull_requests "$dir" "$base" || checks_pull_requests "$dir" "$branch"; }; then
    held "$url" "its checks have not started yet"; return 1
  fi
}
