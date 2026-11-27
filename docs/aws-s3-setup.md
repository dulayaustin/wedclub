# AWS S3 setup for Wedclub

Production stores every uploaded file — supplier/venue **contracts**, **packages**,
and remittance **receipts** — in **Amazon S3** via Active Storage. This guide creates
the bucket, locks it down, and issues the app a least-privilege key.

It is written to be re-run from scratch against **any** AWS account, so use it again
if you move from a personal account to a company one (see
[Moving to a different AWS account](#moving-to-a-different-aws-account)).

Development stays on **local disk** — see [Development storage](#development-storage).

## What you end up with

| Piece | Value |
|---|---|
| Region | **Asia Pacific (Singapore)** `ap-southeast-1` |
| Bucket | `wedclub-production`, private, versioned |
| IAM user | `wedclub-app-production`, scoped to that one bucket |
| Credentials | `aws.access_key_id` / `aws.secret_access_key` in encrypted production credentials |
| Read by | `config/storage.yml` → `amazon:` service |

Singapore is deliberate: same region as the Hetzner app server and the managed
Postgres cluster, so uploads don't cross an ocean on the way out.

**No CORS configuration is needed.** Uploads post to Rails
(`attachment_form_controller.js` uses XHR for the progress bar) and Rails streams to
S3 — the browser never talks to S3 directly. Only revisit this if the app ever
switches to Active Storage **direct uploads**.

---

## 1. Secure the account

Do this before the bucket exists, not after.

1. **MFA on the root user.** Sign in as root → account menu (top-right) →
   **Security credentials** → *Multi-factor authentication (MFA)* → **Assign MFA
   device** → Authenticator app → scan the QR → enter two consecutive codes.
2. **Budget alarm.** Account menu → **Billing and Cost Management** → **Budgets** →
   **Create budget** → **Use a template (simplified)** → **Monthly cost budget** →
   set ~`$10` and your email. Cheap insurance against a misconfiguration looping.
3. **Admin user for daily use.** **IAM** → **Users** → **Create user** →
   name `austin` → check **Provide user access to the AWS Management Console** →
   **Next** → **Attach policies directly** → `AdministratorAccess` → **Create user**.

Sign out of root and use the admin user from here on. Root is for billing and
account-level changes only.

---

## 2. Create the bucket

**Set the region first** — top-right region selector → **Asia Pacific (Singapore)
ap-southeast-1**. Buckets cannot be moved between regions afterward.

**S3** → **Buckets** → **Create bucket**:

| Setting | Value |
|---|---|
| Bucket type | **General purpose** |
| Bucket name | `wedclub-production` |
| Object Ownership | **ACLs disabled (recommended)** — default |
| Block Public Access | **all four boxes checked** — default |
| Bucket Versioning | **Enable** ← *the only setting you must change* |
| Default encryption | **SSE-S3**, Bucket Key enabled — default |
| Object Lock | Disabled — default |

Bucket names are globally unique across all AWS customers. If `wedclub-production`
is taken, use `wedclub-production-ph` and update `S3_BUCKET` in `config/deploy.yml`
to match.

**Keep Block Public Access fully on.** Active Storage serves files through
short-lived presigned URLs, so nothing here ever needs public read. If a file 403s,
the bug is in the app — never fix it by opening the bucket.

---

## 3. Lifecycle rules

Bucket → **Management** tab → *Lifecycle rules* → **Create lifecycle rule**.

- Rule name: `cleanup`
- **Apply to all objects in the bucket** → acknowledge the warning
- Under **Lifecycle rule actions** check both:
  - **Permanently delete noncurrent versions of objects** → *Days after objects
    become noncurrent*: `90`
  - **Delete expired object delete markers or incomplete multipart uploads** → then
    check **Delete incomplete multipart uploads** → `7` days

The first keeps versioning from growing the bill forever. The second reclaims space
from uploads that died halfway — a real scenario for users uploading contracts over
Philippine mobile connections.

---

## 4. Create the IAM policy

**IAM** → **Policies** → **Create policy** → **JSON** tab → replace with:

```json
{
  "Version": "2012-10-17",
  "Statement": [
    {
      "Sid": "Objects",
      "Effect": "Allow",
      "Action": ["s3:GetObject", "s3:PutObject", "s3:DeleteObject", "s3:AbortMultipartUpload"],
      "Resource": "arn:aws:s3:::wedclub-production/*"
    },
    {
      "Sid": "Bucket",
      "Effect": "Allow",
      "Action": ["s3:ListBucket", "s3:ListBucketMultipartUploads", "s3:GetBucketLocation"],
      "Resource": "arn:aws:s3:::wedclub-production"
    }
  ]
}
```

**Next** → name `wedclub-production-bucket` → **Create policy**.

If you changed the bucket name, change it in **both** ARNs. The first ends in `/*`
(the objects), the second does not (the bucket itself) — both statements are
required, and a mismatch shows up later as `AccessDenied`.

---

## 5. Create the app user and access key

**IAM** → **Users** → **Create user**:

- User name: `wedclub-app-production`
- **Leave "Provide user access to the AWS Management Console" unchecked** — this
  identity is for the app, not a human
- **Next** → **Attach policies directly** → check `wedclub-production-bucket`
- **Next** → **Create user**

Open the new user → **Security credentials** tab → *Access keys* → **Create access
key**:

- Use case: **Application running outside AWS**
- Confirm → **Next** → description tag `wedclub production s3` → **Create access key**

The **secret access key is shown exactly once.** Copy both values or **Download .csv
file** now. Losing it is recoverable but annoying — you'd delete the key and issue a
new one.

---

## 6. Wire it into the app

The app injects only `RAILS_MASTER_KEY` into the container; everything else lives in
encrypted credentials. S3 follows that pattern.

```bash
bin/rails credentials:edit --environment production
```

```yaml
aws:
  access_key_id: AKIA...
  secret_access_key: ...
```

Bucket and region are **not** secret and live in `config/deploy.yml` under `env.clear`:

```yaml
AWS_REGION: ap-southeast-1
S3_BUCKET: wedclub-production
```

`config/storage.yml` reads credentials first and falls back to `AWS_ACCESS_KEY_ID` /
`AWS_SECRET_ACCESS_KEY` env vars, so a workstation can point at a different bucket
without holding the production key.

> **Add the credentials before your next deploy.** `config/environments/production.rb`
> is already set to `:amazon`, so deploying without them fails every upload.

---

## 7. Verify, then migrate

```bash
bin/kamal deploy
bin/kamal app exec "bin/rails storage:check"
```

`storage:check` round-trips a real file — upload, download, byte comparison,
presigned URL, delete — and exits non-zero on failure.

Once it is green, copy any files still on the old local disk volume into S3:

```bash
bin/kamal app exec "bin/rails storage:migrate_to_amazon"
```

The task verifies checksums, repoints each blob's `service_name`, leaves the disk
copies untouched, and is safe to re-run.

Confirm attachments actually load in the app (open a supplier with contracts and
download one), then retire the volume: delete the `volumes:` block from
`config/deploy.yml`, redeploy, and `docker volume rm wedclub_storage` on the server.

You can watch objects appear in **S3 → the bucket → Objects**. Active Storage keys
are opaque 28-character strings with no folder structure, so you will see a flat list
rather than filenames.

---

## Development storage

Development defaults to **local disk** — fast, offline, and no AWS key on your
laptop. Cost is not the reason; a dev bucket would run about $0.02/month.

The tradeoff is that S3 becomes a path that only runs in production. When you need to
exercise it for real, `config/environments/development.rb` reads
`ACTIVE_STORAGE_SERVICE`, so you can switch without touching code.

**Option A — MinIO (free, offline, no AWS account).** Exercises the identical
`S3Service` code path:

```bash
docker run -d --name wedclub-minio -p 9000:9000 \
  -e MINIO_ROOT_USER=testkey -e MINIO_ROOT_PASSWORD=testsecret123 \
  minio/minio server /data
```

Create the bucket once, then run against it. `S3_ENDPOINT` switches
`config/storage.yml` to path-style addressing automatically:

```bash
ACTIVE_STORAGE_SERVICE=amazon \
S3_ENDPOINT=http://localhost:9000 \
S3_BUCKET=wedclub-development \
AWS_ACCESS_KEY_ID=testkey \
AWS_SECRET_ACCESS_KEY=testsecret123 \
bin/rails storage:check
```

Inside the devcontainer `localhost` is not the Docker host — use the container's
bridge IP instead (`docker inspect -f '{{.NetworkSettings.IPAddress}}' wedclub-minio`).

**Option B — a real dev bucket.** Repeat sections 2–5 with `wedclub-development`,
policy `wedclub-development-bucket`, and user `wedclub-app-development`. Separate
credentials mean a key on your laptop can never reach production files. Worth doing
only when you need to debug something MinIO cannot reproduce, such as an IAM policy
problem.

The **test** environment uses Active Storage's `:test` service and never touches
either.

---

## Rotating the access key

Do this if a key leaks, someone leaves, or annually as hygiene. There is no downtime
because AWS allows two active keys per user.

1. IAM → the user → **Security credentials** → **Create access key** (second key).
2. `bin/rails credentials:edit --environment production` → replace both values.
3. `bin/kamal deploy`, then `bin/kamal app exec "bin/rails storage:check"`.
4. Only once that passes: IAM → the old key → **Deactivate**, wait a day, **Delete**.

---

## Moving to a different AWS account

Relevant when moving from a personal account to one under `@wedclub.ph`. Two paths:

**Convert the existing account (simpler).** AWS lets you change the root email
address, account name, and payment method on an existing account: sign in as root →
**Account** → edit *Contact Information* and *Payment preferences*, then **Security
credentials** to change the root email. Bucket, keys, and data are untouched, so the
app needs no change at all.

**Move to a fresh account (cleaner separation).** The obstacle is that bucket names
are globally unique, so the new account cannot create `wedclub-production` while the
old one holds it:

1. Create the bucket under a temporary name in the new account, run sections 1–5.
2. Copy objects across with `aws s3 sync s3://wedclub-production s3://<temp-name>`
   using credentials that can read the old bucket and write the new one.
3. Point the app at the temp bucket (`S3_BUCKET` in `config/deploy.yml`), deploy, and
   run `storage:check`.
4. Optionally reclaim the original name later: delete the old bucket, wait for the
   name to free up, create it in the new account, and sync again.

Object **keys** are preserved by `s3 sync`, so `active_storage_blobs` rows stay valid
and no database change is needed — only `S3_BUCKET`.

Pre-launch, when the bucket holds only test files, skip all of this and just recreate
the bucket from section 2.

---

## Troubleshooting

| Error from `storage:check` | Cause |
|---|---|
| `NoSuchBucket` | `S3_BUCKET` doesn't match the real bucket name |
| `AccessDenied` | Policy ARNs don't match the bucket, or the `/*` statement is missing |
| `InvalidAccessKeyId` | Key deleted, or credentials didn't decrypt — check `RAILS_MASTER_KEY` |
| `SignatureDoesNotMatch` | Secret truncated or has stray whitespace; re-paste it |
| `PermanentRedirect` | Bucket is in a different region than `AWS_REGION` |
| Hangs ~1s then fails on credentials | No keys resolved at all; the SDK is probing EC2 instance metadata |

---

## CLI appendix

The console steps above, if you would rather re-run them scripted. Assumes an admin
profile is configured (`aws configure --profile wedclub-admin`).

```bash
export AWS_PROFILE=wedclub-admin
BUCKET=wedclub-production

aws s3api create-bucket --bucket "$BUCKET" --region ap-southeast-1 \
  --create-bucket-configuration LocationConstraint=ap-southeast-1

aws s3api put-public-access-block --bucket "$BUCKET" \
  --public-access-block-configuration \
    BlockPublicAcls=true,IgnorePublicAcls=true,BlockPublicPolicy=true,RestrictPublicBuckets=true

aws s3api put-bucket-versioning --bucket "$BUCKET" \
  --versioning-configuration Status=Enabled

aws s3api put-bucket-lifecycle-configuration --bucket "$BUCKET" \
  --lifecycle-configuration '{
    "Rules": [
      { "ID": "AbortIncompleteMultipartUploads", "Status": "Enabled", "Filter": {},
        "AbortIncompleteMultipartUpload": { "DaysAfterInitiation": 7 } },
      { "ID": "ExpireOldVersions", "Status": "Enabled", "Filter": {},
        "NoncurrentVersionExpiration": { "NoncurrentDays": 90 } }
    ]
  }'

aws iam create-user --user-name wedclub-app-production
aws iam put-user-policy --user-name wedclub-app-production \
  --policy-name wedclub-production-bucket \
  --policy-document file://policy.json   # the JSON from section 4

aws iam create-access-key --user-name wedclub-app-production
```
