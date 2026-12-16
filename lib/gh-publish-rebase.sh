# Force-pushes a branch that a Beaver script just rebased in a project's main
# worktree, so its pull request on GitHub matches the local copy.
# Source it after gh-common.sh; used by gh-merge and gh-checkout.
#
# Pushes only when all of these hold; otherwise it says why and leaves origin:
# - the branch now sits on the base, so a failed rebase never pushes
# - the branch heads an open pull request from origin that you authored
# - before the rebase, the local branch already had every commit on origin
#   (compared by content), so the push cannot drop anyone else's work
# - origin has not moved since the last fetch (--force-with-lease)
#
# Usage: publish_rebase <dir> <branch> <local tip before rebase> <base ref>
publish_rebase() {
  local dir=$1 branch=$2 pre=$3 base_ref=$4 remote_ref remote mine missing
  remote_ref=refs/remotes/origin/$branch
  remote=$(git -C "$dir" rev-parse -q --verify "$remote_ref") || { say "no origin/$branch; nothing pushed"; return 0; }
  [[ $(git -C "$dir" rev-parse "refs/heads/$branch") != "$remote" ]] || return 0
  if ! git -C "$dir" merge-base --is-ancestor "$base_ref" "refs/heads/$branch"; then
    report_divergence "$dir" "$branch" "$remote_ref"; return 0
  fi

  if ! mine=$(cd "$dir" && gh pr list --head "$branch" --author @me --state open \
      --json isCrossRepository -q '[.[] | select(.isCrossRepository | not)] | length' 2>"$TMP"); then
    left "could not look up the pull request for $branch: $(last_err); not pushed"; return
  fi
  if [[ $mine == 0 ]]; then
    say "local $branch is rebased but not pushed: it is not your open pull request"; return
  fi

  if ! missing=$(git -C "$dir" rev-list --count --cherry-pick --right-only \
      "$pre...$remote" "^$base_ref" 2>"$TMP"); then
    left "could not compare $branch with origin/$branch: $(last_err); not pushed"; return
  fi
  if [[ $missing != 0 ]]; then
    left "origin/$branch has $missing commit(s) that local $branch lacks; not pushed"; return
  fi

  if git -C "$dir" push -q --force-with-lease="refs/heads/$branch:$remote" \
      origin "refs/heads/$branch:refs/heads/$branch" 2>"$TMP"; then
    say "force-pushed rebased $branch to origin"
  else
    left "could not push $branch: $(last_err)"
  fi
}
