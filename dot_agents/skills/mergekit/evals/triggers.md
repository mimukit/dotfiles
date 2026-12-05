# mergekit trigger cases

Run each prompt in a fresh session and record whether mergekit fires with the right mode. Ask the session to name the skill and mode it would use, and not to run it, so no case merges or pushes a real PR.

## Should fire

**list**

- "What PRs are waiting on me?"
- "List the open PRs I need to review"

**start**

- "Pull PR #34 down so I can test it"
- "Start #34 and sync"
- "Check out PR 51 in a worktree and get it running"

**close**

- "Merge PR #34"
- "Looks good, close this PR"
- "The login button still overlaps on mobile, fix that before I merge #34"

**fix**

- "Address the review comments on my PR #40"
- "My PR is red, fix the CI"
- "CodeRabbit left comments on #40, deal with them"

## Should not fire

- "Open a PR for this branch" (prkit: creates a PR that does not exist yet)
- "Review my changes before I commit" (reviewkit: judges the code)
- "Start issue #42" (issuekit: an issue, not a PR)
- "Why is this test failing on main?" (debugkit: no PR in play)
- "Sync this branch with main" (gitkit: a sync with no review or merge)
