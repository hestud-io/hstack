---
name: council
description: Trigger this if the user says 'council'.
---

# Council

Before auditing, address outstanding PR comments, fix known issues, and run
checks (skip fixes to code being replaced).

Run read-only delegates from different providers in parallel, at high
reasoning effort. If the user names council members, use those. Otherwise the
council is:

| Delegate | Provider | How to run it |
| --- | --- | --- |
| Claude Fable | Anthropic | T3: model `claude-fable-5-2`, effort `high`. Agent tool: `model: "fable"` |
| Gemini 4 Neon | Google, through Antigravity | T3: provider `antigravity`, model `gemini-4-neon`, `thought_level: high`. `agy` CLI: `gemini-4-neon-high` |

If a third provider is enabled, such as Codex with GPT Sol, add its flagship
model as a third delegate.

In T3 Code, use `orchestrator_capabilities` to resolve the models, then
`delegate_task` to start one delegate per model. Elsewhere, use the harness's
subagent tools for Claude, and run Gemini with the `agy` CLI in a background
shell, read-only, from the repository root:

```bash
agy --model gemini-4-neon-high --mode plan --print-timeout 0 -p "<brief>"
```

Put `-p "<brief>"` last: `-p` takes the next argument as the prompt. If `agy`
is not installed or not signed in, or a named member is unavailable, report it
instead of substituting.

For code reviews or `council N`, ask each delegate for a score out of 10. Tell
them to flag low-value or redundant tests and not deduct points for missing
permanent tests on narrow fixes or UI polish when proof is provided.

## Running rounds

- Verify each delegate's findings against the code as results arrive, but do
  not edit files until all delegates finish the round.
- Fix real bugs and run fresh rounds until every delegate hits `N/10` (or is
  satisfied).
- Fight scope creep: never add tests or helpers just to chase nits or higher
  scores. If the PR size starts to grow meaningfully from review changes, stop
  immediately and check with the user.

## Reporting

Report all results in the thread. If a PR is open, edit the PR description (do
not post a comment) to place this table before the final attribution line:

```markdown
## Council review

Rounds: 2

| Delegate | Round 1 | Round 2 |
| --- | --- | --- |
| Claude Fable | 7/10 | 9/10 |
| Gemini 4 Neon | 8/10 | 10/10 |
```

Write `no score` if a delegate omits one; never invent a score.
