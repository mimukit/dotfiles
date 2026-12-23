---
name: shipkit
description: >-
  Take merged work to production and show what is not live yet, for any project with a deploy command, a deploy runbook, or version tags. Use when the user says "prepare a new release to deploy to production", "what's not deployed yet", "which projects need a deploy", "is this fix live", "walk me through the live checks", "get this fix to production now, without the rest", "roll back production", "cut a release", "what's the next version", "generate a changelog", or "/shipkit". It runs a project's own deploy skill as its runbook, so when both match, start with shipkit.
license: MIT
allowed-tools: Bash, Read, Write, Edit, AskUserQuestion, Skill
metadata:
  internal: false
---

# shipkit

## Pick the mode

- a bare `shipkit`, or a request to release and deploy → read [modes/ship.md](modes/ship.md), then follow it. It proposes once, waits for one go-ahead, then releases, deploys, and verifies. It also resumes a run that stopped part way.
- mode `status` or `status all` → read [modes/status.md](modes/status.md), then follow it. It shows what is not live, for this project or for every project beside it.
- mode `check` → read [modes/check.md](modes/check.md), then follow it. It says whether a change is live, and closes the live checks that need a person.
- mode `hotfix` → read [modes/hotfix.md](modes/hotfix.md), then follow it. It ships one fix without the other pending work.
- mode `rollback` → read [modes/rollback.md](modes/rollback.md), then follow it. It puts the last good deploy back.
- mode `release` or `release preview` → read [modes/release.md](modes/release.md), then follow it. It cuts the version, the changelog, the tag, and the GitHub release, and stops there.

## The runbook

**The project's runbook owns the commands, the gates, the approvals, and the documents of a deploy.** shipkit adds the order and the go-ahead around it. Look for it in this order, and take every match, because a project skill often names a second one to read first:

1. a project skill whose own job is the release or the deploy, under `.claude/skills/` or `.agents/skills/`;
2. `docs/runbook-deploy.md`, a deploy page under `docs/runbooks/`, or a "Releasing" section in `CONTRIBUTING.md`;
3. a deploy command: a `deploy:production` or `deploy` script, a `Makefile` target, or a CI workflow that deploys.

Read the runbook on `origin/<base>`, because a checkout can be behind. Where the runbook and a mode disagree, the runbook wins, except that the go-ahead below is never dropped. Never call the platform's own deploy command around a project's deploy command.

## Live

**Live means deployed.** The base branch is never evidence of what is live. The evidence is, in order: the newest `deploy-*` or `rollback-*` tag, a successful GitHub production deployment, then the newest release tag of a repo that has no deploy command. Name the evidence you used. With none, the live commit is unknown.

`pending.sh`, in this skill's directory, resolves the live commit and does the counting. Report its numbers and never recount by hand. It leaves out merge commits, so a project's dry run can print a higher number.

```sh
bash <skill-dir>/pending.sh [<repo>]              # one project
bash <skill-dir>/pending.sh --live <sha> [<repo>] # one project, when the platform names the live commit
bash <skill-dir>/pending.sh --all [<dir>]         # the repos beside this project's main checkout, or in <dir>
bash <skill-dir>/pending.sh --history [<repo>]    # the deploys, and the last good one
```

**Mark every deploy.** When a project's deploy command writes no tag of its own, shipkit writes an annotated `deploy-<UTC yyyymmdd-hhmm>` tag on the deployed commit once the smoke checks pass, and pushes it. A rollback gets `rollback-<UTC yyyymmdd-hhmm>`. Never move or delete either kind of tag.

## The go-ahead

**Nothing leaves the machine before the user approves the proposal.** That covers a pushed commit or tag, a release, a migration, a deploy, and a rollback. Fetches, reads, and the project's own dry runs need no approval. Read what a dry run does first: one that changes a database, a remote, or a secret store needs approval like any other command.

- A go-ahead is a message that comes after the proposal. The request that started the run is never one.
- It binds to the commit SHA in the proposal and covers each listed command once. A new commit, a changed command, or a failed command ends it: show what differs and ask again. Two differences are part of the plan: the release commit that the run itself adds on top of that SHA, and the time in a tag name.
- Name each migration in the question itself. When the runbook wants a separate yes for something, such as a migration, ask that as its own question in the same message. An answer that does not cover it leaves it unapproved.
- A run with nobody to answer stops at the proposal.
- Report a missing credential or environment value by its key name. Never print a value. When the host blocks a read of a secret file, respect that and list the check as not run.
