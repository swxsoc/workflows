mock_provider "github" {
  alias = "test_org1"
}

mock_provider "github" {
  alias = "test_org2"
}

variables {
  github_app = {
    id       = "123456"
    pem_path = "./tests/fake-app-key"
  }

  orgs = {
    test-org1 = {
      installation_id = "11111111"
      excluded_repos  = ["excluded-repo"]
    }
    test-org2 = {
      installation_id = "22222222"
      exclude_forks   = false
    }
  }
}

run "repos_are_filtered_and_files_are_planned" {
  command = plan

  override_data {
    target = module.test_org1.data.github_organization.org
    values = {
      repositories = [
        "test-org1/platform-api",
        "test-org1/docs-site",
        "test-org1/legacy-fork",
        "test-org1/excluded-repo",
      ]
    }
  }

  override_data {
    target = module.test_org1.data.github_repository.repo["platform-api"]
    values = {
      fork           = false
      default_branch = "main"
    }
  }

  override_data {
    target = module.test_org1.data.github_repository.repo["docs-site"]
    values = {
      fork           = false
      default_branch = "main"
    }
  }

  override_data {
    target = module.test_org1.data.github_repository.repo["legacy-fork"]
    values = {
      fork           = true
      default_branch = "main"
    }
  }

  override_data {
    target = module.test_org1.data.github_tree.repo["platform-api"]
    values = {
      entries = [
        {
          path = "README.md"
          mode = "100644"
          type = "blob"
          size = 10
          sha  = "aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa"
        },
      ]
    }
  }

  override_data {
    target = module.test_org1.data.github_tree.repo["docs-site"]
    values = {
      entries = [
        {
          path = "CHANGELOG.rts"
          mode = "100644"
          type = "blob"
          size = 20
          sha  = "bbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbb"
        },
      ]
    }
  }

  override_data {
    target = module.test_org2.data.github_organization.org
    values = {
      repositories = [
        "test-org2/data-pipeline",
        "test-org2/mirror-fork",
      ]
    }
  }

  override_data {
    target = module.test_org2.data.github_repository.repo["data-pipeline"]
    values = {
      fork           = false
      default_branch = "main"
    }
  }

  override_data {
    target = module.test_org2.data.github_repository.repo["mirror-fork"]
    values = {
      fork           = true
      default_branch = "main"
    }
  }

  override_data {
    target = module.test_org2.data.github_tree.repo["data-pipeline"]
    values = {
      entries = []
    }
  }

  override_data {
    target = module.test_org2.data.github_tree.repo["mirror-fork"]
    values = {
      entries = []
    }
  }

  assert {
    condition     = output.templates["changelog_yaml"].path == ".github/workflows/changelog.yaml"
    error_message = "Workflow files must be mirrored to .github/workflows/<name>."
  }

  assert {
    condition     = output.templates["changelog_yaml"].mode == "enforce"
    error_message = "Auto-discovered workflows must default to enforce mode."
  }

  assert {
    condition     = output.templates["changelog"].mode == "seed"
    error_message = "CHANGELOG.rts must be a seed template."
  }

  assert {
    condition     = contains(module.test_org1.all_repos, "excluded-repo")
    error_message = "Discovery must list every non-archived repo before filtering."
  }

  assert {
    condition     = !contains(module.test_org1.synced_repos, "excluded-repo")
    error_message = "Repos in excluded_repos must not be synced."
  }

  assert {
    condition     = !contains(module.test_org1.synced_repos, "legacy-fork")
    error_message = "Forks must be skipped when exclude_forks is true."
  }

  assert {
    condition     = contains(module.test_org2.synced_repos, "mirror-fork")
    error_message = "Forks must be kept when exclude_forks is false."
  }

  assert {
    condition = module.test_org1.enforce_file_keys == tolist([
      "docs-site:changelog_yaml",
      "platform-api:changelog_yaml",
    ])
    error_message = "Every synced repo must get every enforce template."
  }

  assert {
    condition     = module.test_org1.seed_file_keys == tolist(["platform-api:changelog"])
    error_message = "Seed templates must only be planned where the file is absent."
  }

  assert {
    condition     = module.test_org1.managed_file_count == 3
    error_message = "org1 should manage 2 enforce files and 1 seed file."
  }

  assert {
    condition     = module.test_org2.managed_file_count == 4
    error_message = "org2 should manage 2 enforce files and 2 seed files."
  }
}

run "installation_ids_must_be_numeric" {
  command = plan

  variables {
    orgs = {
      test-org1 = { installation_id = "not-a-number" }
      test-org2 = { installation_id = "22222222" }
    }
  }

  expect_failures = [var.orgs]
}
