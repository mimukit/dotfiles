---
name: commitkit
description: >-
  Commit this session's changes with Conventional Commits messages derived from the actual diff, then push them to origin. Use when the user asks to commit changes, says "commit this", runs "/commitkit", runs "/commitkit all" to commit every change in the tree, or wants a well-formed commit message written for staged work, even if they don't spell out the format. Also use when the user says "commit these, we'll review later" or "I reviewed the X plan", to stamp a doc for review or mark it reviewed.
license: MIT
allowed-tools: Bash, Read, Edit
metadata:
  internal: false
---

# commitkit

## When this fires

A request for the *message only* takes the [Message-only route](#message-only-route), which never stages, commits, or pushes. A caller that wants the commits without the push says `no-push`; see [Commit each group](#5-commit-each-group). A commit request that defers the review of a doc ("we'll review later"), or a report that a doc is reviewed, takes the [Review stamp](#review-stamp) before the procedure.

Stage, group, commit, and push without per-step confirmation. The only planned question is the branch, when a branch-workflow repo has you [on the base branch](#on-the-base-branch).

## Scope

A run commits **this session's changes**, not every change in the tree. One branch or worktree often carries several fixes at once, made by other agents or in other sessions, and a run leaves that work exactly as it found it. Resolve the scope before you group anything, taking the first rule that matches:

1. **`all`** (`/commitkit all`, "commit everything", "commit all changes"). The scope is every change in the tree.
2. **A named scope** ("commit the auth fix", a list of paths). The scope is the changes that match it.
3. **The session set.** The scope is every path you created, edited, deleted, or renamed in this session, by any tool. It includes the files a command you ran changed as part of the work, such as a lockfile from a dependency install or the output of a code generator.
4. **No session set**, because the session is fresh or the work has left your context. Stop, list the changed paths, and ask which to commit. Name `/commitkit all` as the way to take everything.

**A path outside the scope is out of bounds.** Record those paths as the **out-of-scope list**. Never stage one, commit it, restore it, or discard it. A path another session staged stays staged, through the keep-staged set in [Group the work into multiple commits](#4-group-the-work-into-multiple-commits).

**A session path can hold hunks you did not write**, when another session edited the same file. When its stat shows more change than you made, or you know another session works in that file, read its diff. Commit only your own hunks, staged as a patch the way a mixed file is in [Commit each group](#5-commit-each-group). When the hunks overlap and cannot be split, stop and ask.

## On the base branch

A repo that works through branches and pull requests gets one question before a commit on its base branch. Run this check before the commit chain in [Commit each group](#5-commit-each-group), and only when `HEAD` is the base branch. **gitkit** owns the base branch; without gitkit, take the branch `git symbolic-ref --short refs/remotes/origin/HEAD` names, minus `origin/`.

Skip the check when the user already named the branch for this run ("commit on main", "put it on a hotfix branch"), or when a calling skill passed `no-push`. A caller owns its own branch.

**Read the workflow signals in one call:**

```sh
git worktree list --porcelain | grep -E '^branch refs/heads/(issue|hotfix)-'; \
git log --first-parent -10 --format='%p|%s' <base> | awk -F'|' '{ if (split($1,p," ")>1 || $2 ~ /\(#[0-9]+\)$/) n++ } END { if (n>=5) print "pr-history" }'; \
gh api "repos/{owner}/{repo}/branches/<base>/protection" >/dev/null 2>&1 && echo protected
```

Any output is a signal: an `issue-*` or `hotfix-*` worktree, a protected base branch, or a base branch where at least half of the last 10 first-parent commits came through a pull request, as a merge commit or a squash subject that ends in `(#N)`. A repo that mostly commits straight to its base branch gives no signal, even when it holds an old merged pull request. A `gh` failure counts as no signal. With no signal, commit on the base branch and push as usual.

**With a signal, ask once for the whole run and stop until the user answers.** Offer three choices, and recommend `hotfix-*` for a fix or a quick change and `issue-*` for anything else:

- **Commit on the base branch.** Run the chain as it stands.
- **A `hotfix-<slug>` branch.** Take the slug from the symptom, or from the change when it is not a fix, kebab-cased, at most about 40 characters, with a hyphen and never a slash. Put `git switch -c hotfix-<slug> && \` at the head of the chain.
- **An `issue-<n>-<slug>` branch.** File the issue first: `gh issue create --title "<type(scope): summary of the main group>" --body "<one-line why>"`, and read `<n>` from the URL it prints. Add no `ready` label, because the work has already begun. Take the slug from the title without its `type(scope):` prefix, kebab-cased, at most about 50 characters. Put `git switch -c issue-<n>-<slug> && \` at the head of the chain, and add a `Refs #<n>` footer to each message. Without `gh`, drop this choice.

The new branch carries the working tree with it, out-of-scope changes included, and they stay uncommitted. The run stays on the new branch after the push. Never invent a branch name with another prefix.

A repo with no commit yet skips this check, because its initial commit sets the base branch.

**Done when** the run is on the branch the user chose, or the signal call printed nothing and the run stays on the base branch.

## Message-only route

This route reads and prints. It leaves the index, the refs, and the remote untouched.

1. Pick the subject. A non-empty staged set is the subject, so read `git diff --cached`. With nothing staged, the subject is the [Scope](#scope), so read `git diff HEAD -- <scope paths>`, or a pathless `git diff HEAD` under `all`. An untracked path has no diff against `HEAD`, so read it with `git diff --no-index /dev/null <path>` or read the file itself. `git diff --no-index` exits 1 when the file has content, so keep it out of an `&&` chain. The read limits in [Read the state](#1-read-the-state) apply.
2. Apply [Decide type and scope from the diff](#2-decide-type-and-scope-from-the-diff) and [Write the message](#3-write-the-message). Write one message for the subject. When the subject plainly spans several concerns, write one message per group and name each group's paths.
3. In a repo with no commit, or with only the auto-init commit, print the initial commit message first, as [Group the work into multiple commits](#4-group-the-work-into-multiple-commits) defines it.
4. Print each message in a code block.

The only git commands on this route are reads: `status`, `diff` (including `diff --no-index`), `log`, and `rev-parse`.

**Done when** every message is printed. Hand off in one line: say nothing changed, and name the next move, which is to say "commit" to commit with these messages.

## Review stamp

A doc committed for later review carries a stamp line, so a later session finds it with one `grep`. **statuskit** lists the pending docs; without statuskit, `grep -rl '^Review: pending' docs/` lists them. The stamp is `Review: pending`, and `Review: done YYYY-MM-DD` replaces it once the user has reviewed the doc. Neither the Message-only route nor Draft mode edits a file, so no stamp runs there.

**Stamp.** The user asks to commit and defers the review ("commit the plan and research files, we'll review later"). Before [Read the state](#1-read-the-state), stamp each in-scope Markdown file under `docs/` that the request names, or each one under `docs/plans/` and `docs/research/` when it names the kinds. Write the line as its own paragraph after the title block and before the first `##` heading. After YAML frontmatter, use the position after the title. A file that already has a `Review:` line gets that line replaced, not a second one. A file the request does not cover stays unstamped. The stamp lands in the same commit as the file, and the message does not mention it.

**Mark reviewed.** The user says a doc is reviewed ("I reviewed the verifykit plan", "mark all reviewed"). Find the named docs, or every doc with `Review: pending` for "all", in `docs/`. Replace the line with `Review: done` and today's date. Treat only those files as the scope, and commit them through the normal procedure, usually as one `docs` commit. A named doc with no pending stamp gets a one-line note and no edit.

**Done when** every covered file holds exactly one `Review:` line in the new state, before the commit chain starts.

## Draft mode

**Entry condition, and both halves must hold**: the caller names draft mode, and the staged diff arrives in the prompt itself inside `<staged-diff>` tags with no tools available to you. A git tool such as a lazygit custom command drives this mode. It inlines this file, appends the diff and any supporting context, captures your stdout, and writes that text straight into its commit panel. Every word you emit that is not the commit message corrupts the commit.

Draft mode replaces [Scope](#scope), [Read the state](#1-read-the-state), [Group the work into multiple commits](#4-group-the-work-into-multiple-commits), [Commit each group](#5-commit-each-group), and [Hand off](#6-hand-off). [Decide type and scope from the diff](#2-decide-type-and-scope-from-the-diff) and [Write the message](#3-write-the-message) apply unchanged, so the scope stays mandatory and the body stays required.

- **Write exactly one commit message for the whole staged set.**
- **Emit the raw message and nothing else**: the subject line, one blank line, then the body. No preamble, no code fence, no summary table, no hand-off, no next move, no `Co-authored-by`, no tool advertising. The first character of your output is the first character of the subject.
- **Read the whole payload for repo context.** It may carry `git log --oneline` output. Match the style of those subjects, per the repo-convention rule in [Notes](#notes).
- **Expect a `[diff truncated]` marker.** Write the message from the visible part of the diff. Keep the truncation out of the commit.
- **No diff, no output.** If the payload holds no diff, print nothing and stop.

## Procedure

### 1. Read the state
Start from the file-level shape of the change, never the full diff, in a single call:

```sh
git status --short && git diff --stat HEAD && git diff --cached --no-renames --name-only   # tree state, one line per file, the staged set
```

In a repo with no commit, `git diff --stat HEAD` fails, so use `git diff --cached --stat` in its place. Every path there is new, so read untracked files directly.

**Record the staged set.** The last command lists every path that was staged before you touched anything. Keep that list for the whole run, because a path staged earlier rides into the next commit unless you place it on purpose. A path that shows `MM` in `git status --short` is **partially staged**. The user staged some of its hunks and left the rest, so its staged hunks are the content a group takes, and you never re-add the whole path unless the user says so.

**Chain git calls with `&&` unless a decision sits between them**, here and in every later step.

**Then decide how much diff you need, by asking who wrote these changes.**

- **You did, in this same context**: group from the stat and write the body from memory.
- **You didn't** (the scope is `all` or reaches past your own edits, you are a subagent, or the work has left your context): sketch the groups from the stat, then read each group's diff separately with `git diff HEAD -- <paths>`, never a pathless `git diff HEAD`.

**Never read the content of generated files**, meaning lockfiles (`*.lock`, `package-lock.json`, `pnpm-lock.yaml`, `go.sum`), build output, vendored directories, snapshots, compiled assets.

If **the scope holds no change**, stop and say so, unless the auto-init reword in [Group the work into multiple commits](#4-group-the-work-into-multiple-commits) is due. Then run the reword and its push alone. Name the out-of-scope changes when the tree has some. Pause and ask when the scope holds half-finished work, a secret, or a change the user likely did not mean to commit.

**Done when** you hold the resolved [Scope](#scope) with its path list, the changed-path list, the recorded staged set with its partially staged paths marked, and the answer to who wrote the changes.

### 2. Decide type and scope from the diff
Pick the `type` from what the diff *does*, not what files it touches:

| type | when |
|------|------|
| `feat` | a new capability the user can see |
| `fix` | a bug fix |
| `hotfix` | a fix on a `hotfix-<slug>` branch |
| `docs` | documentation only |
| `refactor` | behavior-preserving code change |
| `perf` | a performance improvement |
| `test` | adding or fixing tests |
| `build` / `ci` | build system, deps, or pipeline |
| `style` | formatting/whitespace, no logic |
| `chore` | routine maintenance that fits nothing above |

**Use `hotfix` only for a fix on a `hotfix-<slug>` branch.** A fix anywhere else stays `fix`, however urgent. Other changes on a hotfix branch keep their own type (`docs`, `chore`, `feat`). `hotfix` is an addition to the [Conventional Commits](https://www.conventionalcommits.org) set, so drop back to `fix` in a repo whose tooling validates types against the standard list; say once that you did.

**Scope** is **mandatory** here. Unlike vanilla Conventional Commits, never omit it. Work out the module or feature group the diff belongs to (a package, module, directory, or feature area) and use that as the scope: `feat(auth): …`. When a change is global or fits no single area (repo-wide config, tooling, cross-cutting cleanup), use `repo` as the scope: `chore(repo): …`. Add a `!` (or a `BREAKING CHANGE:` footer) when the change breaks existing behavior.

**Done when** every planned commit has exactly one type and one scope.

### 3. Write the message
Format:

```
type(scope): short imperative summary

one-line summary of why the change was made

- reason/change bullet
- reason/change bullet

Reference issues in a footer.
```

Rules:
- **Imperative mood**, **all lowercase** subject. Never capitalize the first word or any word in the title (proper nouns and acronyms are the only exceptions), use **no trailing period**, and aim for ≤ 50 characters.
- The summary states the *effect* of the change ("add retry to fetch client"), not the activity ("changes to fetch client").
- **Keep every body line at 72 characters or fewer.** Break a longer bullet into two bullets, or continue it on an indented next line. 72 clears the common commitlint `body-max-line-length` limits.
- **A body is required.** Open with a one-line summary of *why*, then at least one bullet of reasons and concrete changes.
- Do **not** add `Co-authored-by` or tool advertising unless the user asked for it.

**Done when** every message has a lowercase imperative subject with a scope, a one-line why, at least one bullet, and no body line over 72 characters.

### 4. Group the work into multiple commits
Make one commit per logical change, with its tests and docs included, unless the user asked for a single commit. Order the groups so dependencies land first. Split a file that holds hunks from several groups by hunk.

**Initial commit of a new repository.** When `git rev-parse --verify -q HEAD` fails, the repo has no commit yet. Its first commit is always the initial commit, even when the user asks for a single commit.

- The subject is `chore(repo): initial commit`, and the body follows [Write the message](#3-write-the-message).
- The commit keeps the minimum valuable content. Take `README.md` when it is in scope, because it names the project. Otherwise take the in-scope file with the least content: the smallest by `wc -c`, with ties broken by path name.
- Put every other in-scope path in a later group. Park the other staged paths as [Commit each group](#5-commit-each-group) describes.

**Auto-init commit.** A new GitHub repo may already hold one commit with the subject `Initial commit`, which GitHub's auto-init created. Test for it with `test "$(git rev-list --count HEAD)" = 1 && test "$(git log -1 --format=%s HEAD)" = "Initial commit"`. When the test passes, reword that commit in place instead of adding a new one. Its tree stays as GitHub made it:

```sh
old="$(git rev-parse HEAD)" && \
new="$(git commit-tree 'HEAD^{tree}' -m 'chore(repo): initial commit' -m '<body>')" && \
git update-ref "refs/heads/<branch>" "$new" "$old"
```

The reword leaves the index and the working tree untouched, so the groups in this step still apply. The reword rewrites history that origin holds, so its push uses the lease in [Commit each group](#5-commit-each-group).

**Place every path in the recorded staged set.** A pre-staged path inside the [Scope](#scope) joins the group it belongs to. A pre-staged path outside the scope joins no group and stays staged after the run. List those paths as the **keep-staged set**.

**Done when** every in-scope changed path sits in exactly one group or on a stated skip list, every out-of-scope path sits on the out-of-scope list, every recorded staged path sits in a group or in the keep-staged set, and a repo with no commit, or with only the auto-init commit, starts with its initial commit.

### 5. Commit each group
When `HEAD` is the base branch, settle the branch first with [On the base branch](#on-the-base-branch). With every group and message already planned, stage and commit them all in **one Bash call**, chained with `&&`, and close the chain with the push and the `git status -sb` the hand-off needs. **Before each commit, check that the staged set equals exactly that group's paths**:

```sh
git add -- <group 1 paths> && \
test "$(git diff --cached --no-renames --name-only | sort)" = "$(printf '%s\n' <group 1 paths> | sort)" && \
git commit -m "type(scope): summary" -m "why in one line

- reason/change bullet
- reason/change bullet" && \
git add -- <group 2 paths> && \
test "$(git diff --cached --no-renames --name-only | sort)" = "$(printf '%s\n' <group 2 paths> | sort)" && \
git commit -m "type(scope): summary" -m "why in one line

- reason/change bullet" && \
git push -u origin HEAD && git status -sb && \
gh pr view --json number,url,state 2>/dev/null || true
```

**Write every path literally** in each `git add`, `git diff`, `git restore`, and `printf` call. Never store a path list in a shell variable such as `g2="a b c"`, because zsh, the default macOS shell, does not split an unquoted variable into words: `git add -- $g2` gets one path named `a b c` and fails. Quote a path that holds a space.

**The push joins the chain with `&&` after the last commit**, so a failed add, check, or commit in any group stops it and nothing partial gets published. The `;` in the park pattern below is the only exception, and a parked group never carries the push; push in its own call once every commit has landed.

Leave a partially staged path out of `git add` and keep it in the check list, so the group takes its staged hunks only. List both sides of a rename in its group, because `--no-renames` prints the old path and the new path.

**Park the staged paths that are not this group's.** When the recorded staged set holds paths outside the current group (keep-staged paths, or paths of a later group), the check fails until they leave the index. Move them aside as a patch, commit the group, and put them back:

```sh
park="$(git rev-parse --git-path commitkit-park.patch)"
git diff --cached --binary --no-renames -- <other staged paths> > "$park" && \
git restore --staged -- <other staged paths> && \
git add -- <group paths> && \
test "$(git diff --cached --no-renames --name-only | sort)" = "$(printf '%s\n' <group paths> | sort)" && \
git commit -m "type(scope): summary" -m "…"; \
git apply --cached "$park"
```

The patch holds the exact staged hunks, so a partially staged file comes back partially staged, and a staged new file or deletion comes back staged. `git commit -- <paths>` is shorter, but it commits the working-tree copy of each path, which pulls the unstaged hunks of a partially staged file into the commit. The `;` before `git apply` restores the parked paths even when the check or the commit fails. Because the `;` also lets a chain run on after a failed commit, run each parked group as its own call and start the next group only after its commit landed. If `git apply --cached` fails, stop and report the patch path, because the parked hunks are in that file.

With an unborn `HEAD`, swap `git restore --staged --` for `git rm -r --cached -q --`, since `git restore` fails without a `HEAD`.

The `gh pr view` tail tells the hand-off whether this branch already has a pull request. An empty or failed `gh pr view` means no pull request.

**Push by default** when the repo has an `origin` remote and the branch tracks `origin` or has no upstream. The branch name does not gate the push.

Hold the push and ask in these cases:

- **The remote rejects it.** Report the rejection and stop. Never use `--force` here; gitkit and prkit own a rewrite. The auto-init reword is the one force push, and it uses a lease, so the push fails when origin moved.
- **There is no `origin`,** or the branch tracks some other remote. Report the commits and name the push the user would run.

**Skip the push when the user or a calling skill says `no-push`** ("commit only, do not push"). Drop `git push -u origin HEAD` from the chain, keep `git status -sb`, and say the commits are local. A calling skill that passes `no-push` owns the push.

**After an auto-init reword**, replace `git push -u origin HEAD` in the chain with `git push --force-with-lease=<branch>:<old sha> -u origin HEAD`. Write the old SHA from the reword in [Group the work into multiple commits](#4-group-the-work-into-multiple-commits) as a literal value, because shell state does not carry over between calls. When `git ls-remote origin <branch>` does not print the old SHA, origin never held the commit, so keep the plain push. Before a lease push, ask the user once and stop until they answer, because it replaces a commit on origin. When they decline, keep the reword local and report the push they would run.

Interactive staging of a mixed file (see [Group the work into multiple commits](#4-group-the-work-into-multiple-commits)) is the one step that can't join the chain. Commit up to that group in one call, handle the split, then chain the rest.

If a commit fails, for example on a pre-commit hook, the chain stops at that group. Surface the hook output, fix or ask, then resume the chain from that group. Never bypass hooks with `--no-verify` unless told to.

**Done when** each commit's file list in `git log --stat` equals its group's paths, the staged set left after the run equals the keep-staged set, every out-of-scope path shows the same `git status --short` line as at the start, and the push either ran or has a recorded reason to hold.

### 6. Hand off

_Write this section in the procedural register: one instruction per sentence, active voice, present tense, no metaphor._

Close with what changed, where it landed, and the next move.

**What changed.** Print a summary table of the commits you created. When the run reworded the auto-init commit, list its old and new SHA under the table:

| # | commit message | files |
|---|----------------|-------|
| 1 | `feat(auth): add token refresh retry` | `auth/token.ts`, `auth/token.test.ts` |
| 2 | `chore(repo): bump ci node version` | `.github/workflows/ci.yml` |

Build the files column from the paths you staged for each group. When a commit touches many files, list the key ones and add "+N more". If anything remains uncommitted (intentionally skipped, left for the user, or kept staged on purpose), note it under the table. Name the out-of-scope paths in one line, so the user sees which changes the run left for another session or for `/commitkit all`.

**Where it landed.** Report the branch the commits sit on, and say whether the push happened. The `git status -sb` at the end of the commit chain prints the branch and its upstream in one line; report from that output rather than running it again. When the push did not happen, say so and name the reason.

**Next.** Name one move and stop. Pick it from the state you already read, in this order:

1. **A calling skill passed `no-push`.** Report the commits and return to the caller. The caller owns the next move, so crown nothing.
2. **The push did not happen.** Crown the push and give the command.
3. **The run stamped docs `Review: pending`.** Crown the review: name each stamped file, and say "read it, then tell commitkit you reviewed it". Crown no pull request for a docs-only run.
4. **The branch already has an open pull request** (the `gh pr view` tail printed one). The commits are on it now, so crown the review move, not a new pull request. Say the pull request updated, give its number and URL, and name the move that fits the reason you committed. After review fixes, that is to reply to the reviewer and re-request review with **mergekit**, otherwise `gh pr comment <number>`. Never crown opening a pull request for a branch that has one.
5. **The pull request is merged or closed.** Say so and crown a new branch for this work with **gitkit**, otherwise `git switch -c <name> <base>`.
6. **The run made the initial commit of a new repo.** Crown the next piece of work on its own branch with **gitkit**, otherwise `git switch -c <name>`. Crown no pull request for the base branch.
7. **The branch has no pull request.** Crown opening one from exactly these commits: **prkit** when it is installed, otherwise `gh pr create`.
8. **The feature clearly is not finished.** Say that and crown the plain action, which is to keep building, then re-run commitkit for the next group.

Don't open a pull request yourself; commitkit's job ends at the push.

**Done when** the table lists every commit, the branch line says whether the push ran, and exactly one next move is named, or the report returns to a calling skill.

## Notes

- **Never** run `git commit --amend`, `git rebase`, `git reset`, or any other history-rewriting command unless the user explicitly asks. The auto-init reword in [Group the work into multiple commits](#4-group-the-work-into-multiple-commits) is the one exception.
- If a repo has its own commit convention (a `CONTRIBUTING.md`, a commit template, or an obviously different style in `git log`), follow that over these defaults and say you did.
- No filesystem or shell? Then you can't run `git`. Instead read the diff the user provides and print the finished commit message as a codeblock for them to run themselves.
