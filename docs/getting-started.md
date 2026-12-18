# Getting started: put a repo on the paved road

This takes a repo from nothing to "every PR is checked, every merge deploys to dev and staging, and prod waits for approval."

## 1. Copy the template

Copy everything under [`templates/repo/`](../templates/repo/) into the root of your repo:

```bash
cp -R path/to/software-factory/templates/repo/. path/to/your-repo/
```

Then edit `.github/workflows/pipeline.yml`:

- `language`: `node`, `python`, `java-maven`, `java-gradle`, `dotnet` or `custom`. Override any step with `install-command`, `lint-command`, `test-command` or `build-command`.
- `codeql-languages`: e.g. `'["python"]'`, or `""` to skip CodeQL.
- Pick a cloud: `deploy-azure.yml`, `deploy-gcp.yml` or `deploy-aws.yml`.
- `deploy-command`: replace the `echo` placeholders with your real deploy.

Also update `CODEOWNERS` and `README.md`.

## 2. Let your repo call the factory's workflows

While the factory repo is **private**, other repos can't use its workflows until you allow it:

Factory repo → **Settings → Actions → General → Access** → choose *Accessible from repositories owned by the user* (or *by the organization*, once it lives in an org).

## 3. Create the environments and branch rules

```bash
scripts/setup-repo.sh OWNER/REPO
```

This creates:

| Environment | Rules |
|---|---|
| `dev` | none, deploys automatically after merge |
| `staging` | none, deploys automatically after dev |
| `prod` | **required reviewer** (Gate 3), deploys from `main` only |

and a ruleset on `main` (Gate 2):

- changes only via pull request, with one approval from a code owner
- `CI / Build and test` and `Security / Secret scan` must pass
- no force-pushes or deletion

Working alone? GitHub won't let you approve your own PR, so use `REQUIRED_APPROVALS=0 scripts/setup-repo.sh OWNER/REPO`. Checks are still required.

Prefer the UI? Settings → Environments for the environments, and Settings → Rules → Rulesets → *Import a ruleset* with [`templates/repo/.github/rulesets/main.json`](../templates/repo/.github/rulesets/main.json).

## 4. Connect your cloud

Follow [cloud-oidc.md](cloud-oidc.md) to set up OIDC trust, then add the variables it lists to **each** environment (Settings → Environments → *env* → Environment variables). Use separate cloud identities for dev, staging and prod.

## 5. Try it

1. Open a PR with a small change. CI and security checks run, and the PR can't merge until they pass and it's reviewed.
2. Merge it. The pipeline deploys to `dev`, then `staging`, then pauses at `prod`.
3. Open the run in the Actions tab and approve the `prod` deployment.

## Plan limits (free personal accounts)

On a free GitHub plan, some features only work on **public** repos:

| Feature | Free, private repo | Fix |
|---|---|---|
| Required reviewers on `prod` (Gate 3) | not available | make the repo public, or GitHub Pro / Team |
| Rulesets / branch protection (Gate 2) | not enforced | same |
| CodeQL, dependency review | need GitHub Advanced Security | set `codeql-languages: ""` and `enable-dependency-review: false` |
| gitleaks secret scan | works | |

## Troubleshooting

- **"workflow was not found" / "not allowed to use reusable workflow"**: step 2 wasn't done, or the `uses:` path has a typo.
- **Cloud login fails with a subject or audience error**: the OIDC trust doesn't match the repo and environment. Check the subject in [cloud-oidc.md](cloud-oidc.md).
- **Required check never reports**: the check name in the ruleset must match `<caller job name> / <called job name>`, e.g. `CI / Build and test`.
