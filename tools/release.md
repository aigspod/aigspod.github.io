# Timed releases

Push a commit to a branch named for when it should go live (UTC), and GitHub puts it on `main` after that time:

    git checkout -b release/2026-12-18T1330Z-ep036 origin/main
    # commit the feed entry, cover and thumbnail
    git push origin release/2026-12-18T1330Z-ep036

- GitHub is asked to run `.github/workflows/release.yml` every half hour but starts it only about four times a day. So a run that finds a
  release due within 12 hours waits for it, and the episode should be on the site a few minutes after the time in the name. Pushing a release
  branch starts a run too.
- GitHub stops a job after 6 hours, so a wait hands over to a new run every 5 hours 20 minutes. Runs marked "cancelled" while another waits are normal.
- If GitHub starts no run in the 12 hours before a release, it goes out late, at the next run.
- Publish now: rename the branch to a time that has passed. If no run is waiting, also use Actions → release → Run workflow.
- Finish the branch before you push it: one whose time has passed goes live within minutes.
- A waiting run keeps the workflow and wait script it started with. After changing either, cancel the run and start a new one.
- Change the time: rename the branch. Cancel: delete the branch.
- A branch that conflicts with `main` or breaks `feed.xml` is left alone and the run fails; fix the branch and push again. The others still go out.
- The repo is public, so a waiting branch can be read by anyone who looks.
- GitHub turns scheduled workflows off after 60 days without activity in the repo. The Actions tab has a button to turn it back on.

To queue an episode behind one that isn't out yet, start its branch from the earlier episode's branch. When its time comes, the commits already on main
are dropped (`--empty=drop`, git 2.45 or newer) and only the new episode is added.
The later branch carries the earlier episode, so if you postpone or cancel the earlier one, rebuild the later branch on `origin/main`.
