# Forge: GitHub or GitLab

**In T3 Code, use its tools, on GitHub and on GitLab:** `pull_request_create`,
`pull_request_read`, `pull_request_merge`, `pull_request_update`, `ci_logs` and
`watch_pull_request` (load them with ToolSearch). The CLI table below is for
what they do not cover, and for sessions outside T3 Code.

Skills say "PR/MR". Pick the CLI once, from the origin remote:

```bash
git remote get-url origin
```

- Contains `github.com`: GitHub. Use `gh`.
- Anything else: GitLab, often self-hosted. Use `glab`.

If the user names the forge, or the remote is a mirror, follow the user. Do not
mix the two CLIs on one PR/MR.

| Task | GitHub (`gh`) | GitLab (`glab`) |
|---|---|---|
| Find the PR/MR for the branch | `gh pr view --json number,url,state` | `glab mr list --source-branch <branch>` |
| Create | `gh pr create` | `glab mr create -t <title> --description-file <file> -b <base> --yes` (push the branch first) |
| Read state, head, mergeability | `gh pr view <n> --json state,headRefOid,mergeStateStatus,isDraft` | `glab mr view <n> --output json` (`state`, `sha`, `draft`, `detailed_merge_status`, `has_conflicts`, `head_pipeline`) |
| Checks | `gh pr checks <n>` | `glab ci status`, `glab ci get`, `glab ci view` |
| Failed job log | `gh run view --log-failed` | `glab ci trace <job-name-or-id>` |
| Unresolved threads | GraphQL `reviewThreads` | `glab mr note list <n> --state unresolved`, or `glab api projects/:id/merge_requests/<iid>/discussions --paginate` |
| Comment | `gh pr comment <n> -F <file>` | `glab mr note create <n> -m "<text>"` |
| Reply to a thread | GraphQL or `gh api` | `glab mr note create <n> --reply <discussion-id> -m "<text>"` |
| Resolve a thread | GraphQL `resolveReviewThread` | `glab mr note resolve <discussion-id> <n>` |
| Check out | `gh pr checkout <n>` | `glab mr checkout <n>` |
| Rebase on the server | none | `glab mr rebase <n>` (otherwise rebase locally and push) |
| Merge | `gh pr merge <n>` | `glab mr merge <n> --sha <head> --auto-merge=false --yes` |
| Draft off | `gh pr ready <n>` | `glab mr update <n> --ready` |
| Raw API | `gh api repos/<owner>/<repo>/...` | `glab api projects/:id/...` (`:id` comes from the checkout; pass `--hostname <host>` outside it) |

On GitLab, `glab mr merge` enables auto-merge by default, so always pass
`--auto-merge=false`. Check the pipeline yourself and merge only when the gate
passes. `mergeable`
in `detailed_merge_status` is GitLab's own verdict. `need_rebase` means BEHIND,
and `has_conflicts` means DIRTY.

Pass `-R <group/project>` to `glab` commands and `--repo <owner/name>` to `gh`
when you are not in the checkout.
