# TaskFlow - GitHub Actions + AWS CI/CD

This package contains the TaskFlow Flask app and a GitHub Actions pipeline. The application listens on **port 5000** and exposes `GET /health`.

## Pipeline stages

1. **Lint and test:** Flake8 and Pytest.
2. **Infrastructure bootstrap:** CloudFormation creates ECR, an encrypted/versioned S3 artifact bucket, CodeDeploy application/deployment group, and DynamoDB audit table. This runs before the image push so the ECR repository exists on the first run.
3. **Container:** Docker build, Trivy critical-vulnerability scan, push to Amazon ECR.
4. **Deployment:** GitHub Actions packages the CodeDeploy revision, uploads it to S3 and starts CodeDeploy. The EC2 hooks pull and run the exact ECR image tag for the commit.
5. **Audit:** DynamoDB stores run ID, commit SHA, GitHub actor, timestamp, elapsed seconds and stage results.

## Before running the workflow

This lab template deploys to an **existing EC2 instance**. It does not create an EC2 instance or configure the EC2 instance profile. The target instance must:

- Be Linux and have the AWS CodeDeploy agent installed and running.
- Have Docker and AWS CLI available (the hook installs Docker on Amazon Linux/Ubuntu if missing; AWS CLI must already exist).
- Have an instance profile allowing ECR image pull (`ecr:GetAuthorizationToken`, and `ecr:BatchCheckLayerAvailability`, `ecr:GetDownloadUrlForLayer`, `ecr:BatchGetImage` on the repository).
- Have the tag `Project=taskflow` (or match the `EC2_PROJECT_TAG_VALUE` repository variable).
- Be reachable from the internet/NAT or have suitable VPC endpoints for ECR, S3 and AWS APIs.
- Permit inbound TCP 5000 from your test client. Do not expose this port publicly in production.

The deployment is in-place on EC2. A single-instance in-place deployment can cause brief downtime; `OneAtATime` does not make a single instance zero-downtime.

## GitHub configuration

In repository **Settings → Secrets and variables → Actions**, add:

**Secret**
- `AWS_GITHUB_ACTIONS_ROLE_ARN`: ARN of an IAM role trusted for GitHub OIDC. Trust the GitHub OIDC provider `token.actions.githubusercontent.com`, audience `sts.amazonaws.com`, and subject `repo:Aishwaryareddy2194/taskflow-python-app:ref:refs/heads/main`. The role needs permissions for CloudFormation stack deploy/describe, ECR login/push, S3 upload, CodeDeploy create-deployment, DynamoDB put-item, and required `iam:PassRole` for the CodeDeploy service role created by the stack. For a lab, scope permissions to the resources where practical.

**Variables**
- `AWS_REGION`: AWS region, e.g. `ap-south-1` or `us-east-1`.
- `EC2_PROJECT_TAG_VALUE`: `taskflow` if the EC2 tag is `Project=taskflow`.

Also ensure the GitHub OIDC IAM identity provider exists in the AWS account. Create the bootstrap GitHub OIDC role before the first workflow run; the CloudFormation template here does not create that bootstrap role.

## Run it

1. Commit and push this project to the `main` branch of `Aishwaryareddy2194/taskflow-python-app`.
2. Open GitHub → **Actions** → **TaskFlow CI/CD**.
3. Select **Run workflow** or push a commit to `main`.
4. Review each stage. A critical Trivy finding intentionally fails the Docker stage and blocks later stages.
5. After successful CodeDeploy, browse to `http://EC2-PUBLIC-IP:5000` and verify `http://EC2-PUBLIC-IP:5000/health`.

## Local run

```bash
python -m venv .venv
source .venv/bin/activate  # Windows: .venv\Scripts\activate
pip install -r requirements.txt
python app.py
```

## Important notes

- `buildspec.yml` is not used by this GitHub Actions pipeline; it can remain in the repository for a separate CodeBuild exercise.
- The workflow uses GitHub OIDC; do not store long-lived AWS access keys in GitHub secrets.
- The `TASKFLOW_SECRET_KEY` environment variable in `scripts/start_server.sh` is a lab placeholder. Set a strong value through a secure deployment secret mechanism before production use.
- SQLite data is persisted on EC2 at `/opt/taskflow-data` using a Docker volume. Back it up before terminating the instance.
- `cloudformation.yml` manages only the resources listed in the template. It does not create the EC2 host, instance profile, or GitHub OIDC bootstrap role.
