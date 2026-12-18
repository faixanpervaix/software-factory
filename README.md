# Software Factory

A paved road from PRD to production. Teams get a repo template, reusable CI, security and deploy pipelines, and three human approval gates, so they can spend their time on the feature instead of on the plumbing.

## The flow

```
PRD (Jira / Confluence / GitHub issue)
  -> Feature issue
  -> spec + plan + tasks                       [Gate 1: human approves]    (Phase 2)
  -> one PR per task
  -> CI + security checks
  -> code owner review and merge               [Gate 2: human approves]
  -> deploy dev -> staging
  -> deploy prod                               [Gate 3: human approves]
```

Phase 1 (this repo today) provides the pipeline and Gates 2 and 3. Phase 2 adds the AI-generated spec, plan and tasks, and coding agents.

## What's in here

| Path | What it is |
|---|---|
| [`.github/workflows/ci.yml`](.github/workflows/ci.yml) | Reusable CI: install, lint, build, test. Defaults for Node, Python, Java (Maven/Gradle) and .NET, or bring your own commands. |
| [`.github/workflows/security.yml`](.github/workflows/security.yml) | Reusable security checks: gitleaks secret scan, dependency review, CodeQL. |
| [`.github/workflows/deploy-azure.yml`](.github/workflows/deploy-azure.yml) | Reusable deploy to Azure via OIDC. |
| [`.github/workflows/deploy-gcp.yml`](.github/workflows/deploy-gcp.yml) | Reusable deploy to Google Cloud via Workload Identity Federation. |
| [`.github/workflows/deploy-aws.yml`](.github/workflows/deploy-aws.yml) | Reusable deploy to AWS via OIDC. |
| [`.github/workflows/self-test.yml`](.github/workflows/self-test.yml) | The factory's own CI: lints every workflow and script. |
| [`templates/repo/`](templates/repo/) | Files to copy into a new repo: pipeline, issue templates (Feature, Task), PR template, CODEOWNERS, branch ruleset. |
| [`scripts/setup-repo.sh`](scripts/setup-repo.sh) | Creates the `dev`/`staging`/`prod` environments and the branch ruleset on a repo. |
| [`docs/`](docs/) | [Getting started](docs/getting-started.md) and [cloud OIDC setup](docs/cloud-oidc.md). |

No cloud credentials are stored anywhere: every deploy uses short-lived OIDC tokens, and the IDs it needs are plain variables on each GitHub Environment.

## Quick start

See [docs/getting-started.md](docs/getting-started.md). In short:

1. Copy `templates/repo/` into your repo and edit `pipeline.yml` for your stack and cloud.
2. Allow your repo to call this factory's workflows (needed while the factory is private).
3. Run `scripts/setup-repo.sh OWNER/REPO` to create the environments and branch rules.
4. Set up OIDC for your cloud and add its variables to each environment.

## Versioning

Consuming repos call workflows by ref, e.g. `ci.yml@main`. Once the workflows settle, tag releases (`v1.0.0`, plus a moving `v1` tag) and have repos pin to `@v1`. Breaking changes to inputs or behaviour get a new major version.

## Roadmap

- **Phase 1, paved road** (this repo): template, reusable CI/security/deploy, environments with a prod gate
- **Phase 2, AI in the loop:** coding-standards instructions file, spec-driven Feature -> spec/plan/tasks (Gate 1), coding agent and AI code review
- **Phase 3, intake:** sync Jira / Confluence into GitHub issues
- **Phase 4, measure:** lead time, PR cycle time, AI-PR acceptance rate, escaped defects
- **Phase 5, scale:** per-stack starters, onboarding guide, versioned releases
