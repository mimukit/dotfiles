---
name: plankit
description: >-
  Turn a rough feature or change into a structured plan document (docs/plans/NNNN-plan-<slug>-YYYY-MM-DD.md) before any code: brainstorm the approach, settle the big decisions, and write a plan that can be hardened and turned into issues. Use when the user says "plan this feature" or "brainstorm a plan/PRD/spec", the front of the plan → grill → file workflow.
license: MIT
allowed-tools: Read, Grep, Glob, Write, Edit, AskUserQuestion
metadata:
  internal: false
---

# plankit

plankit is the front of a flow: **plankit drafts → grillkit hardens → issuekit files** where a project tracks work in GitHub Issues, and **plankit drafts → grillkit hardens → implementkit builds** where it doesn't. plankit **plans only**: it never writes application code and never creates issues.

## Procedure

### 1. Capture the idea
Get the concept, the problem it solves, who it's for, and the outcome that means success. The success outcome is the **goal behind the request**, meaning what the work is for and not only what it builds ("keep the app crash-free", not "fix this crash"), plus the **check** that shows it worked. If the input is a one-liner, ask a few **scoping** questions (use `AskUserQuestion` when available). Those are generative "what are we building and why", not adversarial "what did you miss". Ask one round at most, and only about the four items the input leaves open.

**Name a check, not a number.** The check is something a person or a test can observe after the build: a flow that completes, a test that passes, an error that stops ("the customer submits the form without a support ticket"). Record a numeric target only when the user offers one, and keep it in Context as the user stated it. Write no proposed number, no baseline, and no open question for a missing target.

**Done when** the concept, the problem, the user, and the success outcome each have a one-line answer, from the input or from the user, and the success outcome names its check.

### 2. Ground it in reality
Research before proposing, so the plan reuses what exists instead of reinventing it. In greenfield work (no repo yet), skip the code research and ground the plan in the user's stated goals and constraints.

**Done when** every part of the system the work touches has its existing module, utility, or convention named by path, or is recorded as having none, and for a UI change the house rules and the visual reference are found or recorded as missing ([UI plans](#ui-plans)). In greenfield work, every stated goal and constraint is written down instead.

### 3. Diverge, explore approaches
Brainstorm the real options and **recommend one**, something concrete to accept or redirect, not a naked menu. This is the generative half: don't settle for the first idea, and consider the unconstrained version of the work before narrowing to the practical one.

When more than one credible path exists, default to a spread of different approaches rather than variants of one idea: a **minimal viable** (the smallest diff that ships and is useful), an **ideal** (the shape you'd choose with time to do it properly), and where one exists a **lateral** (a reframe that dissolves the problem instead of solving it). Name what each option **reuses** from the research above, so the plan stays anchored to the code you just read. Collapsing to a single approach is fine when the work warrants it.

**Done when** one approach is recommended, and each alternative either differs from it on a named axis or is replaced by a one-line reason that no credible alternative exists.

### 4. Converge, settle the structure
Resolve the structural decisions a coherent draft needs (the architecture, the phases, the scope boundary, and the test approach when a phase asks for a new kind of test) one at a time, each with a recommended answer. Then **stop**: deliberately leave the deeper, thin, or still-uncertain spots for grillkit rather than grinding every edge case here. Record those under **Open questions** in the doc so the hardening step has a target. Record every answer the user gave during planning as a settled design decision row, because grillkit treats those rows as settled and asks them no second time.

**Tag each open question** with who settles it. Tag it `needs you` when it is a product rule, money, a permission, a policy number such as a retention period or a limit, words the public sees, scope or order, or a fact only the user holds. Tag it `agent` when the code, the docs, or the repo's conventions can settle it.

**Done when** the architecture, the phase list, and the scope boundary each have a settled answer the user accepted or redirected, every phase that needs a person is marked [attended](#attended-phases), every other unsettled point sits in the Open questions list, and every open question carries its tag.

### 5. Write the plan document
Write `docs/plans/NNNN-plan-<slug>-YYYY-MM-DD.md`, where `NNNN` is the next four-digit serial in `docs/plans/`, `<slug>` is a short lowercase kebab-case name for the feature, and the suffix is the plan's ISO creation date (`0007-plan-sso-login-2026-07-23.md`). To get the serial, take the highest leading serial in `docs/plans/` in this checkout and in every other worktree of the repo, and add one; start at `0001` when there is none. This skill has no shell, so find the worktrees with Read and Glob: in a linked worktree, `.git` is a file that names `<main>/.git/worktrees/<name>`; `<main>` is the main checkout, and each `<main>/.git/worktrees/*/gitdir` holds another worktree's path. Scan them all, because parallel worktrees otherwise take the same serial. The serial is per directory and never reused, and it applies in every repo, a fresh one included. Keep the whole name stable on later edits; record an updated date inside the document when useful. Use the [plan-doc format](#plan-doc-format) below, which is the contract grillkit and issuekit both read, so keep the body phase/task-shaped. Create `docs/plans/` if it doesn't exist. If a plan for this work already exists, update it in place rather than writing a second file, and keep its name even when it has no serial. When that plan carries a `Grilled:` line and your update is [material](#when-a-grilled-stamp-goes-stale), delete the line and say so in the hand-off.

**Done when** the file exists at its path, every section in the format is filled or deliberately dropped, and every phase carries its acceptance observable.

### 6. Hand off

_Write this section in the procedural register: one instruction per sentence, active voice, present tense, no metaphor._

Report where the plan landed, and whether you removed a `Grilled:` line. Then offer the next step, in order, naming a sibling kit only when it is installed and otherwise describing the action in plain language:

- **grillkit.** Pressure-test and harden the draft (it can update this same file in place). State what the grill asks the user, from the open-question tags: "the grill asks you about 2 decisions: staff powers, the refund rule", or "no open question needs you, so the grill checks the plan against the code and stamps it without a question". A screen change still adds the mockup approval.
- **issuekit**, when the project tracks work in GitHub Issues. Turn the hardened plan into issues.
- **implementkit**, when it does not. Build straight from the plan, one phase at a time.

Name the second or the third, not both, when you can tell which applies. The prompt or the repo's agent-guide file says which; open issues on the repo are the weaker signal. Name both when nothing settles it, and never assume a project files GitHub issues just because it is hosted on GitHub.

If the planning surfaced project vocabulary worth pinning down or a hard-to-reverse trade-off decision, offer **domainkit** when installed; otherwise offer to record a glossary entry or ADR directly.

If the plan has a `Migration and rollback` section, offer **dbkit** `design` when installed; otherwise offer to draft the schema change and check each migration's locks by hand.

Do not start either yourself.

## Plan-doc format

The canonical structure plankit owns. Keep it lean, so every section earns its place, and keep the body organized as phases/tasks so issuekit can decompose it into issues:

```markdown
# Plan: <title>

## Context
The problem, why it matters now, and the outcome that means success: the goal behind the request and its target line.

## Design decisions (settled)
| Decision | Resolution |
|----------|-----------|
| <the choice> | <what we picked and, briefly, why> |

## Approach
The chosen approach and what it **reuses** from the existing codebase, then the plan body as phases/milestones/tasks, each a concrete, verifiable unit of work. This is the structure issuekit reads to propose an issue breakdown. When the alternatives were close, keep the rejected ones to a line each so the choice stays legible later.

### Phase 1: <name>
Attended: <only when the phase needs a person: the pick or approval it waits on>
<the tasks>
Done when: <an observable a reviewer can check: a behavior in the running app, a test that passes, a command and its output>

## Migration and rollback
Only when the plan changes stored data (a schema, a persisted file format, existing records). How existing data moves to the new shape, in which phase, and how to undo it if the phase fails. Omit the section otherwise.

## Open questions
Unresolved or thin spots, written as targets for grillkit to interrogate.
- (needs you) <a decision only the user can make>
- (agent) <a point the code, the docs, or the repo's conventions settle>

## Non-goals
Explicit scope boundaries, meaning what this plan deliberately does not cover.
```

A hardened plan additionally carries a **`Grilled: YYYY-MM-DD` line directly under the title**. grillkit writes it when the plan survives a grill session, and issuekit reads it as the gate for filing issues `ready`. plankit never writes the stamp itself; a fresh draft is ungrilled by definition.

**Every phase ends on a `Done when:` line**, the acceptance observable. It names something a person or a test can check after the phase ships, never an intent ("auth works").

**A gate line reads "the repo's done-gate passes"**, plus each observable the gate does not already check. The done-gate is the gate command the repo's agent guide declares, else its test, typecheck, and lint commands. Write the phrase alone, with no command list beside it, because a builder reads a hand-picked list as the whole gate and skips the rest.

**The last phase's `Done when:` carries a user-given target when the build can measure it**, so the build checks the number instead of only recording it. A metric that only shows after release stays in Context, marked `measured after release`, because no build can check it.

**A phase that asks for a new kind of test names its runner and approach** in Design decisions (for example "component tests with vitest and Testing Library, beside the source"). Without that row, the build stops to ask which runner to use.

### Attended phases

**A phase that needs a person carries an `Attended:` line** naming what it waits on: a design pick, a mockup approval, an outward action such as filing issues or a deploy. Order the attended phases before the phases an unattended run can take, so the human work ends first and the rest can run with nobody at the keyboard. An unattended runner reads the line and stops before the build, not in the middle of it.

### UI plans

**A plan that changes a screen settles how it looks before the build, not after the PR.** Read the project's `DESIGN.md` and agent instructions for its UI house rules (for example: external links open in a new tab, the theme toggle has light and dark only, cards in a row share one height), and list the rules this plan's screens must follow as one Design decisions row. A rule the user states during planning that no file records yet goes in that row too, marked new, so it can move into `DESIGN.md`. Apply **uikit**'s mockup gate to decide whether the plan needs a visual reference; without uikit, require one only for a new page or layout. A small or medium change on an existing page that the page's own styles answer needs none: record a `Mockup: skipped` Design decisions row with the reason, and add no attended phase. When the plan needs one, name the visual reference (a mockup path, an issue attachment, a reference site) and ask the user to approve it during planning; record the approval as a Design decisions row with the date. When no reference exists yet, the visual pick is an attended phase, ordered first.

### When a `Grilled:` stamp goes stale

The stamp vouches for the plan as it stood at the grill. A **material** edit is one that adds, removes, or changes a settled design decision; adds, removes, or re-scopes a phase; changes a `Done when:` observable; or changes the non-goals or the migration section. Whoever makes a material edit deletes the `Grilled:` line in the same edit, so the plan reads as ungrilled until grillkit runs again. Wording fixes, the phase-heading annotations below, an updated-date line, and new open questions are not material, and they leave the stamp in place.

### The phase-heading annotation slot

**A phase heading ends in an optional annotation, and downstream skills write into it.** plankit writes a bare heading (`### Phase 2: auth`) and never annotates one itself. Two vocabularies share the slot:

- **`(#41)`**, written by issuekit when it files the issue that covers that phase. One issue covers every phase of a plan, so the same number repeats on each heading. It says where the phase is tracked.
- **`(built YYYY-MM-DD)`**, written by implementkit when it finishes building that phase. It says the phase is done.

They coexist, so `### Phase 2: auth (#41) (built 2026-08-20)` is a tracked phase that shipped.

**The stamp is opt-in per plan.** A plan with no annotation anywhere makes no claim about itself, so nothing may read its phases as unbuilt.

**Match the heading loosely.** A phase heading begins `Phase <n>` and the separator that follows varies across real plan sets, so anything reading these headings accepts a colon, a dash, or nothing.

## Notes

- **Follow the repo's conventions.** If the codebase has its own plan/RFC/PRD location or template, follow that and say you did, rather than forcing `docs/plans`.
- No filesystem or shell (e.g. a browser-based agent)? Then you can't write the file. Instead print the finished plan document as a codeblock and give the user the canonical `NNNN-plan-<slug>-YYYY-MM-DD.md` filename, with `0001` when you can't list their plans, to save wherever they keep plans.
