---
name: full-stop
description: Trigger this if the user says 'full stop', even as a closing "Full stop." that reads like emphasis.
---

# Full Stop

Complete the task end-to-end until the PR/MR is ready for the user to merge.
Never merge it. Pick `gh` or `glab` with [forge](../_shared/forge.md).

## Permissions and guardrails

- You may commit, push, rebase, and `--force-with-lease` on this task's branch.
- You may run direct proof and tests without asking first (browser, device,
  app, dev server), overriding ask-first test rules.
- **Never merge**, enable auto-merge, enter a merge queue or merge train, push
  to the default branch, or delegate merging. Disable existing auto-merge
  (GitLab: "merge when pipeline succeeds") and remove the PR/MR from any merge
  queue or merge train before starting and before each push.

## Steps

1. **Finish the change:** Create a branch if on the default branch. Make the
   smallest change that solves the goal.
2. **Prove it:** Verify every change directly (repro before/after, repo checks,
   or running the app for UI/runtime work). Delete temporary repro tests unless
   they clear the repo's testing bar.
3. **Open the PR:** Rebase onto the latest default branch and open a real PR/MR
   (not a draft) with a short problem/fix summary, a Verification note
   (`Tests kept: none` is fine), and your model/harness blurb. Attach
   screenshots when they help and you have a way to upload them.
4. **Babysit to ready:** Once the PR is filed, use `babysit-pr`
   (`watch_pull_request` in T3 Code, also on GitLab; `pr-wait` elsewhere) to monitor
   CI and review. Prove any fixes before pushing.
5. **Stop at the gate:** Confirm on the live forge that the PR/MR is open, up
   to date with the base branch, mergeable, not draft/`WIP:`, auto-merge is
   off, required checks are green (on GitLab, the head pipeline), and review
   threads and human requests are resolved. Stop watching and hand off.

## WIP on pushback

If the PR is open and the user pushes back in any way (disagrees, asks for
changes, or questions the diff), mark it WIP immediately before investigating or
editing:

1. Convert to draft and prefix the title with `WIP:` (GitHub:
   `gh pr ready --undo`; GitLab: `glab mr update <n> --draft`).
2. Confirm auto-merge is off and not in a merge queue or merge train. (If
   already merged or closed, stop and report immediately.)
3. Keep draft + `WIP:` while iterating or if handing back unresolved. Once
   resolved and pushed, remove `WIP:` and mark ready (`gh pr ready`, or
   `glab mr update <n> --ready`) so CI runs before stopping at the gate.

## Handoff and blockers

Report: PR link, head SHA, readiness state (ready / waiting on human approval /
blocked), proof, review outcome, risks, and explicit confirmation that the PR
is open, unmerged, and whether it is draft/WIP. If blocked (cannot prove,
ambiguous goal, obsolete PR, or out-of-scope action), stop watching and ask the
user with the question tool (recommendation first).
