---
name: atlassian-routing
description: House rules for every Atlassian (Jira, Confluence, Bitbucket) action performed through the `twg` CLI - comment prefixes, token discipline, bounded JQL, PR threading, credit-cost avoidance. Triggers on ticket keys (PROJ-123), PR references, sprint/board mentions, or any Jira/Bitbucket/Confluence request. Use together with the twg-owned `twg`, `twg-jira`, `twg-confluence` skills, which own command semantics.
---

# Atlassian Routing — house rules for `twg`

`twg` is the single CLI for all Atlassian work on this machine (Jira, Confluence, Bitbucket); it replaced the retired `atlcli` and `bkt` wrappers. Command semantics are owned by the twg-installed skills — this skill only adds the rules those skills cannot know.

## How the layers fit

| Layer | Owns | Where |
|---|---|---|
| `twg`, `twg-jira`, `twg-confluence`, `twg-setup` | Command semantics, product write-safety, output handling | twg-owned links in `~/.agents/skills/` (installed/refreshed by `twg skills install`) |
| **This skill** | Personal policy on top of them | chezmoi-managed `~/.agents/skills/atlassian-routing/` |
| `twg help` | Exact arguments, choices, defaults | `twg help <terms>`, `twg help describe "<command path>"`, `twg help discover-skills "<topic>"` |

**Never guess command names, flags, or arguments.** Load the relevant twg skill or run `twg help describe "jira workitem get"` first. The command *names* below are stable entry points from Atlassian's catalog; their flags are not listed here on purpose.

## Entry points (verify flags with `twg help describe`)

| Need | Command |
|---|---|
| Auth / connectivity | `twg doctor` · `twg login` |
| What my token can reach | `twg access` |
| Jira work item | `twg jira workitem get` · `query` (JQL) · `search` (fuzzy) · `comment create` · `transition` · `worklog add` |
| Sprint / board | `twg jira sprint snapshot` · `twg jira board sprints query` |
| Confluence page | `twg confluence content get` · `search query` (CQL) |
| Bitbucket PR | `twg bitbucket pull-requests get` · `diff` · `comment create` · `merge` |
| Pipeline | `twg bitbucket pipeline tail` · `latest-failure` |
| PRs needing my attention | `twg bitbucket inbox` |

## Rules

1. **Every comment, inline comment, and reply MUST start with the literal prefix `[agent] `** — the first thing in the body, no exceptions.
2. **Read through field selection — never dump raw JSON into the conversation.** An unfiltered work item is 10–50k tokens. Check the response shape once with a byte cap (`| head -c 2000`), then select only the fields needed. Cap unknown output with `head -c 4000`.
3. **Bounded JQL only.** Always scope: `project = X`, `sprint in openSprints()`, `assignee = currentUser()`, or `status != Closed`. Unbounded JQL is rejected server-side.
4. **No raw `curl`/`wget`/fetch to Atlassian.** `twg` only — raw calls leak auth tokens into session logs. Never print tokens or auth state.
5. **Inline PR comments only on lines present in the PR diff.** Run the diff first and verify the line exists.
6. **PR replies ALWAYS thread** onto the parent comment — never as a new top-level comment.
7. **Discover valid transitions before transitioning** (`twg jira workitem transitions query`).
8. **JSM projects use `twg jsm request create`**, not `twg jira workitem create`.
9. **Avoid credit-costing commands for routine work.** Commands marked **Enriched** burn Rovo credits (`twg rovo search`, `twg context *`, `twg work *`, graph `twg pull-requests *`, `twg jira workitem similar`, and flag-gated enrichment like `--include-slack`). Use the Free `twg jira|confluence|bitbucket ...` commands unless enrichment is explicitly requested.
