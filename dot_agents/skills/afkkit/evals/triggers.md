# afkkit trigger cases

Run each prompt in a fresh session and record whether afkkit fired and which branch ran. A near-miss that fires afkkit is an overtrigger.

## Should fire

**one issue**

- "Run issue #406 unattended"
- "Take #42 to a PR while I'm at lunch, don't ask me anything"
- "afkkit 17"

**all**

- "Work the ready issues while I'm away"
- "afkkit all"

## Should not fire

- "Implement #42" (implementkit: attended build)
- "Start issue #42" (issuekit `start`: worktree only)
- "Plan the email resend feature" (plankit: no issue yet)
- "My PR is red, fix the CI" (mergekit: an open PR)
- "Open a PR for this branch" (prkit: the PR step alone)
