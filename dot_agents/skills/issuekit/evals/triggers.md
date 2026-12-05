# issuekit trigger cases

Run each prompt in a fresh session and record whether issuekit fired and which mode ran. A near-miss that fires issuekit is an overtrigger.

## Should fire

**create**

- "Create issues from this plan"
- "File an issue for the broken resend button"

**start**

- "Start issue #42"

**close**

- "Close #42, the PR merged"

**sync**

- "Sync my issues"

**triage**

- "Triage the backlog"
- "#42 is grilled, mark it ready"

## Should not fire

- "Run issue #42 unattended" (afkkit)
- "Plan this feature" (plankit: no plan yet)
- "Merge PR #34" (mergekit)
- "What should I do next?" (statuskit)
