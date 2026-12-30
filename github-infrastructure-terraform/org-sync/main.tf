terraform {
  required_providers {
    github = {
      source  = "integrations/github"
      version = "6.11.1"
    }
  }
}

data "github_organization" "org" {
  name                  = var.name
  ignore_archived_repos = true
}

data "github_repository" "repo" {
  for_each  = toset(local.target_repos)
  full_name = "${var.name}/${each.value}"
}

data "github_tree" "repo" {
  for_each   = toset(local.synced_repos)
  repository = each.value
  tree_sha   = data.github_repository.repo[each.value].default_branch
  recursive  = true
}

locals {
  org_repos    = [for r in data.github_organization.org.repositories : split("/", r)[1]]
  target_repos = [for r in local.org_repos : r if !contains(var.excluded_repos, r)]
  synced_repos = [for r in local.target_repos : r if !(var.exclude_forks && data.github_repository.repo[r].fork)]

  existing = { for r, t in data.github_tree.repo :
  r => [for e in t.entries : e.path if e.type == "blob"] }

  applicable = { for k, t in var.templates : k => t
  if length(t.orgs) == 0 || contains(t.orgs, var.name) }

  enforce_pairs = {
    for pair in setproduct(local.synced_repos, [for k, t in local.applicable : k if t.mode == "enforce"]) :
    "${pair[0]}:${pair[1]}" => {
      repo = pair[0]
      key  = pair[1]
    }
  }

  seed_pairs = {
    for pair in setproduct(local.synced_repos, [for k, t in local.applicable : k if t.mode == "seed"]) :
    "${pair[0]}:${pair[1]}" => {
      repo = pair[0]
      key  = pair[1]
    }
    if !contains(local.existing[pair[0]], local.applicable[pair[1]].path)
  }
}

resource "github_repository_file" "enforce" {
  for_each = local.enforce_pairs

  repository          = each.value.repo
  file                = local.applicable[each.value.key].path
  content             = file(local.applicable[each.value.key].source)
  overwrite_on_create = true
  commit_message      = "chore: sync ${local.applicable[each.value.key].path} from templates repo"
}

resource "github_repository_file" "seed" {
  for_each = local.seed_pairs

  repository          = each.value.repo
  file                = local.applicable[each.value.key].path
  content             = file(local.applicable[each.value.key].source)
  overwrite_on_create = false
  commit_message      = "chore: seed ${local.applicable[each.value.key].path} from templates repo"

  lifecycle {
    ignore_changes = [content, commit_message]
  }
}
