# Rules for agents working in thedavidweng repositories

These rules apply to every repository owned by `thedavidweng`. A repository's
own `AGENTS.md` can add to them.

## Commits

- Author and committer: `thedavidweng <95214375+thedavidweng@users.noreply.github.com>`.
- No `Co-authored-by` or other trailers.
- No force-push or history rewrite without the owner's approval.

## Pull requests

### Review comments

CodeRabbit (`coderabbitai[bot]`) and Kilo Code Review (`kilo-code-bot[bot]`)
review every PR. Before merging:

1. Read every comment from both: inline comments, review bodies (including
   CodeRabbit's collapsed "Additional comments" and "Outside diff range"
   sections), and summary comments.
2. Judge each one critically. Check the claim against the code, docs or a
   test. A bot being confident is not evidence.
3. Fix real issues with new commits on the PR branch.
4. Do not reply to noise. Record why it was dismissed in your report to the
   owner instead.
5. After pushing a fix, wait for the re-review and for CI to finish.

A CodeRabbit check that reports "Review rate limited" means it did not review
that commit. Say so in the report rather than counting it as a review.

### Merging

- Merge only when every check is green: nothing pending, failing or
  `action_required`.
- Never bypass required reviews, branch protection or rulesets with admin
  rights. If a PR only lacks a required review the author cannot give, leave
  it open and report it.
- Squash merge with an explicit subject and body, so GitHub adds no
  `Co-authored-by` trailers:

  ```sh
  gh pr merge <number> --squash --subject "<type>(<scope>): <summary> (#<number>)" --body ""
  ```

  Then check the squash commit: author `thedavidweng`, no trailers.

### Screenshots for UI changes

A PR that changes anything a user can see (app UI, web pages, CLI/TUI output
layout, generated images) must include screenshots in its body, uploaded as
user attachments with `gh`'s `--attach` flag (gh 2.102.0 or later). Do not
link images hosted elsewhere and do not commit screenshots to the repository.

`--attach` exists on `gh pr create`, `gh pr edit`, `gh pr comment`,
`gh issue create`, `gh issue edit` and `gh issue comment`. Format:
`--attach '<file>#<alt text>'`, repeatable, up to 50 files per command.

```sh
# New PR: the images are appended to the body.
gh pr create --title "feat(ui): ..." --body-file body.md \
  --attach './before.png#Settings page before' \
  --attach './after.png#Settings page after'

# Existing PR: without --body the current body is kept and the images are appended.
gh pr edit 23 --attach './after.png#Settings page after'
```

If the body already references the file, for example `![Before](./before.png)`,
`gh` rewrites that reference to the uploaded asset instead of appending it.
Video files render as a player and take no alt text. If some uploads fail,
`gh` still creates or updates the PR with the rest and exits non-zero, so
check the exit status.

## Tests and CI

A test earns its place only when it fails for a product bug that no cheaper
test catches. The suite may shrink. It must not grow by habit.

Before you add a test:

- Read the tests that already cover the behavior. Extend one of them first.
- For a bug fix, keep one test that fails without the fix, in the lowest layer
  that shows the bug.
- Name the wrong implementation that the test would catch. If you cannot, do
  not add it. A new function alone does not need a test.

Do not write tests that:

- read documentation, manifests, lockfiles, workflows or source text and check
  strings in them
- repeat a constant, a default or a mock's own answer
- run the compiler, linter or formatter to prove its configuration works
- repeat a case that differs only in a literal

When you change a behavior, delete the tests it makes obsolete in the same PR.
Report the number of tests added and removed in the PR.

Flaky tests: fix the cause or delete the test the first time it fails at
random. Do not add retries, longer sleeps or skips.

Slow tests: a test that needs a browser, a simulator, a container, another
platform or more than a few seconds goes in the full lane. The
[CI lanes](README.md#ci-lanes) decide when each lane runs. A failed full run
opens a `ready-for-agent` issue. Fix that issue before you start new work in
the repository.

## Dependabot

Every repository with Dependabot uses the same auto-merge workflow:
copy `templates/dependabot-automerge.yml` from this repository to
`.github/workflows/dependabot-automerge.yml`. It calls the reusable
`.github/workflows/dependabot-automerge.yml`. In the copy, replace `SHA`
with the full commit SHA of a published tag of this repository and `vX`
with that tag.

Eligibility, the deny list, token handling and the required-check guard live in the [reusable workflow](.github/workflows/dependabot-automerge.yml).

- Repository settings it needs: "Allow auto-merge" on, and "Allow GitHub
  Actions to create and approve pull requests" on when the branch requires a
  review.
- Public repositories also need a repository Actions policy that allows
  `pull_request_target`. Since 2026-12-02 GitHub blocks that event on public
  repositories by default, and the caller then ends in `startup_failure`.
  Add one policy named "Allow pull_request_target for metadata-only
  workflows" (`POST /repos/{owner}/{repo}/actions/policies`, enforcement
  `active`, rule `restrict_action_events` listing every supported event)
  whose `workflow_path` includes only the metadata-only workflows that use
  the event: `.github/workflows/dependabot-automerge.yml`, plus `cla.yml` in
  CLA repositories and the label or triage workflows that never check out PR
  code. Private repositories are not affected.

Native auto-merge does not wait for review bots. A CodeRabbit or Kilo finding
on a Dependabot PR does not block the merge by itself, so check open
Dependabot PRs against the review rules above when you work in a repository.

## Repository settings

Every non-fork, non-archived repository uses these settings. Change them
here first, then in the repositories.

- Default branch: `main`.
- Branch protection on `main` (classic protection): required status checks
  (not strict), no required reviews, no required conversation resolution, no
  force pushes, no deletions, admins not enforced. A rule that only the
  owner's admin rights can satisfy is a misconfiguration, not a safeguard.
  Every repository with CI requires at least its `Workflow lint` (or
  equivalent) check.
- Merging: squash only. Squash commit title `PR_TITLE`, message `BLANK`
  (no generated body, so no `Co-authored-by` trailers). Auto-merge allowed,
  "Always suggest updating pull request branches" on, head branches deleted
  after merge.
- Actions: default `GITHUB_TOKEN` permissions read-only; every workflow
  declares its own `permissions`. "Allow GitHub Actions to create and approve
  pull requests" is on only where a workflow opens PRs with `GITHUB_TOKEN`.
- Security: Dependabot alerts and Dependabot security updates on. Public
  repositories: secret scanning and push protection on.
- Dependency updates: Dependabot (`.github/dependabot.yml`) plus the shared
  auto-merge workflow above.
- Reviews: CodeRabbit and Kilo run from their account-level settings. Add a
  repository `.coderabbit.yaml` only for repository-specific instructions.

Per-type differences:

- Homebrew taps: no required checks on `main` (bump and sync PRs are merged by
  their own checked workflows), so the Dependabot workflow skips them.
- This repository: Dependabot keeps the pins in the shared workflows current
  and `Workflow lint` is the required check, but there is no auto-merge
  caller, because `.github/workflows/dependabot-automerge.yml` is the shared
  workflow itself. Merge its Dependabot PRs by hand once they are green, then
  publish a new tag before bumping the callers.
- AGPL projects (OpenKara, tg-drive, sukiru, vapourfly and similar): a CLA
  workflow; keep `thedavidweng-release[bot]` and `dependabot[bot]` on its
  allowlist.
- Repositories without CI keep a required review until they get a
  `Workflow lint` check, because removing it would leave `main` with no
  protection at all.

## Releases

Repositories that use release-please call `.github/workflows/release-please.yml`
from this repository. Use the GitHub App credentials required by that workflow, not a PAT.
