## Mode: `hotfix`

A hotfix ships one fix from the live commit, so the other work on the base stays where it is.

### 1. Decide whether it needs a branch

Run `pending.sh`. With the verdict `LIVE`, or with nothing pending except this fix, the base is already what is live: put the fix on the base the normal way, and run `ship`. With the verdict `UNKNOWN`, resolve the live commit first, because a branch from the wrong commit ships the wrong code.

### 2. Branch from the live commit

Use the runbook's hotfix steps when it has them. Otherwise create a `hotfix-<slug>` branch at the live commit, in its own worktree. **gitkit** owns the worktree path and its setup, and takes the live commit in place of its hotfix base. Without gitkit, run `git worktree add -b hotfix-<slug> <path> <live-sha>`. A new worktree lacks the gitignored files that a deploy reads. Link the ones the runbook names, and remove each link before you remove the worktree.

This step is done when the branch exists and its HEAD is the live commit.

### 3. Put only the fix on it

- **The fix is already on the base** → `git cherry-pick -x <sha>` for each of its commits. When a pick conflicts because the fix needs other pending work, stop. Name that work, and offer to write a smaller fix.
- **The fix is not written yet** → write it here, with a test that fails without it. Use **implementkit** when it is installed. When the cause is not known, stop and find it first, with **debugkit** when it is installed.

Run the project's test and build gate. When neither a test nor a smoke check fails on the old code, write down one check that does, and use it after the deploy. Then print `git log --oneline <live-sha>..HEAD`. This step is done when that list holds only the fix, and the gate passes.

### 4. Propose and ship

Follow [ship.md](ship.md) from its preflight, with these differences:

- The commit to ship is the head of the hotfix branch. Read the hotfix branch wherever ship.md or release.md says the base, in the sync check, the check before the push, and the refusal of another HEAD. An unpushed branch is not a blocker: its push goes into the proposal.
- When CI must run on the branch before the proposal can show a result, ask for that push on its own, and say that it deploys nothing.
- When CI runs only on pull requests, open one from the hotfix branch into the base.
- The version is a patch release, made on the hotfix branch. When the user cannot wait for a release, propose the deploy without one, if the runbook allows that.
- The proposal names the pending work that stays behind, and the return of the fix to the base, so one go-ahead covers both.

### 5. Bring the fix back to the base

**The next deploy from the base undoes the fix until the base holds it.** Do this after the smoke checks and the deploy tag, and before the checks that need a person. Follow the project's rule for this. Without one, merge the hotfix branch into the base with a merge commit, because a rebase would rewrite the commit that the tags name. Use a pull request when the base is protected. In a conflict on the version or the changelog, keep both changelog entries and the higher version. Stop and ask on any other conflict.

This step is done when `git merge-base --is-ancestor <deployed-sha> origin/<base>` succeeds, and `pending.sh` counts the other pending work and not the fix. When the return waits on a pull request, it is done when that pull request is open.

### 6. Hand off

- **What changed.** Name the fix, the version, and the live checks with their results. Give the number of commits that stayed behind.
- **Where it landed.** Give the deploy tag, the release URL, and the branch and its worktree. Say whether the fix is on the base.
- **Next.** Crown one move. While the fix is not on the base, crown the merge of its pull request, with **mergekit** when it is installed, otherwise `gh pr merge --merge`. After that, crown the removal of the worktree, the local branch, and the branch on `origin`, with **gitkit** `clean` when it is installed, otherwise `git worktree remove`, `git branch -d`, and `git push origin --delete`.
