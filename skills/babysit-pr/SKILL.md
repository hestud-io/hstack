---
name: babysit-pr
description: Monitor a pull request or merge request through review and CI. Use when the user asks to monitor, watch, or babysit a PR or MR.
---

# Babysit PR

Works on GitHub PRs and GitLab MRs. Pick the T3 Code tools, `gh` or `glab` with
[forge](../_shared/forge.md).

## Waiting

Never write your own polling or `sleep` loop. Use one watcher per PR/MR:

- **In T3 Code (GitHub and GitLab):** Handle current checks and comments first, then
  call `watch_pull_request` and end your turn. Call `unwatch_pull_request`
  before handing off, blocking, or asking the user a question. Only the thread
  that owns the PR watches it: a delegated child task never calls
  `watch_pull_request`.
- **Only outside T3 Code:** Run
  `scripts/pr-wait <pr> [--repo owner/name | group/project] [--forge github|gitlab] [--until green|any-change]`
  from this skill's directory (exit 0 = green/merged, 1 = needs action, 2 = bad
  input). `green` (default) means required checks green on the head (on
  GitLab, the head pipeline), no unresolved threads, and not BEHIND. In Claude
  Code, run it with the Monitor tool (`timeout_ms: 3600000`). Start it again
  after you push, after you handle an exit 1, and after a resume. If it says
  another pid already watches the PR, do not start a second one.

If a wake needs no action, end your turn silently (never post "still waiting").
If watching fails on GitHub rate limits, check
`gh api rate_limit --jq .resources.graphql` and use REST endpoints
(`gh api repos/<owner>/<repo>/pulls/<n>` and `.../commits/<sha>/check-runs`)
when GraphQL is low. GitLab has no GraphQL split: `glab api` and `glab mr`
share one REST limit. On a 429, wait and retry once.

## Reviews and CI

- Act only on checks and comments newer than the latest push. Unresolved
  threads: on GitHub use GraphQL `reviewThreads`; on GitLab use
  `glab mr note list <n> --state unresolved`. Verify every bot finding against
  the code before changing anything, and separate real breaks from CI flakes.
- CodeRabbit is advisory: fix real bugs it catches, but never wait for it or
  hold a merge on it.
- Dismiss false positives or low-value asks with a written reason and resolve
  the thread (`leaving-pr-comments`).
- Keep the PR small: prove each fix, keep a permanent test only if it clears
  the repo's testing bar, and prefer deleting or narrowing code. If review
  fixes start growing the PR meaningfully, stop immediately and check with the
  user.

## Base branch and merge

- Run `git fetch` and check `main` before calling the PR ready or merging
  (`watch_pull_request` alerts on conflicts, not `BEHIND`). Rebase if `BEHIND`,
  `DIRTY`, or if new base commits touch this PR's files. On GitLab, BEHIND is
  `detailed_merge_status: need_rebase` and DIRTY is `has_conflicts`.
- If another PR makes this one obsolete, unwatch, report it, and ask before
  closing unless closure was authorized.
- Merge only if explicitly requested; otherwise unwatch and report that the PR
  is ready.
