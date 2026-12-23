## Mode: `rollback`

Production is broken while this runs, so keep it short: read, propose, wait, act.

### 1. Find the last good deploy

```sh
bash <skill-dir>/pending.sh --history
```

It names the rollback target and the migrations that stay applied. It never offers a deploy that was rolled back before. **When the bad deploy left no tag**, because its smoke checks failed, the target is the `live now` row instead. With no deploy tag, read the deploy list on the platform. When the user names a version, use that one.

Then read the runbook's rollback section when it has one, and ask what broke when the user has not said it. This step is done when you can name the live commit, the target commit, and the commands.

### 2. Check that a rollback helps

- **A migration stays applied.** Read its SQL. When the deploy command runs no migrations, say that you cannot tell whether it ran. When it dropped or renamed something that the target's code uses, a code rollback fails too. Say so, and crown a fix forward with `hotfix`.
- **The cause may sit outside the code**: an environment value, a third-party account, or a provider outage. When the evidence points there, say it before you propose.
- **A published package cannot come back.** For a registry release, propose a deprecation of the bad version and a new patch release.

### 3. Propose

Print the live version, the target version, and the work that goes offline with it. List what the rollback does not undo: each migration by name, data written since the deploy, messages already sent, and the spent version number. List every command, the `rollback-*` tag included. Ask for the go-ahead under [The go-ahead](../SKILL.md#the-go-ahead) rules, and stop. A data restore is never part of this proposal. It loses writes, so it needs its own question and the runbook's own steps.

### 4. Roll back

Fetch, then run `pending.sh --history` again. When the live commit is not the one in the proposal, stop and ask.

Use the first that exists: the runbook's rollback commands, the platform's own rollback to the target's version, or the project's deploy command run in a separate worktree at the target commit. That worktree lacks the gitignored files that a deploy reads, so link the ones the runbook names. Remove the links and then the worktree at the end. Take every service that the bad deploy changed.

Then run the [smoke checks](check.md#3-smoke-checks). When they pass, mark the restored commit:

```sh
tag="rollback-$(date -u +%Y%m%d-%H%M)"
git tag -a "$tag" -m "Rolled back from <bad version> to <target version>: <reason>" -m "Bad-commit: <full sha that was live>" <target-sha> && git push origin "$tag"
```

`pending.sh` reads the `Bad-commit:` line. It answers `HOLD` until a revert or a fix lands on the base.

This step is done when the smoke checks pass, and `pending.sh` names the target commit as live. When a check fails, write no tag, report what is live now for each service, and ask.

### 5. Hand off

- **What changed.** Name the version that is live again, the work that is offline, and each migration that stays applied.
- **Where it landed.** Give the `rollback-*` tag and the smoke check results.
- **Next.** Crown the repair of the base, because the bad commit is still on it and the next deploy ships it again. Name the commit, and propose `git revert <sha>`, or a fix, before the next `shipkit`. **Keep each migration file that already ran**: a plain revert deletes it, so use `git revert --no-commit <sha>` and restore those files before the commit. When nobody knows which commit is bad, crown finding it, with **debugkit** when it is installed.
