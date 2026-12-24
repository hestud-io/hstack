# based on tstack

The agent skills I use every day, cleaned up so anyone can use them. They work
in Claude Code and Codex, on GitHub and GitLab. Some use [T3 Code](https://github.com/pingdotgg/t3code)
features when they are available and fall back to native tools when they are
not.

These skills work best with [T3 Code](https://github.com/pingdotgg/t3code).
There, they watch PRs with `watch_pull_request` and run reviewers and council
members with `delegate_task`. Elsewhere, they fall back to slower native tools.

## Skills

| Skill | Say | What it does |
|---|---|---|
| `full-send` | "full send" | Takes a change to a merged PR with nobody watching: proves it, reviews it, files it, babysits it, merges it. |
| `full-stop` | "full stop" | Same as `full-send`, but stops when the PR is ready for you to merge. |
| `sol-loop` | "sol loop" | Reviews a change with a reviewer subagent (Claude Fable by default) in a loop until both agents agree. |
| `file-pr` | "file a PR" | Files a short PR that leads with the problem, not an inventory of changes. |
| `takeover` | "take over" | Finishes someone else's PR, branch, or agent thread, and keeps their credit. |
| `babysit-pr` | "babysit" | Watches a PR/MR through CI and review, and fixes the real findings. |
| `modernize` | "modernize" | Rebases an old PR and decides if it should still exist. |
| `catch-up` | "catch up" | Gets you back into an old thread: drops and cleans up obsolete work, or modernizes it and summarizes where it stands. |
| `council` | "council" | Gets reviews from Claude Fable and Gemini 4 Neon (through `agy`) in parallel, and fixes until they agree. |
| `leaving-pr-comments` | (automatic) | Formats comments that an agent posts on your behalf. |

Some skills call others. Install the ones they need too:

- `full-send` uses `sol-loop`, `file-pr`, and `babysit-pr`.
- `full-stop` uses `full-send`.
- `takeover` uses `modernize`, `file-pr`, `babysit-pr`, and `leaving-pr-comments`.
- `file-pr`, `babysit-pr`, `modernize`, and `catch-up` use `leaving-pr-comments`.
- Most skills read `_shared/forge.md`, which says when to use `gh` or `glab`. The copy commands below include it, because skills link to it by relative path (`../_shared/forge.md`), so it must sit beside them in `~/.claude/skills`.

## Install

```bash
git clone https://github.com/hestud-io/hstack
cp -R hstack/skills/* ~/.claude/skills/   # Claude Code
cp -R hstack/skills/* ~/.codex/skills/    # Codex
```

## Requirements

- An authenticated [GitHub CLI](https://cli.github.com) (`gh`) for GitHub
  repos, and an authenticated [GitLab CLI](https://gitlab.com/gitlab-org/cli)
  (`glab`) for GitLab repos. The skills pick one from `git remote get-url origin`:
  `github.com` means `gh`, anything else means `glab`.
- `python3` for `babysit-pr`'s `pr-wait` script.
- `council` needs the Antigravity CLI (`agy`), signed in, for Gemini 4 Neon.
  In T3 Code, the Antigravity provider is enough.
- `sol-loop` runs a reviewer subagent. The default is a Claude Fable subagent
  through Claude Code's Agent tool. Name another model to override it.

## Make them yours

These are starting points. Edit them. Put personal settings, like which model
reviews in `sol-loop`, in your `CLAUDE.md` or `AGENTS.md`, so you can update the
skills without losing them.

## License

[MIT](LICENSE)
