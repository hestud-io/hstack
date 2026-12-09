---
name: council
description: Trigger this if the user says 'council'.
---

# Council

Before an audit, address outstanding PR comments, fix known issues, and run
relevant checks. Give council the updated implementation; do not defer known
fixes until reviews return. If the user wants to discard the implementation
and explore new ideas, skip fixes to code being replaced.

Bring in delegates from different providers to help with the user's request,
usually for review or feedback, at high reasoning effort. If the user's
instructions name council members, use those. Otherwise the council is:

| Delegate | Provider | How to run it |
| --- | --- | --- |
| Claude Fable | Anthropic | T3: model `claude-fable-5-2`, effort `high`. Agent tool: `model: "fable"` |
| Gemini 4 Neon | Google, through Antigravity | T3: model `gemini-4-neon`, `thought_level: high`. `agy` CLI: `gemini-4-neon-high` |

If a third provider is enabled, such as Codex with GPT Sol, add its flagship
model as a third delegate.

In T3 Code, use `orchestrator_capabilities` to resolve the models, then
`delegate_task` to start one delegate per model in parallel. Gemini 4 Neon is
provider `antigravity`, model `gemini-4-neon`, option `thought_level: high`.

Elsewhere, use the harness's subagent tools for Claude. Run Gemini with the
`agy` CLI in a background shell, read-only, from the repository root:

```bash
agy --model gemini-4-neon-high --mode plan --print-timeout 0 -p "<brief>"
```

The CLI model id includes the thought level. Put `-p "<brief>"` last: `-p`
takes the next argument as the prompt. If `agy` is not installed or
not signed in, or a named member is unavailable, report it instead of
substituting.

Give each delegate the request and relevant context. For review or feedback,
keep their work read-only. Collect their responses and summarize the useful
findings, disagreements, and recommended next steps.

Do not wait idle. When a result arrives, check its findings against the code
at once and decide what to fix while the other delegates run. Do not edit
files while a delegate still reviews the same checkout. If the user's
instructions mark a delegate as non-blocking, do not wait for it; treat a
late result as feedback and do not record its score.

For a code review, ask each delegate for a score out of 10.
Count each full review pass as one round.
A fresh review after fixes starts a new round.

If the work ends in a pull request, put the results in the PR description.
Put this section before the model and harness line at the end:

```markdown
## Council review

Rounds: 2

| Delegate | Round 1 | Round 2 |
| --- | --- | --- |
| Claude Fable | 7/10 | 9/10 |
| Gemini 4 Neon | 8/10 | 10/10 |
```

If a delegate gives no score, write `no score`. Do not invent one.
If the PR is open, edit the description. Do not post a comment for this.
If there is no PR, put the same results in the final reply only.

If you agree with their recommendations, make the changes and request a fresh
review after. Continue this process until all delegates are satisfied with the
outcome.

Do not let repeated reviews result in scope creep. It is your job to fight to
keep scope limited.
