locals {
  github_repo = "mountagv7@196824087/doc-intake-pipeline@1461934630"
  account_id  = data.aws_caller_identity.current.account_id
  region      = "us-east-2"
}

// Lets AWS trust identity tokenks from GitHub Actions for the repo specified above
resource "aws_iam_openid_connect_provider" "github" {
  url            = "https://token.actions.githubusercontent.com" // GitHub OIDC provider URL
  client_id_list = ["sts.amazonaws.com"]                         // AWS STS is the only client that can use this provider
}

// Who can use the deploy role: only workflows from the repo specified above,
// either on a pull requiest or on a main branch. This is the trust policy for the role below.
data "aws_iam_policy_document" "github_oidc_trust" {
  statement {
    actions = ["sts:AssumeRoleWithWebIdentity"] // Allow GitHub to assume this role

    principals {
      type        = "Federated"
      identifiers = [aws_iam_openid_connect_provider.github.arn] // The OIDC provider we created above
    }

    condition {
      test     = "StringEquals"
      variable = "token.actions.githubusercontent.com:aud" // The audience of the OIDC token must be AWS STS
      values   = ["sts.amazonaws.com"]
    }

    condition {
      test     = "StringLike"
      variable = "token.actions.githubusercontent.com:sub" // The subject of the OIDC token must match the repo and either a pull request or main branch
      values = [
        "repo:${local.github_repo}:ref:refs/heads/main", // Allow workflows from the main branch
        "repo:${local.github_repo}:pull_request"         // Allow workflows from pull requests
      ]                                                  // Only allow workflows from the specified repo
    }

  }
}

// Named so it does not match "doc-intake-*", so CI can't edit this role
resource "aws_iam_role" "github_deploy" {
  name               = "gha-doc-intake-deploy"                             // Name the role so it does not match "doc-intake-*", so CI can't edit this role
  assume_role_policy = data.aws_iam_policy_document.github_oidc_trust.json // Use the trust policy we defined above
}

// What the deploy rple can do: only resources named "doc-intake-*"
data "aws_iam_policy_document" "github_deploy" {
  // read/write the Terraform state and lock file
  statement {
    actions   = ["s3:ListBucket"]
    resources = [aws_s3_bucket.tfstate.arn]
  }
  statement {
    actions   = ["s3:GetObject", "s3:PutObject", "s3:DeleteObject"]
    resources = ["${aws_s3_bucket.tfstate.arn}/doc-intake/*"]
  }
  statement {
    actions = ["s3:*"]
    resources = [
      "arn:aws:s3:::doc-intake-uploads-*",
      "arn:aws:s3:::doc-intake-uploads-*/*",
    ]
  }
  statement {
    actions   = ["dynamodb:*"]
    resources = ["arn:aws:dynamodb:${local.region}:${local.account_id}:table/doc-intake-*"]
  }
  # Needed for the Lambda step: create its role and hand it to Lambda
  statement {
    actions = [
      "iam:CreateRole", "iam:DeleteRole", "iam:GetRole", "iam:TagRole", "iam:UntagRole",
      "iam:UpdateAssumeRolePolicy", "iam:PutRolePolicy", "iam:GetRolePolicy",
      "iam:DeleteRolePolicy", "iam:ListRolePolicies", "iam:ListAttachedRolePolicies",
      "iam:ListInstanceProfilesForRole", "iam:PassRole",
    ]
    resources = ["arn:aws:iam::${local.account_id}:role/doc-intake-*"]
  }
  statement {
    actions   = ["lambda:*"]
    resources = ["arn:aws:lambda:${local.region}:${local.account_id}:function:doc-intake-*"]
  }
  statement {
    actions   = ["logs:*"]
    resources = ["arn:aws:logs:${local.region}:${local.account_id}:log-group:/aws/lambda/doc-intake-*"]
  }
  statement {
    actions   = ["logs:DescribeLogGroups"]
    resources = ["*"]
  }
  statement {
    actions   = ["sns:*"]
    resources = ["arn:aws:sns:${local.region}:${local.account_id}:doc-intake-*"]
  }
  statement {
    actions   = ["cloudwatch:*"]
    resources = ["arn:aws:cloudwatch:${local.region}:${local.account_id}:alarm:doc-intake-*"]
  }

}

resource "aws_iam_role_policy" "github_deploy" {
  name   = "doc-intake-deploy"
  role   = aws_iam_role.github_deploy.id
  policy = data.aws_iam_policy_document.github_deploy.json
}

output "github_deploy_role_arn" {
  value = aws_iam_role.github_deploy.arn
}