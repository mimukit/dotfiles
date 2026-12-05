# plankit trigger cases

Run each prompt in a fresh session and record whether plankit fired. A near-miss that fires plankit is an overtrigger.

## Should fire

- "Plan this feature: resend failed emails from the admin page"
- "Brainstorm a spec for SSO login before we write code"
- "Write a PRD for team billing"

## Should not fire

- "Grill this plan" (grillkit: a plan that exists)
- "Create issues from this plan" (issuekit `create`)
- "Which email provider should we use, Resend or Postmark?" (researchkit: a decision between options)
- "Implement docs/plans/0003-plan-sso-login-2026-07-23.md" (implementkit)
