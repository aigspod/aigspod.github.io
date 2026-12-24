#!/usr/bin/env bash
# Put every due release/YYYY-MM-DDTHHMMZ-name branch on main, oldest first. Run by .github/workflows/release.yml.
# A branch that conflicts or breaks feed.xml is left alone, main is untouched, and the run fails so someone hears about it.
set -euo pipefail
now=${NOW:-$(date -u +%Y-%m-%dT%H%MZ)}
out=${GITHUB_OUTPUT:-/dev/null}
git config user.name 'github-actions[bot]'
git config user.email '41898282+github-actions[bot]@users.noreply.github.com'
failed=0
bad=   # "<commit> <ref>" of each branch that failed or could not be deleted, for release_wait.sh handover

# main can move between the fetch and the push: then start again from the new main.
publish() {
  local start i
  for i in 1 2 3; do
    start=$(git rev-parse HEAD)
    if ! { git cherry-pick --empty=drop "$start..$1" \
           && python3 -c "import xml.dom.minidom as x; x.parse('feed.xml')"; }; then break; fi
    if git push origin HEAD:main; then return 0; fi
    echo "push refused (try $i)"
    git fetch -q origin main || true
    git reset -q --hard origin/main
  done
  git cherry-pick --abort 2>/dev/null || true
  git reset -q --hard "$start"
  return 1
}

while read -r ref; do
  b=${ref#origin/}
  if [[ ! $b =~ ^release/([0-9]{4}-[0-9]{2}-[0-9]{2}T[0-9]{4}Z)-[A-Za-z0-9._-]+$ ]]; then
    echo "bad name, skipped: $b"; failed=1; continue
  fi
  if [[ ${BASH_REMATCH[1]} > $now ]]; then echo "not due: $b"; continue; fi
  sha=$(git rev-parse "$ref")
  if publish "$ref"; then
    echo "published: $b"; echo 'published=true' >> "$out"
    # the lease keeps a branch that was pushed again in the meantime
    git push --force-with-lease="$b:$sha" origin ":refs/heads/$b" || { failed=1; bad+="$sha refs/heads/$b"$'\n'; }
  else
    echo "FAILED, left alone: $b"; failed=1
    bad+="$sha refs/heads/$b"$'\n'
  fi
done < <(git for-each-ref --sort=refname --format='%(refname:short)' 'refs/remotes/origin/release/')
{ echo 'tried=true'; echo 'bad<<END'; printf %s "$bad"; echo END; } >> "$out"
exit $failed
