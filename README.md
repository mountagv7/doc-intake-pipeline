# Doc Intake Pipeline

![CI](https://github.com/mountagv7/doc-intake-pipeline/actions/workflows/ci.yml/badge.svg)

Event-driven document intake pipeline on AWS. Documents land in S3, a Python Lambda extracts structured fields, and results are stored in DynamoDB. All infrastructure is provisioned with **Terraform** and deployed through **GitHub Actions CI/CD**.

> 🚧 **Status: active development.** Infrastructure as Code and the CI/CD pipeline are live; the Lambda extractor is next. See the [roadmap](#roadmap) for what's built and what's next.
>
> All documents in this repo are **synthetic**. No real customer data is used.

---

## Architecture

### v0.1 (current)

```mermaid
flowchart LR
    U[Synthetic document] -->|upload| S3[(S3 uploads bucket)]
    S3 -->|ObjectCreated event| L[Lambda: extractor<br/>Python]
    L -->|PutItem| D[(DynamoDB<br/>extracted fields)]
    L -->|logs & metrics| CW[CloudWatch]
    CW -->|error alarm| SNS[SNS → email]

    subgraph CI/CD
      GH[GitHub Actions] -->|OIDC, no stored keys| TF[Terraform apply]
    end
    TF -.provisions.-> S3
    TF -.provisions.-> L
    TF -.provisions.-> D
```

### Target architecture

Upload API → S3 → Lambda → **LLM-based field extraction** → database → **containerized query API on ECS (Docker)**, inside a VPC with public/private subnets.

---

## Tech stack

| Area | Tools |
|---|---|
| Cloud | AWS (S3, Lambda, DynamoDB, IAM, CloudWatch, SNS) |
| Infrastructure as Code | Terraform (remote state in S3) |
| CI/CD | GitHub Actions with OIDC federation to AWS |
| Application | Python, pytest |
| Region | `us-east-2` |

---

## Roadmap

**v0.1: Core pipeline**
- [x] Terraform remote state (S3 backend)
- [x] S3 uploads bucket (encrypted, versioned, public access blocked)
- [x] DynamoDB results table
- [x] GitHub Actions CI/CD: `fmt`, `validate` and `plan` on pull requests, `apply` on merge to `main`, authenticated with OIDC
- [ ] Lambda extractor triggered by S3 events
- [ ] Least-privilege IAM role for the Lambda
- [ ] Unit tests (pytest) running in CI
- [ ] CloudWatch error alarm → email notification

**v0.2: AI extraction**
- [ ] PDF support
- [ ] LLM-based structured field extraction
- [ ] API key stored in AWS Secrets Manager

**v0.3: Query API**
- [ ] FastAPI service containerized with Docker
- [ ] Deployed on ECS Fargate in a VPC (public/private subnets)
- [ ] CloudWatch dashboard

**v0.4: Polish**
- [ ] Runbook and post-mortem
- [ ] Demo video
- [ ] RAG component over extracted documents

---

## Repository structure

```
infra/bootstrap/    # One-time setup: Terraform state bucket + CI deploy role (applied manually)
infra/              # Main Terraform configuration (applied by CI/CD)
src/extractor/      # Lambda source code
tests/              # Unit tests
samples/            # Synthetic test documents
.github/workflows/  # CI/CD pipelines
```

---

## Design decisions

- **DynamoDB over RDS (v0.1):** serverless, pay-per-request, and needs no VPC. That keeps the first version close to $0 to run.
- **OIDC over access keys:** GitHub Actions assumes an AWS role with short-lived credentials, so no long-lived secrets are stored in the repo.
- **CI can't change its own permissions:** the deploy role is defined in `infra/bootstrap/`, which CI never applies, and its permissions only cover resources named `doc-intake-*`.
- **Trust policy pinned to immutable IDs:** the role only accepts GitHub tokens whose subject includes this repo's owner and repository IDs, so a re-created repo with the same name couldn't assume it.
- **S3 events over polling:** processing starts the moment a document lands, with no idle compute.

## Cost

v0.1 runs on serverless, pay-per-use services and is expected to cost cents per month. A budget alert is configured on the account. Later versions add hourly-billed resources (NAT gateway, load balancer), which will be torn down with `terraform destroy` when not demoing.

---

## Getting started

_Coming with v0.1._