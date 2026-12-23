## Mode: `ship`, the bare run

### 1. Read the runbook and the state

Find [the runbook](../SKILL.md#the-runbook) and read all of it. Write down its release command, its deploy command, the dry run of each, the approvals that happen outside this session (a GitHub environment, for example), the flags only the user may choose, and the documents it wants with a release.

Then run `pending.sh` and route on the verdict:

| Verdict | Do this |
|---|---|
| `DEPLOY` | Go on. |
| `STUCK` | Resume, as [Resume a stopped run](#resume-a-stopped-run) says. |
| `HOLD` | Stop. The base still ships the work that was rolled back. Hand off with the repair as the next move. |
| `MINOR` | Say that no user sees a difference. Go on only when the user asked to ship anyway. |
| `LIVE` | Say so, and hand off. |
| `UNKNOWN` | Resolve the live commit through the runbook or the platform. When this is the first deploy, say so, and follow the runbook's first-deploy steps. |

This step is done when you can name the release command, the deploy command, the live commit, and the state, or can name which one does not exist.

#### Resume a stopped run

Look for a run that stopped part way before you start a new one, whatever the verdict. Take the first that matches:

1. **A release or deploy workflow is still running, or waits for an approval** (`gh run list`). Report its URL and what it waits for. Never start a second one beside it.
2. **A deploy tag exists only locally, or the runbook has a way to read the live commit and it is newer than the deploy tag.** The deploy is live and its mark is missing. Run the smoke checks, then propose the tag alone.
3. **A release commit has no tag, or its tag has no GitHub release** in a project that publishes them. `release` resumes that version, and then the deploy follows.
4. **A release tag that no deploy carries, and it is the newest commit on the base.** Skip the release, and propose the deploy of that version.
5. **A release tag that no deploy carries, and the base has moved past it.** That version never went live alone. Say so, and go on with a normal run, whose new release covers both.

A resumed run still goes through [Preflight](#2-preflight) and [Propose](#3-propose), and it keeps its version.

### 2. Preflight

**Run every check that can run before the release, and collect every blocker before you report.** A version is spent for good, so a deploy that cannot start must stop here.

- **Place.** The machine, the checkout, and the command prefix that the runbook requires. Look for them outside its main procedure too, such as in a hosting section.
- **Tree and sync.** The tree is clean, HEAD is the base branch, and it equals `origin/<base>`. Never stash, discard, or commit a file to pass this check.
- **The project's dry runs.** Run each one once, and save its output to a gitignored file or a temporary directory, so you can read it again without a second run.
- **The release.** Leave this out when a resumed run skips the release. With no release command in the project, run [release.md](release.md) from its preflight to its changelog now. Its refusals are blockers, and its version and changelog go into the proposal.
- **CI** on the commit to ship. A pending run is a wait. A failed run is a blocker. A project with no CI gets "none", never a pass.
- **The production environment.** Use the project's own environment check. Without one, compare the key names that the deploy reads with the key names that are set, and never show a value. When you cannot check, say what happens if a key is missing: a deploy that stops before it changes anything is a risk to name, and one that stops half way is a blocker.
- **Credentials and tools** for each command the run will use: `gh`, the platform login, the secret manager, and each binary the runbook names. A check that only reads, such as `whoami`, is enough. Confirm write access when a release or a secret needs it.
- **Migrations.** Read the SQL of each new file. Mark a statement that drops, renames, or rewrites data, and one that the live code cannot run with.

**A gate that one approved flag clears is not a blocker**, such as a migration gate. It goes into the proposal as a question.

With a blocker, stop before you write any document. Hand off the whole list, each with the command or the person that clears it, then the pending work and the next version in short form. This step is done when every check above has a result, and a check that could not run is listed as not run.

### 3. Propose

Prepare the documents the runbook wants before the release. Then print one proposal, in the runbook's own template when it has one, and make sure that it holds:

- the full SHA to ship, the live version, and the next version with the rule that chose it;
- the features and fixes in plain words, then the full commit list;
- **commits the user may not expect**: unpushed local commits, commits by another author, and commits that landed after the user's request;
- each migration, with one line on what it changes and whether old code still runs on the new schema;
- the [environment section](status.md#4-environment-keys), when a key is new, changed, or removed, with what the preflight showed about each key;
- every preflight result, and the risks you found in the diffs you read;
- every command that will run, in order, with its flags, and the tag that shipkit adds when the deploy command writes none;
- how to go back. After this deploy, the rollback target is the version that is **live now**, which is the first row of `pending.sh --history`, and not its printed target. The migrations in this proposal stay applied after a rollback. When the live code cannot run on the new schema, say that a rollback will not work without more steps.

Ask for the go-ahead under [The go-ahead](../SKILL.md#the-go-ahead) rules, and stop.

### 4. Release

Fetch, then compare `origin/<base>` with the approved SHA. When they differ, show the new commits, fast-forward the checkout, run the preflight again on the new SHA, propose again, and wait. Offer the `hotfix` route when the user wants to ship without the new commits.

Run the project's release command. With no release command, follow [release.md](release.md): this go-ahead stands in for its preview confirmation, because the proposal already showed the version and the changelog. A protected base makes that path stop at a pull request. Hand off there, and the next run resumes at the tag.

Then run each step that the runbook puts between the release and the deploy, such as the upload of a file to the GitHub release.

This step is done when the release commit is on `origin`, its only parent is the approved SHA, its tag is pushed, and no runbook step before the deploy is open. For a project without versions, it is done when you have said that no release was made.

### 5. Deploy

Wait for CI on the release commit when the runbook requires it. Then run the deploy command with exactly the approved flags.

When it fails, stop. Report the step that failed, its error lines, and what is live now, part by part when only some services deployed. Crown one move: rerun the deploy of the same version when nothing went live, or `rollback` when something did.

### 6. Verify

Read [check.md](check.md), and take these in order. The tag comes before the questions, because a session that ends between them would leave a live deploy that no tag records.

1. Run its [smoke checks](check.md#3-smoke-checks). When one fails, write no tag. Report what is live, and crown `rollback`.
2. Write the deploy tag when the project's command wrote none, as [Live](../SKILL.md#live) says, then run `pending.sh` again.
3. Go through its [checks that need a person](check.md#4-checks-that-need-a-person). Then use the hand-off below, not the one in check.md.

This step is done when `pending.sh` names the shipped commit as live, and each open check has an answer or is listed as not done.

### 7. Hand off

- **What changed.** Name the version, the deployed SHA, each migration that ran, and each check with its result. List the checks that nobody did. When the run stopped, name the last step that landed and the first one that did not.
- **Where it landed.** Give the live URL, the deploy tag, the release URL, and the path of each document. Print the summary for stakeholders here when the runbook wants one.
- **Next.** Crown one move. A failed live check comes first, with `shipkit rollback` or `shipkit hotfix`. A blocker comes next, with what clears it, then `shipkit` again. An open live check comes next, with `shipkit check`. When everything passed, say that there is no next step.
