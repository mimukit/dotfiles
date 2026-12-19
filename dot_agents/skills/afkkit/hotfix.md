# afkkit hotfix: a run with no issue

A hotfix run takes a written spec in place of a `ready` issue. It cuts its worktree through gitkit `hotfix`, runs the same pipeline, and ends at a PR against the branch production deploys from. This file assumes [SKILL.md](SKILL.md) is loaded. It states only what changes; every rule it does not name applies as written there.

## Input

- `afkkit hotfix "<spec>"` starts a run. gitkit picks the slug from the spec.
- `afkkit hotfix-<slug> "<spec>"` starts a run on the branch `hotfix-<slug>`, or resumes it. A first word that starts with `hotfix-` is always the branch name. `relaunch.sh` uses this form, so every restart finds the same branch.
- `afkkit hotfix-<slug>` with no spec resumes that branch from its stored spec. With no stored spec, refuse and ask for the spec.
- A detached run uses `relaunch.sh [--agent '<cmd>'] --hotfix <slug> '<spec>'`. It needs the slug, and it restarts the run only while the branch exists with no PR and no `escalated` line.

**The spec is the issue.** It states the symptom or the change, and at least one observable result that confirms the fix, such as "`GET /login` with an expired cookie returns 302 to `/login`, not 500". A spec with no observable result gives the acceptance check nothing to test. In an attended session, ask for one result before the start. In a headless session, refuse with that reason as a **skipped** outcome.

**The run starts at the gitkit `hotfix` call.** Before that call, the user is still present, and the questions below are pre-start questions. After it, [the decision policy](SKILL.md#the-decision-policy) holds and the run asks nothing.

One hotfix runs per invocation. `afkkit all` never includes a hotfix.

## Preflight

The `gh` check and the companion-kit check stay. These checks change:

- **gitkit takes the place of issuekit.** gitkit is required and has no fallback, because its hotfix flow decides the base. If gitkit is absent, refuse the run and say to install it.
- **No issue tracker is required.** The repo must still be on GitHub, because the run ends at a PR.

## Authorization

Naming the hotfix and its spec authorizes the list in [the contract](SKILL.md#the-contract), with one change: gitkit `hotfix` acquires the worktree in place of issuekit `start`. That covers the worktree, the repo's declared setup, and the `branch.<branch>.gh-merge-base` key gitkit writes. A pre-approval in the spec text widens the list as a pre-approval in an issue body does. No label is written, because there is no issue.

## Start the hotfix

This replaces [Start the issue](SKILL.md#1-start-the-issue).

1. **Answer gitkit's questions first.** gitkit `hotfix` asks at most two questions before the worktree exists: whether to cut from a deploy branch that its evidence found, and whether to move uncommitted changes from the main checkout. In an attended session, let gitkit ask them. In a headless session, a flow question is a refusal: report it as **skipped**, and tell the user to add a `## Hotfix flow` declaration. A headless session never moves changes from the main checkout, because the run did not make them.
2. **Invoke gitkit `hotfix`** with the slug when the user gave one, and say the run is unattended. gitkit returns the worktree, the branch, the base, the backport list, the ship line, and the prepare result. A failed prepare is an open problem, as in the root.
3. **Write the spec.** Write the spec text verbatim to `.afkkit/spec.md` in the worktree, after the exclude entry from [The run directory](SKILL.md#the-run-directory) is in place. When `spec.md` already exists and the given text differs from it, [stop](#stops): the branch belongs to another spec.
4. **Write `orientation.md`.** Record the base with its source (declaration, evidence file, or default), the backport list, and the ship line.

Verify in one shell call:

```sh
git -C <worktree> rev-parse --show-toplevel \
  && git -C <worktree> branch --show-current \
  && git -C <worktree> config --get "branch.$(git -C <worktree> branch --show-current).gh-merge-base" \
  && test -s <worktree>/.afkkit/spec.md
```

**Done when** the call prints the worktree root, a `hotfix-` branch, and the base, `spec.md` holds the spec, and `orientation.md` names the base, the backport list, and the ship line. A refusal is recorded instead when the start did not run.

## Pipeline changes

Every pipeline step reads `.afkkit/spec.md` where the root reads the issue body.

- **Spec gate.** There is no linked plan. Each observable result in the spec is one `checks.md` entry.
- **Implement.** The spec has no phase headings, so the build is one group with one invariant check. The invariant checker reads the new `assumptions.md` lines against `spec.md` only.
- **Acceptance check.** The brief names the branch and `spec.md` in place of the issue number. The spec is the stated intent for reviewkit.
- **Open the PR.** Hand prkit the base from `orientation.md`. Tell prkit to copy `spec.md` into the body as a **Spec** section after the decisions, because no issue holds it. prkit takes the `hotfix` title type and the **Rollback** line from the branch name. The body has no `Closes` line, and there is no label advance.

## Resume

[Resume an interrupted run](SKILL.md#resume-an-interrupted-run) applies, with the branch `hotfix-<slug>` in place of `issue-<n>-*`:

```sh
git branch --list 'hotfix-<slug>' && git worktree list --porcelain \
  && gh pr list --state all --head 'hotfix-<slug>' --json number,url,state,headRefName
```

- The resume runs gitkit `hotfix` with the slug, which adopts the worktree.
- The `escalated` row applies to every hotfix, because no grill sends a hotfix back.
- The open-PR row ends the run: there is no label to advance.
- The spec gate is skipped when `spec.md`, `assumptions.md`, and `checks.md` exist.

## Stops

[The stop list](SKILL.md#the-stop-list) applies, with these changes:

- A spec that differs from the stored `spec.md` is a stop.
- There is no issue to comment on. Put the stuck state in the hand-off: the commits or paths the run found, and what a person must check.
- Append `escalated hotfix <reason>` as the last `progress.md` line.

## Hand off

The root [Hand off](SKILL.md#8-hand-off) applies, with these changes:

- **What changed.** Name the hotfix by its branch, not by an issue number.
- **Where it landed.** Give the base and its source, the ship line, and the backport list.
- **Next, opened.** Review the PR with **mergekit** `start <PR number>`, otherwise check out the branch and read the diff. After the merge, the change reaches production as the ship line says. When the backport list is not empty, run **gitkit** `hotfix` backport for the PR, otherwise cherry-pick its commits onto each listed branch.
- **Next, skipped.** Fix the reason, then run `afkkit hotfix "<spec>"` again. For a flow question, add the `## Hotfix flow` declaration that gitkit printed.
- **Runner-up.** To keep a tracker record, file one with **issuekit** `create` after the PR opens.
