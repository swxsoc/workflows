# GitHub template sync

Terraform distributes template files from `scripts/github/` into every eligible repository across several GitHub organizations.

## Layout

- `main.tf` — template catalogue, one provider and one module block per org.
- `variables.tf` — `github_app` and `orgs` inputs.
- `org-sync/` — reusable module that syncs a template set into one org.
- `terraform.tfvars.example` — placeholder values; copy to `terraform.tfvars` (git-ignored).

## Templates

- Every file in `scripts/github/workflows/` is an `enforce` template, mirrored to `.github/workflows/<name>`. Adding a workflow means dropping a file into that directory.
- `CHANGELOG.rts` is a `seed` template defined by hand in `main.tf`.

## Authentication

Authentication uses one GitHub App installed on every org. The App needs these repository permissions:

- Contents: read and write
- Metadata: read
- Workflows: read and write (required to write under `.github/workflows/`)

The installation id for an org is in the URL of the org's installation settings page (`/organizations/<org>/settings/installations/<installation_id>`). The PEM key is read from the path in `github_app.pem_path`.

## Onboarding an org

Each org needs one entry in the `orgs` map and one provider/module stanza. Both are identical apart from the org name.

1. Add the entry to `terraform.tfvars`:

```hcl
orgs = {
  acme-platform = { installation_id = "11111111" }
}
```

2. Add the stanza to `main.tf`:

```hcl
provider "github" {
  alias = "acme_platform"
  owner = "acme-platform"
  app_auth {
    id              = var.github_app.id
    installation_id = var.orgs["acme-platform"].installation_id
    pem_file        = file(var.github_app.pem_path)
  }
}

module "acme_platform" {
  source         = "./org-sync"
  providers      = { github = github.acme_platform }
  name           = "acme-platform"
  templates      = local.templates
  excluded_repos = var.orgs["acme-platform"].excluded_repos
  exclude_forks  = var.orgs["acme-platform"].exclude_forks
}
```

The module and template catalogue are not changed when onboarding.

## Adding a template

- Workflow: drop the file into `scripts/github/workflows/`.
- Seed file: add an entry to the `merge()` call in `local.templates` in `main.tf`, with `mode = "seed"`.

## Staged rollout

The first apply creates one commit per file per repo. Roll out one org at a time to keep each burst below the GitHub App rate limit.

Do not apply until the plan has been reviewed.

## Tests

`basic.tftest.hcl` covers repo filtering, enforce fan-out, seed skipping and the `orgs` validation rule. The GitHub provider is mocked and every data source is overridden, so no API calls and no credentials are needed:

`tests/fake-app-key` is a placeholder read by `file(var.github_app.pem_path)`.

## Known limitations

- Empty repositories (no default branch) fail the apply. Add them to `excluded_repos`.
- `seed` files are never updated after creation. Changing a template from `seed` to `enforce` overwrites repo-local edits.
- Enforcement is only as strong as the apply cadence; drift is corrected on the next apply.
