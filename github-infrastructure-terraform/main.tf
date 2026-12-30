terraform {
  required_providers {
    github = {
      source  = "integrations/github"
      version = "6.11.1"
    }
  }
}

locals {
  files_dir    = "${path.module}/../files"
  workflow_dir = "${local.files_dir}/workflows"

  workflow_templates = {
    for f in fileset(local.workflow_dir, "*") :
    replace(f, ".", "_") => {
      path   = ".github/workflows/${f}"
      source = "${local.workflow_dir}/${f}"
      mode   = "enforce"
    }
  }

  templates = merge(local.workflow_templates, {
    changelog = {
      path   = "CHANGELOG.rts"
      source = "${local.files_dir}/CHANGELOG.rts"
      mode   = "seed"
    }
  })
}

provider "github" {
  alias = "test_org1"
  owner = "test-org1"
  app_auth {
    id              = var.github_app.id
    installation_id = var.orgs["test-org1"].installation_id
    pem_file        = file(var.github_app.pem_path)
  }
}

module "test_org1" {
  source         = "./org-sync"
  providers      = { github = github.test_org1 }
  name           = "test-org1"
  templates      = local.templates
  excluded_repos = var.orgs["test-org1"].excluded_repos
  exclude_forks  = var.orgs["test-org1"].exclude_forks
}

provider "github" {
  alias = "test_org2"
  owner = "test-org2"
  app_auth {
    id              = var.github_app.id
    installation_id = var.orgs["test-org2"].installation_id
    pem_file        = file(var.github_app.pem_path)
  }
}

module "test_org2" {
  source         = "./org-sync"
  providers      = { github = github.test_org2 }
  name           = "test-org2"
  templates      = local.templates
  excluded_repos = var.orgs["test-org2"].excluded_repos
  exclude_forks  = var.orgs["test-org2"].exclude_forks
}
