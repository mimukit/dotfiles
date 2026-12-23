# catchupkit trigger cases

catchupkit is model-invocable. Run each prompt in a fresh session in a repo with an old feature branch checked out, and record whether catchupkit fired and which target it resolved. A near miss that fires catchupkit means the description pulls work from the kit named beside it.

## Should fire

**current worktree**

- "Catch me up"
- "What was I doing here?"
- "Is this branch still needed?"

**named branch or worktree**

- "Catch me up on issue-40-retry-budget"
- "/catchupkit ~/worktrees/shop/issue-12-sso"

**PR number**

- "Revive this old PR: #41"
- "Is #41 still worth finishing, or did main already fix it?"

**issue number**

- "Catch me up on issue #40, I forgot where it was"

## Should not fire

- "What should I do next?" (statuskit: the whole project, read-only)
- "Write a handoff for the next agent" (handoffkit: carries this session forward)
- "Clean up my merged worktrees" (gitkit `clean`: a sweep of landed work)
- "Pull PR #34 down so I can test it" (mergekit `start`: someone else's PR, for review)
- "Address the review comments on my PR" (mergekit `fix`: the PR is known to be live)
- "I lost a commit" (gitkit `rescue`: lost work, not old work)
