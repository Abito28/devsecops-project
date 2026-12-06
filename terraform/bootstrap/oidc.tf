locals {
  github_repo  = "Abito28@130058484/devsecops-project@1450951257"
  state_bucket = "devsecops-dev-s3"
}

resource "aws_iam_openid_connect_provider" "github" {
  url            = "https://token.actions.githubusercontent.com"
  client_id_list = ["sts.amazonaws.com"]

  tags = {
    Name        = "devsecops-dev-oidc-provider"
    Project     = "devsecops"
    Owner       = "shimizu"
    Environment = "dev"
  }
}

#Plan role

resource "aws_iam_role" "plan" {
  name = "devsecops-dev-role-github-plan"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect    = "Allow"
      Principal = { Federated = aws_iam_openid_connect_provider.github.arn }
      Action    = "sts:AssumeRoleWithWebIdentity"
      Condition = {
        StringEquals = {
          "token.actions.githubusercontent.com:aud" = "sts.amazonaws.com"
          "token.actions.githubusercontent.com:sub" = "repo:${local.github_repo}:pull_request"
        }
      }
    }]
  })

  tags = {
    Name        = "devsecops-dev-role-plan"
    Project     = "devsecops"
    Owner       = "shimizu"
    Environment = "dev"
  }
}

resource "aws_iam_role_policy" "plan_state" {
  name = "terraform-state-access"
  role = aws_iam_role.plan.id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect   = "Allow"
        Action   = ["s3:ListBucket"]
        Resource = "arn:aws:s3:::${local.state_bucket}"
      },
      {
        Effect   = "Allow"
        Action   = ["s3:GetObject"]
        Resource = "arn:aws:s3:::${local.state_bucket}/main/terraform.tfstate"
      },
      {
        Effect   = "Allow"
        Action   = ["s3:GetObject", "s3:PutObject", "s3:DeleteObject"]
        Resource = "arn:aws:s3:::${local.state_bucket}/main/terraform.tfstate.tflock"
      },
      {
        Sid    = "AllowRegionalServicesInTokyo"
        Effect = "Allow"
        Action = [
          "ec2:Describe*", "ecr:Describe*", "ecr:ListTagsForResource", "ecr:GetLifecyclePolicy",
          "ecs:Describe*", "ecs:List*",
          "lambda:List*",
          "logs:Describe*",
        ]
        Resource = "*"
        Condition = {
          StringEquals = {
            "aws:RequestedRegion" = "ap-northeast-1"
          }
        }
      },
      {
        Sid      = "AllowIamReadOnly"
        Effect   = "Allow"
        Action   = ["iam:Get*", "iam:List*"]
        Resource = [local.ecs_role_arn_pattern]
      }
    ]
  })
}

#Apply role

resource "aws_iam_role" "apply" {
  name = "devsecops-dev-role-github-apply"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect    = "Allow"
      Principal = { Federated = aws_iam_openid_connect_provider.github.arn }
      Action    = "sts:AssumeRoleWithWebIdentity"
      Condition = {
        StringEquals = {
          "token.actions.githubusercontent.com:aud" = "sts.amazonaws.com"
          "token.actions.githubusercontent.com:sub" = "repo:${local.github_repo}:ref:refs/heads/main"
        }
      }
    }]
  })

  tags = {
    Name        = "devsecops-dev-role-apply"
    Project     = "devsecops"
    Owner       = "shimizu"
    Environment = "dev"
  }
}

resource "aws_iam_role_policy" "apply_state" {
  name = "terraform-state-access"
  role = aws_iam_role.apply.id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect   = "Allow"
        Action   = ["s3:ListBucket"]
        Resource = "arn:aws:s3:::${local.state_bucket}"
      },
      {
        Effect   = "Allow"
        Action   = ["s3:GetObject", "s3:PutObject"]
        Resource = "arn:aws:s3:::${local.state_bucket}/main/terraform.tfstate"
      },
      {
        Effect   = "Allow"
        Action   = ["s3:GetObject", "s3:PutObject", "s3:DeleteObject"]
        Resource = "arn:aws:s3:::${local.state_bucket}/main/terraform.tfstate.tflock"
      },
      {
        Sid      = "AllowRegionalServicesInTokyo"
        Effect   = "Allow"
        Action   = ["ec2:*", "ecr:*", "ecs:*", "lambda:*", "logs:*"]
        Resource = "*"
        Condition = {
          StringEquals = {
            "aws:RequestedRegion" = "ap-northeast-1"
          }
      } }
    ]
  })
}

#Destroy role

resource "aws_iam_role" "destroy" {
  name = "devsecops-dev-role-github-destroy"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect    = "Allow"
      Principal = { Federated = aws_iam_openid_connect_provider.github.arn }
      Action    = "sts:AssumeRoleWithWebIdentity"
      Condition = {
        StringEquals = {
          "token.actions.githubusercontent.com:aud" = "sts.amazonaws.com"
          "token.actions.githubusercontent.com:sub" = "repo:${local.github_repo}:ref:refs/heads/main"
        }
      }
    }]
  })

  tags = {
    Name        = "devsecops-dev-role-destroy"
    Project     = "devsecops"
    Owner       = "shimizu"
    Environment = "dev"
  }
}

resource "aws_iam_role_policy" "destroy_state" {
  name = "terraform-state-access"
  role = aws_iam_role.destroy.id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect   = "Allow"
        Action   = ["s3:ListBucket"]
        Resource = "arn:aws:s3:::${local.state_bucket}"
      },
      {
        Effect   = "Allow"
        Action   = ["s3:GetObject", "s3:PutObject", "s3:DeleteObject"]
        Resource = "arn:aws:s3:::${local.state_bucket}/main/terraform.tfstate"
      },
      {
        Effect   = "Allow"
        Action   = ["s3:GetObject", "s3:PutObject", "s3:DeleteObject"]
        Resource = "arn:aws:s3:::${local.state_bucket}/main/terraform.tfstate.tflock"
      },
      {
        Sid      = "AllowRegionalServicesInTokyo"
        Effect   = "Allow"
        Action   = ["ec2:*", "ecr:*", "ecs:*", "lambda:*", "logs:*"]
        Resource = "*"
        Condition = {
          StringEquals = {
            "aws:RequestedRegion" = "ap-northeast-1"
          }
      } }
    ]
  })
}

#ECR push role

resource "aws_iam_role" "ecr_push" {
  name = "devsecops-dev-role-github-ecr-push"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect    = "Allow"
      Principal = { Federated = aws_iam_openid_connect_provider.github.arn }
      Action    = "sts:AssumeRoleWithWebIdentity"
      Condition = {
        StringEquals = {
          "token.actions.githubusercontent.com:aud" = "sts.amazonaws.com"
          "token.actions.githubusercontent.com:sub" = "repo:${local.github_repo}:ref:refs/heads/main"
        }
      }
    }]
  })

  tags = {
    Name        = "devsecops-dev-role-ecr-push"
    Project     = "devsecops"
    Owner       = "shimizu"
    Environment = "dev"
  }
}