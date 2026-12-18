#!/usr/bin/env bash
# Applies the paved-road settings to a repo that uses the factory:
#   - Dependabot alerts and the dependency graph (needed by dependency review)
#   - GitHub Environments dev, staging, prod (prod needs approval: Gate 3)
#   - A ruleset on the default branch (PR review + required checks: Gate 2)
#
# Usage:
#   scripts/setup-repo.sh OWNER/REPO [PROD_REVIEWER_LOGIN]
#
# Environment variables:
#   REQUIRED_APPROVALS  PR approvals needed on main (default 1). Use 0 when you
#                       work alone, since GitHub won't let you approve your own PR.
#   SKIP_RULESET=1      Only create the environments.
#
# Needs: gh (logged in, with admin rights on the repo) and jq.
# Note: on a free personal account, required reviewers on environments and
# rulesets only work on PUBLIC repos (or with GitHub Pro).
set -euo pipefail

repo="${1:?Usage: $0 OWNER/REPO [PROD_REVIEWER_LOGIN]}"
reviewer="${2:-$(gh api user --jq .login)}"
approvals="${REQUIRED_APPROVALS:-1}"
script_dir="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ruleset_file="$script_dir/../templates/repo/.github/rulesets/main.json"

command -v gh >/dev/null || { echo "gh is required" >&2; exit 1; }
command -v jq >/dev/null || { echo "jq is required" >&2; exit 1; }

echo "Repo:              $repo"
echo "Prod reviewer:     $reviewer"
echo "Required approvals on main: $approvals"
echo

reviewer_id="$(gh api "users/$reviewer" --jq .id)"

# Dependency review needs the dependency graph; enabling Dependabot alerts turns it on.
echo "Enabling Dependabot alerts and the dependency graph"
gh api -X PUT "repos/$repo/vulnerability-alerts" --silent ||
  echo "  Could not enable them (needs GitHub Advanced Security on private repos)" >&2

# dev and staging: open to any branch that the pipeline deploys from.
for env in dev staging; do
  echo "Creating environment: $env"
  gh api -X PUT "repos/$repo/environments/$env" --silent
done

# prod: required reviewer (Gate 3) and deploys only from main.
echo "Creating environment: prod (reviewer: $reviewer, branch: main)"
jq -n --argjson id "$reviewer_id" '{
  wait_timer: 0,
  prevent_self_review: false,
  reviewers: [{type: "User", id: $id}],
  deployment_branch_policy: {protected_branches: false, custom_branch_policies: true}
}' | gh api -X PUT "repos/$repo/environments/prod" --input - --silent

existing_policy="$(gh api "repos/$repo/environments/prod/deployment-branch-policies" \
  --jq '.branch_policies[] | select(.name == "main") | .id')"
if [ -z "$existing_policy" ]; then
  gh api -X POST "repos/$repo/environments/prod/deployment-branch-policies" \
    -f name=main -f type=branch --silent
fi

if [ "${SKIP_RULESET:-0}" = "1" ]; then
  echo "Skipping ruleset (SKIP_RULESET=1)"
  exit 0
fi

echo "Applying ruleset to the default branch"
ruleset="$(jq --argjson n "$approvals" '
  (.rules[] | select(.type == "pull_request") | .parameters) |= (
    .required_approving_review_count = $n
    | if $n == 0 then .require_code_owner_review = false | .require_last_push_approval = false else . end
  )' "$ruleset_file")"

existing_ruleset="$(gh api "repos/$repo/rulesets" --jq '.[] | select(.name == "main") | .id')"
if [ -n "$existing_ruleset" ]; then
  echo "$ruleset" | gh api -X PUT "repos/$repo/rulesets/$existing_ruleset" --input - --silent
else
  echo "$ruleset" | gh api -X POST "repos/$repo/rulesets" --input - --silent
fi

echo
echo "Done. Next: add your cloud's OIDC variables to each environment (see docs/cloud-oidc.md)."
