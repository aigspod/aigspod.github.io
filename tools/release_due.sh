#!/usr/bin/env bash
# Put every due release/YYYY-MM-DDTHHMMZ-name branch on main, oldest first. Run by .github/workflows/release.yml.
# A branch that conflicts or breaks feed.xml is left alone, main is untouched, and the run fails so someone hears about it.
set -euo pipefail
now=${NOW:-$(date -u +%Y-%m-%dT%H%MZ)}
out=${GITHUB_OUTPUT:-/dev/null}
git config user.name 'github-actions[bot]'
git config user.email '41898282+github-actions[bot]@users.noreply.github.com'
failed=0
while read -r ref; do
  b=${ref#origin/}
  if [[ ! $b =~ ^release/([0-9]{4}-[0-9]{2}-[0-9]{2}T[0-9]{4}Z)-[A-Za-z0-9._-]+$ ]]; then
    echo "bad name, skipped: $b"; failed=1; continue
  fi
  if [[ ${BASH_REMATCH[1]} > $now ]]; then echo "not due: $b"; continue; fi
  start=$(git rev-parse HEAD)
  if git cherry-pick --empty=drop "$start..$ref" \
     && python3 -c "import xml.dom.minidom as x; x.parse('feed.xml')" \
     && git push origin HEAD:main; then
    echo "published: $b"; echo 'published=true' >> "$out"
    git push origin --delete "$b" || failed=1
  else
    echo "FAILED, left alone: $b"; failed=1
    git cherry-pick --abort 2>/dev/null || true
    git reset -q --hard "$start"
  fi
done < <(git for-each-ref --sort=refname --format='%(refname:short)' 'refs/remotes/origin/release/')
exit $failed
