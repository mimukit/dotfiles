# Mode `mockup`: show a screen as an image

A mockup is a picture a person looks at to compare or approve a screen before the real build. **The output is an image.** Code appears only when the user asks for code ("as code", "the HTML", "the component"), and that ask is a [`build`](build.md).

A request for options is one mockup run with N options, each from a different design read. N is at most 4. A request for more gets four, with the cap said in one line.

No code ships from this mode, so the stack layer, the mobile layer, and the accessibility floor do not apply. The catalog and the design read do.

### 1. Ground it

Walk [the ladder](../SKILL.md#the-precedence-ladder) and name the rung that matched. Name the tier of [the mockup gate](../SKILL.md#the-mockup-gate). A user who asks for a mockup by name gets one at any tier. When rung 1 matched, read the `DESIGN.md` of the app that owns the screen, because its tokens are the palette, type, spacing, and radii of every option. List every screen the request names, and set the option count. State [the design read](../SKILL.md#the-design-read) once per option, with a different signature in each.

- **Rung 1 or 2.** For each screen, name the shipped screen that does [the same job](../SKILL.md#the-same-job-screen), or say that none exists. A caller that names it settles the choice. Then follow [Capture the references](#2-capture-the-references).
- **Rung 3 or 4.** Ask the user about the direction before any image: the audience, the mood, reference products or sites, and what to avoid. Fold each answer into the design reads. In an unattended run, infer the direction from the repo and state the inference.

**Done when** the rung, the tier, the screen list, the option count, and one design read per option are named, no two options share a signature, and at rung 1 or 2 each screen names its same-job screen or states that none exists.

### 2. Capture the references

Run this step at rung 1 or 2, and skip it at rung 3 or 4. A reference is a capture of the running shipped app, or a real screenshot of the shipped app. A mockup image from an earlier round is never a reference, approved or not, because mockups drift from the built UI.

- **Pick the pages.** Take the same-job screen of each new screen, plus one or two other shipped pages closest in purpose, so that each screen has two or three references.
- **Start the app.** Use a dev server that the user already runs when it serves the pages. Otherwise read the project's agent guide (`AGENTS.md`, `CLAUDE.md`, or the README) for the setup commands, the dev server command, the seed sign-in, and the stop command. This capture may run the documented setup, seed the development database, and start the dev server.
- **Capture.** Sign in with the seed account when the pages need one. Capture each page as a PNG at the width of the mockup, with the project's browser driver (**verifykit** when installed, otherwise a headless browser CLI or a browser-automation tool that the host provides). Save the PNG files outside the code repository.
- **Stop what you started.** Stop every server and process that this step started, with the documented stop command or by process ID. Leave a server that the user started running.

Make at least one real capture attempt before any fallback. When the capture fails:

- **Attended run.** Report a blocker before you generate any image. Name the command or page that failed and its error. Continue with the `DESIGN.md` tokens and the component code alone only when the user explicitly accepts that fallback.
- **Unattended run.** Continue with the tokens and the component code alone. State the fallback and the failure in the hand-off.

**Done when** each screen has two or three reference PNGs, every process that this step started is stopped, and any failed capture is reported as a blocker or as a stated fallback.

### 3. Pick the image path

Use the built-in Codex image generator if the session already runs Codex on the latest Sol model and exposes the generator. Use the host's model list to find the latest Sol model it offers. If the host has no model list, check the `*-sol` entries in `~/.codex/models_cache.json`. If the current session cannot use that path, start a Codex subagent with the host's delegation tool when it supports the provider and model. Where the host uses the CLI to run Codex, use `codex exec -m <sol-model>`. Give the runner the prompt and PNG output path. Confirm that the runner returns the PNG.

If this path is unavailable or fails, tell the user what is missing. Ask the user to choose among available image generators or offer to prepare a prompt they can run elsewhere. Wait for the choice. In an unattended run, report the blocker and stop. Use HTML only if the user asks for code, which routes to `build`.

**Done when** the generator is selected or the user has the available options.

### 4. Produce it

Write one prompt per option. At rung 1 or 2, give the generator the closest reference as the base input image and the other references as extra input images (`codex exec -i <png>` on the Codex CLI). The same-job screen is the closest reference when one exists. Tell the generator to edit the base image, keep its sidebar, header, and other chrome, and change only the content area. The prompt describes the content and the behavior: the design read, the screen's real copy, the fields, the actions, and the states. It never describes the layout, the colors, or the component styles from scratch. At rung 3 or 4, the prompt describes the direction from the design read and the surface. Follow the [catalog](../SKILL.md#the-anti-slop-catalog) rules on content. Save the PNG files outside the code repository.

Collect all requested changes before you generate the next round.

**Done when** every option exists as an image.

### 5. Check

At rung 1 or 2, compare each image with its base reference: the sidebar, the header, the button fills, the colors, the density, the pills and badges, and the table style. Regenerate an image that does not match before the user sees it. Then look at each option against [the catalog](../SKILL.md#the-anti-slop-catalog), filtered to the declared surface. Check that each option has exactly one signature. Take one decoration out of each option that has one to spare. Report what you fixed and what you leave, with a reason. Never claim a check that did not happen: an image you could not open is unchecked, and you say so. Show the options labeled A to D in one reply, with the fidelity result of each image.

**Done when** each option has a fidelity result at rung 1 or 2, a catalog result, and a signature result, and the user has seen all options in one reply.

### 6. Publish the round if requested

When the user asks to publish a round or the project instructions require publication, read [the mockup gist workflow](../mockup-gist.md). Follow it once you have authorization to publish and post the issue comment. Use this step for an existing round when the user asks to publish it. In that case, start here with the supplied PNG files.

**Done when** the issue comment contains the round, or the user has the image paths and the reason publication stopped.

### 7. Hand off

**Called by another kit** (implementkit, afkkit, grillkit, or another kit that runs uikit as a step)? Return the image paths, the design read and the fidelity result of each option, and any capture fallback, then stop. After a publish, return the raw URLs and the issue comment URL in place of the paths. The caller asks for the pick and records the approval.

**What changed.** List the image files created or published.

**Where it landed.** Give the image paths and the design read of each option verbatim. Include the gist and issue comment URLs when available.

**Next.** Ask the user to pick an option or send all changes at once. If the user approves a published mockup for a plan, record approval as specified in [the mockup gist workflow](../mockup-gist.md). For a local mockup, record the date and visual reference in the plan's Design decisions row. Use the approved design read for the next [`build`](build.md).
