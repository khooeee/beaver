# Decides whether gh-merge merges a pull request with --admin, which bypasses
# branch protection. Source it after gh-common.sh.
#
# - `gh-merge --admin`: always admin-merge; the user asked for it.
# - beaver.adminMerge=true in the project's git config: admin-merge only when
#   no reviewer requested changes and no check failed or is still running.
#   Otherwise report LEFT and do not merge.
# - Otherwise: a normal merge.
#
# Set the default with: git -C projects/<project> config beaver.adminMerge true

ADMIN_FLAG=0 ADMIN_ARG=""

# Sets ADMIN_ARG to "--admin" or "". Reports LEFT and returns 1 if the pull
# request must not be merged yet.
# Usage: choose_admin <dir> <number> <url> <review decision>
choose_admin() {
  local dir=$1 num=$2 url=$3 review=$4 buckets
  ADMIN_ARG=""
  if (( ADMIN_FLAG )); then ADMIN_ARG=--admin; return 0; fi
  [[ $(admin_setting "$dir") == true ]] || return 0
  if [[ $review == CHANGES_REQUESTED ]]; then
    left "did not merge $url: a reviewer requested changes"; return 1
  fi
  if ! buckets=$(check_buckets "$dir" "$num"); then
    left "did not merge $url: could not read its checks: $(last_err)"; return 1
  fi
  case $'\n'$buckets$'\n' in
    *$'\n'fail$'\n'*|*$'\n'cancel$'\n'*) left "did not merge $url: a check failed"; return 1 ;;
    *$'\n'pending$'\n'*) left "did not merge $url: checks are still running"; return 1 ;;
  esac
  ADMIN_ARG=--admin
}

# Prints true, false, or unset.
admin_setting() { git -C "$1" config --get --bool beaver.adminMerge 2>/dev/null || echo unset; }

# Prints one bucket (pass, fail, pending, skipping, cancel) per check on the
# pull request. gh exits non-zero when checks fail or are pending.
check_buckets() {
  local out
  out=$(cd "$1" && gh pr checks "$2" --json bucket -q '.[].bucket' 2>"$TMP")
  if [[ -n $out ]]; then printf '%s\n' "$out"
  elif grep -q 'no checks reported' "$TMP"; then return 0
  else [[ -z $(last_err) ]]; fi
}

# Explains a normal merge that failed for want of an approving review.
# Usage: review_hint <dir> <review decision>
review_hint() {
  [[ $2 == REVIEW_REQUIRED ]] || return 0
  printf '; it needs an approving review (beaver.adminMerge is %s for this project)' "$(admin_setting "$1")"
}
