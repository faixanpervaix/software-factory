# Cloud OIDC setup

The deploy workflows never use stored passwords or keys. GitHub issues a short-lived OIDC token for each run, and the cloud trusts tokens from your repo **and environment** only.

Because every deploy job runs in a GitHub Environment, the token's subject is:

```
repo:OWNER/REPO:environment:ENV
```

for example `repo:my-user/my-service:environment:prod`. Trust exactly that, one identity per environment, so a dev deploy can never act in prod.

Replace `OWNER/REPO`, names and IDs below with your own.

## Azure

1. Create an app registration (or a user-assigned managed identity) per environment, e.g. `my-service-prod-deployer`.
2. Add a federated credential:
   ```bash
   az ad app federated-credential create --id <APP_OBJECT_ID> --parameters '{
     "name": "github-prod",
     "issuer": "https://token.actions.githubusercontent.com",
     "subject": "repo:OWNER/REPO:environment:prod",
     "audiences": ["api://AzureADTokenExchange"]
   }'
   ```
3. Grant it the smallest role it needs, scoped to the resource group:
   ```bash
   az role assignment create --assignee <APP_CLIENT_ID> --role Contributor \
     --scope /subscriptions/<SUBSCRIPTION_ID>/resourceGroups/<RESOURCE_GROUP>
   ```
4. Environment variables: `AZURE_CLIENT_ID`, `AZURE_TENANT_ID`, `AZURE_SUBSCRIPTION_ID`.

## Google Cloud

1. Create a workload identity pool and a GitHub provider (once per project):
   ```bash
   gcloud iam workload-identity-pools create github --location=global
   gcloud iam workload-identity-pools providers create-oidc github \
     --location=global --workload-identity-pool=github \
     --issuer-uri=https://token.actions.githubusercontent.com \
     --attribute-mapping="google.subject=assertion.sub,attribute.repository=assertion.repository" \
     --attribute-condition="assertion.repository == 'OWNER/REPO'"
   ```
2. Create a service account per environment and let the matching subject use it:
   ```bash
   gcloud iam service-accounts create prod-deployer
   gcloud iam service-accounts add-iam-policy-binding \
     prod-deployer@<PROJECT_ID>.iam.gserviceaccount.com \
     --role=roles/iam.workloadIdentityUser \
     --member="principal://iam.googleapis.com/projects/<PROJECT_NUMBER>/locations/global/workloadIdentityPools/github/subject/repo:OWNER/REPO:environment:prod"
   ```
3. Grant the service account only the roles it needs (e.g. `roles/run.developer`).
4. Environment variables: `GCP_WORKLOAD_IDENTITY_PROVIDER` (`projects/<PROJECT_NUMBER>/locations/global/workloadIdentityPools/github/providers/github`), `GCP_SERVICE_ACCOUNT`, `GCP_PROJECT_ID`.

## AWS

1. Add GitHub as an identity provider (once per account): IAM → Identity providers → OpenID Connect, URL `https://token.actions.githubusercontent.com`, audience `sts.amazonaws.com`.
2. Create a role per environment with this trust policy:
   ```json
   {
     "Version": "2012-10-17",
     "Statement": [{
       "Effect": "Allow",
       "Principal": { "Federated": "arn:aws:iam::<ACCOUNT_ID>:oidc-provider/token.actions.githubusercontent.com" },
       "Action": "sts:AssumeRoleWithWebIdentity",
       "Condition": {
         "StringEquals": {
           "token.actions.githubusercontent.com:aud": "sts.amazonaws.com",
           "token.actions.githubusercontent.com:sub": "repo:OWNER/REPO:environment:prod"
         }
       }
     }]
   }
   ```
3. Attach only the permissions the deploy needs.
4. Environment variables: `AWS_ROLE_ARN`, `AWS_REGION`.
