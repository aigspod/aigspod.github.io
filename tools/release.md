# Timed releases

Push a commit to a branch named for when it should go live (UTC), and GitHub puts it on `main` after that time:

    git checkout -b release/2026-12-18T1330Z-ep036 origin/main
    # commit the feed entry, cover and thumbnail
    git push origin release/2026-12-18T1330Z-ep036

- `.github/workflows/release.yml` looks twice an hour (minutes 7 and 37). GitHub often starts scheduled runs late, so expect the release
  up to an hour or so after the time in the name.
- Publish now: Actions → release → Run workflow (only branches whose time has passed).
- Change the time: rename the branch. Cancel: delete the branch.
- A branch that conflicts with `main` or breaks `feed.xml` is left alone and the run fails; fix the branch and push again.
- The repo is public, so a waiting branch can be read by anyone who looks.
- GitHub turns scheduled workflows off after 60 days without activity in the repo. The Actions tab has a button to turn it back on.

To queue an episode behind one that isn't out yet, start its branch from the earlier episode's branch. When its time comes, the commits already on main
are dropped (`--empty=drop`, git 2.45 or newer) and only the new episode is added.
