#!/usr/bin/env bash
# Wait for the next release/YYYY-MM-DDTHHMMZ-name branch to come due. Run by .github/workflows/release.yml.
#   release_wait.sh            return once a branch is due, none is due within AHEAD, or MAX_WAIT seconds have passed
#   release_wait.sh handover   start a new run if another branch is due within AHEAD
# SKIP lists branches that already failed to publish ("<commit> <ref>" lines), so they can't hold up the others.
# A new push to such a branch changes its commit, and it is tried again.
set -euo pipefail
ahead=${AHEAD:-12 hours}      # longer than the longest gap seen between scheduled runs (10 hours)
max=${MAX_WAIT:-19200}        # 5 hours 20 minutes: GitHub stops a job at 6 hours
poll=${POLL:-60}
stamp() { date -u -d "$1" +%Y-%m-%dT%H%MZ; }

retry() {
  local i
  for i in 1 2 3 4 5; do timeout 60 "$@" && return; sleep "$((i * poll / 6))"; done
  return 1
}

# "<time> <commit> <ref>" for each release branch on GitHub now, earliest first, without those in SKIP.
# Asked afresh each time, so a branch added, renamed or deleted during the wait counts.
branches() {
  local refs
  refs=$(retry git ls-remote --heads origin 'refs/heads/release/*' | tr '\t' ' ') || return 1
  { grep -vxF -- "${SKIP:-}" <<<"$refs" || true; } |
    sed -nE 's#^([0-9a-f]+ refs/heads/release/([0-9]{4}-[0-9]{2}-[0-9]{2}T[0-9]{4}Z)-[A-Za-z0-9._-]+)$#\2 \1#p' | sort
}

if [[ ${1:-} == handover ]]; then
  next=$(branches)
  next=${next%% *}
  if [[ -n $next && ! $next > $(stamp "+$ahead") ]]; then
    echo "handing over: $next is due soon"
    retry gh workflow run release.yml --ref main -f skip="$SKIP"
  fi
  exit
fi

said=
while :; do
  if t=$(branches); then
    t=${t%% *}
    if [[ -z $t || $t > $(stamp "+$ahead") ]]; then echo "nothing due within $ahead (next: ${t:-none})"; break; fi
    if [[ ! $t > $(stamp now) ]]; then echo "due: $t"; break; fi
    if [[ $t != "$said" ]]; then echo "waiting for $t"; said=$t; fi
  else
    echo "could not reach GitHub, trying again"
  fi
  if (( SECONDS + poll > max )); then echo "waited long enough"; break; fi
  sleep "$poll"
done

# main and the release branches may have moved during the wait.
retry git fetch -q --prune origin '+refs/heads/*:refs/remotes/origin/*'
git reset -q --hard origin/main
