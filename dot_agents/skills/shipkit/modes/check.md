## Mode: `check`

`check` reads production and changes nothing in it.

### 1. Name what is live

Run `pending.sh`, and keep the live commit and its evidence. A question about one change goes to the next step. A bare `check` goes to [Smoke checks](#3-smoke-checks).

### 2. Is this change live?

Turn the change into commits first: a SHA as given, a pull request through its merge commit, an issue through the pull request that closed it, and a description through `git log --grep` or the diff. When two candidates fit, name both and ask.

```sh
git merge-base --is-ancestor <sha> <live> && echo live   # the commit itself is live
git cherry <live> <sha> <sha>^                           # a line that starts with "-" means a copy of it is live
```

Answer with one of three results, and name the evidence:

- **Live since** the oldest deploy tag that holds it (`git tag --contains <sha> --list 'deploy-*' --sort=creatordate`). For a copy, use the SHA of the copy, which `git log <live> --grep <sha>` finds when `cherry-pick -x` made it.
- **Not live.** Name where it is: on the base and in the next deploy, on an open pull request, or on a branch.
- **Unknown**, when no source names the live commit.

**A live commit can still fail for the user.** A fix can depend on an environment value, a migration, a cache, or a third-party account. When the user reports that a live fix does not work, name the dependency to look at, and check it when a read-only command can. This step is done when the change has one of the three results. Then go to the hand-off, and run the checks below only when the user asked whether the change works.

### 3. Smoke checks

Run the checks the runbook lists again. Without a list, request the public URL of each deployed app, and compare the status and one expected piece of text. Send only requests that read. This step is done when each URL has a pass or a fail with its status code.

### 4. Checks that need a person

Collect the checks that you cannot do, because they need a login, a payment, a real message, or a device. Take them from the runbook, from the QA plans in `docs/qa/` for the shipped work, and from each feature and fix in the live version that a user can see. Name a change that shows nothing on screen, and leave it out. Do in a browser the ones that need none of those, when a browser tool is available.

Then go through the rest **one at a time**. Give the page, the action, and the expected result, and warn when the action reaches a real customer or moves real money. Wait for the answer, and record **pass**, **fail**, or **not done**. Stop when the user says so, and record the rest as not done.

This step is done when every collected check has one of the three results.

### 5. Hand off

- **What changed.** Say that production did not change. Give the answer to the user's question first, then a table of the checks with their results.
- **Where it landed.** Name the live version, its deploy tag, and the URLs you requested. The reply is the only record of the results.
- **Next.** Crown one move. After a failed check on something that worked before this deploy, crown `shipkit rollback`. After any other failed check, crown `shipkit hotfix` when the cause is known, or **debugkit** when it is installed, otherwise finding the cause first. For a change that is not live, crown `shipkit`. When everything passed, say that there is no next step.
