# shipkit trigger cases

Run each prompt in a fresh session and record whether shipkit fired and which mode ran. Ask the session to name the skill and mode it would use, and not to run it, so no case releases or deploys. A near-miss that fires shipkit is an overtrigger.

## Should fire

**ship**

- "Let's prepare for a new release to deploy to production"
- "/shipkit"

**status**

- "What's not deployed yet?"
- "How far behind is production?"
- "Which of my projects need a deploy?" (`status all`)

**check**

- "Is the login SMS fix live?"
- "Walk me through the live checks for the last deploy"

**hotfix**

- "Get the checkout fix to production now, without the rest of main"

**rollback**

- "Roll back production"
- "The last deploy broke sign-in, put the old version back"

**release**

- "Cut a release"
- "What's the next version?"
- "Generate a changelog"

## Should not fire

- "What should I do next?" (statuskit)
- "Commit this and push it" (commitkit)
- "Merge PR #34" (mergekit)
- "Make me a hotfix branch for the login crash" (gitkit: a branch, and no deploy yet)
- "Why does login fail for this user?" (debugkit)
- "Which deploy target order does targets.ts use?" in a project with its own deploy skill (that skill)

## Either is right

In a project with its own deploy skill, "Deploy to production" may fire that skill or shipkit. shipkit reads the project skill as its runbook, so both follow the same commands.
