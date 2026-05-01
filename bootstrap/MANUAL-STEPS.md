# Bootstrap — Manual Steps

These actions must be completed **before** running any `terraform apply`. They cannot be
automated: AWS requires interactive console sessions for root MFA enrollment, and there is
no chicken-and-egg path around IAM user creation from an unauthenticated state.

Complete every step in order. Do not skip ahead.

---

## Step 1 — Enable MFA on the AWS root account

1. Sign in to the AWS Console as **root** (email + password).
2. Click your account name (top right) → **Security credentials**.
3. Under **Multi-factor authentication (MFA)**, click **Assign MFA device**.
4. Choose **Authenticator app**.
5. Open **1Password** → create a new item → **One-Time Password**.
6. Scan the QR code with 1Password and enter two consecutive TOTP codes to confirm.
7. Save the item in 1Password as: `AWS root MFA — Bitácora`.
8. Verify: sign out, sign back in as root — MFA prompt should appear.

> **Why root MFA first:** Any subsequent IAM action can be reversed. A compromised root account
> without MFA cannot be recovered without AWS Support involvement. This step is non-negotiable.

---

## Step 2 — Create IAM user `primo`

1. In the AWS Console, navigate to **IAM → Users → Create user**.
2. Username: `primo`
3. **Do not** enable console access — programmatic only.
4. Permissions: **Attach policies directly** → select `AdministratorAccess`.
5. Click through to create the user.
6. On the user detail page: **Security credentials → Create access key**.
7. Use case: **Command Line Interface (CLI)**.
8. Copy both the **Access key ID** and **Secret access key** — this is the only time the secret is shown.
9. Save both values to **1Password** as: `AWS IAM primo access keys`.

> **Why AdministratorAccess:** Phase 1 provisions IAM roles, S3, DynamoDB, EC2, VPC, Route 53,
> and CloudWatch — nearly every service. Narrowing permissions is a Phase 2 task once the full
> resource inventory is stable. Using least-privilege before knowing the full resource graph
> produces more churn than it reduces risk at this stage.

---

## Step 3 — Configure AWS CLI profile `primo`

On the local machine (Mac):

```bash
aws configure --profile primo
```

Enter the values saved in 1Password:

```
AWS Access Key ID:     <from 1Password>
AWS Secret Access Key: <from 1Password>
AWS Default region:    us-east-1
AWS Default output:    json
```

Verify the profile is working:

```bash
aws sts get-caller-identity --profile primo
```

Expected output (account ID will vary):

```json
{
    "UserId": "AIDAEXAMPLEXXXXXXXX",
    "Account": "123456789012",
    "Arn": "arn:aws:iam::123456789012:user/primo"
}
```

If this returns an error, recheck the access key values in `~/.aws/credentials`.

---

## Step 4 — Apply the $100 AWS credit

1. Locate the AWS promotional credit code (from GitHub Student Pack, AWS Activate, or direct grant).
2. In the AWS Console: **Billing and Cost Management → Credits → Redeem credit**.
3. Enter the code and click **Redeem**.
4. Verify the credit appears under **Credits** with the correct expiration date.

> **Credit math:** ~$11/mo after Free Tier expires (12 months from account creation). $100 credit
> covers approximately 9 months post-Free-Tier. Set a billing alarm in AWS-01 before the credit
> balance drops below $20.

---

## Step 5 — Verify and proceed

Checklist before running `terraform init` in `bootstrap/`:

- [ ] Root MFA is active — confirmed by signing in with MFA challenge
- [ ] IAM user `primo` exists with `AdministratorAccess`
- [ ] Access keys saved in 1Password
- [ ] `aws sts get-caller-identity --profile primo` returns user ARN
- [ ] AWS credit applied and visible in Billing console

Once all five items are checked, proceed:

```bash
cd bootstrap
terraform init
terraform plan    # verify: no unexpected resources
terraform apply
```

After `bootstrap/` apply completes, continue to `environments/phase1/` per the root
[README.md](../README.md#how-to-apply).

---

## Post-bootstrap cleanup

After state has been migrated to S3 (`terraform init -migrate-state`):

```bash
# Remove local state files — state now lives in S3
rm -f bootstrap/terraform.tfstate bootstrap/terraform.tfstate.backup
```

Do not commit these files (`.gitignore` already excludes `*.tfstate*`).

---

## Manual teardown (IAM user and root MFA)

`make teardown` does **not** remove the IAM user `primo` or root MFA — these are out-of-band
and intentionally not Terraform-managed.

To fully decommission the AWS account:

1. **Delete IAM user `primo`:**
   IAM → Users → `primo` → Delete user → confirm.
   Also delete the access keys from 1Password.

2. **Deactivate root MFA (only if closing the account):**
   Sign in as root → Security credentials → MFA → Deactivate.
   Remove the 1Password TOTP item.

3. **Close the AWS account (if applicable):**
   Billing → Account → Close account.
   This is irreversible. Confirm all resources are destroyed first.
