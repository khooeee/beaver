# Shared helpers for Beaver's bin/gh-* scripts. Source it; do not run it.
# Output contract: one plain line per action; anything that needs judgment
# is reported with "LEFT:" and makes the script exit 1.
# Compatible with macOS's bash 3.2.

set -uo pipefail

BEAVER_ROOT=${BEAVER_ROOT:-$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd -P)}
WORKTREES=$(cd "$BEAVER_ROOT" && pwd -P)/worktrees
TMP=$(mktemp)
trap 'rm -f "$TMP"' EXIT
STATUS=0

say() { printf '%s\n' "$*"; }
left() { printf 'LEFT: %s\n' "$*"; STATUS=1; }
last_err() { grep -v '^[[:space:]]*$' "$TMP" | tail -n 1; }
realdir() { (cd "$1" 2>/dev/null && pwd -P) || printf '%s\n' "$1"; }

# Prints the calling script's header comment.
usage() {
  awk 'NR > 1 && /^#/ { sub(/^# ?/, ""); print; next } NR > 1 { exit }' "$0"
  exit "${1:-0}"
}

# Prints the real path of a project under projects/, given its name or the
# owner/repo its origin remote points at. Beaver itself is "beaver", unless a
# project has that name.
project_dir() {
  local d url
  if [[ $1 != */* ]]; then
    if [[ -n $1 && $1 != . && $1 != .. && -d $BEAVER_ROOT/projects/$1 ]]; then realdir "$BEAVER_ROOT/projects/$1"
    elif [[ $1 == beaver ]]; then realdir "$BEAVER_ROOT"
    else return 1; fi
    return
  fi
  for d in "$BEAVER_ROOT"/projects/*/ "$BEAVER_ROOT"/; do
    url=$(git -C "$d" remote get-url origin 2>/dev/null) || continue
    case ${url%.git} in *[:/]"$1") realdir "$d"; return ;; esac
  done
  return 1
}

# Prints "<project dir>\t<number>" for "<project>#<n>" or a GitHub PR URL.
resolve_pr() {
  local arg=$1 dir num repo
  case $arg in
    https://github.com/*/pull/*)
      repo=${arg#https://github.com/}; repo=${repo%%/pull/*}
      num=${arg##*/pull/}; num=${num%%[/?#]*} ;;
    *'#'*) repo=${arg%%#*}; num=${arg##*#} ;;
    *) return 1 ;;
  esac
  [[ $num =~ ^[0-9]+$ ]] && dir=$(project_dir "$repo") && [[ -n $dir ]] || return 1
  printf '%s\t%s\n' "$dir" "$num"
}

default_branch() {
  local b
  if b=$(git -C "$1" symbolic-ref --short refs/remotes/origin/HEAD 2>/dev/null); then
    printf '%s\n' "${b#origin/}"
  else
    (cd "$1" && gh repo view --json defaultBranchRef -q .defaultBranchRef.name)
  fi
}

# Paths of worktrees that have <branch> checked out.
worktrees_on() {
  git -C "$1" worktree list --porcelain |
    awk -v ref="refs/heads/$2" '/^worktree /{p=substr($0,10)} $0=="branch " ref {print p}'
}

tracked_changes() { [[ -n $(git -C "$1" status --porcelain --untracked-files=no 2>/dev/null) ]]; }

# Removes a linked worktree if it is one of Beaver's and is clean.
# Reports and returns 1 otherwise.
remove_beaver_worktree() {
  local dir=$1 wt=$2 real changes
  real=$(realdir "$wt")
  if [[ $real != "$WORKTREES"/* ]]; then
    left "worktree $wt is outside Beaver's worktrees; left it"; return 1
  elif ! changes=$(git -C "$real" status --porcelain 2>"$TMP"); then
    left "could not inspect worktree $wt: $(last_err)"; return 1
  elif [[ -n $changes ]]; then
    left "worktree $wt has uncommitted changes; left it"; return 1
  elif git -C "$dir" worktree remove "$wt" 2>"$TMP"; then
    say "removed worktree $wt"
  else
    left "could not remove worktree $wt: $(last_err)"; return 1
  fi
}

# Says how far a local branch is from another ref (default: its upstream).
report_divergence() {
  local other=${3:-$2@\{upstream\}} counts ahead behind
  counts=$(git -C "$1" rev-list --left-right --count "refs/heads/$2...$other" 2>/dev/null) || return 0
  IFS=$'\t' read -r ahead behind <<<"$counts"
  if [[ $ahead != 0 || $behind != 0 ]]; then
    say "local $2 is $ahead ahead and $behind behind ${other#refs/remotes/}"
  fi
}
