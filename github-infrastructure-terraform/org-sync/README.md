# org-sync

Module that makes every eligible repository in one GitHub organization carry a set of template files. The root configuration instantiates it once per org, bound to that org's provider.

## Inputs

| Name | Type | Default | Description |
|---|---|---|---|
| `name` | `string` | required | Organization login. Used for repo discovery and the `full_name` lookups. |
| `templates` | `map(object({ path, source, mode, orgs }))` | required | Template catalogue. `mode` is `enforce` (default) or `seed`. `orgs` restricts a template to listed orgs; empty means all. |
| `excluded_repos` | `list(string)` | `[]` | Repository names to skip entirely. |
| `exclude_forks` | `bool` | `true` | Skip repositories that are forks. |

## Outputs

| Name | Description |
|---|---|
| `all_repos` | Bare names of every non-archived repo in the org, public and private. |
| `synced_repos` | Repos left after exclusions and fork filtering. |
| `managed_file_count` | Number of `github_repository_file` resources the module manages. |

## Behaviour

- Repo discovery uses the REST organization listing with `ignore_archived_repos = true`.
- `enforce` templates produce a `github_repository_file` with `overwrite_on_create = true`. Content is tracked, so drift is corrected on every apply.
- `seed` templates are created only where the file is absent. Presence is checked at plan time against the default branch's recursive tree. Repos that already have the file generate no resource and never enter state. Created seed files carry `ignore_changes = [content, commit_message]`, so later template edits do not rewrite them.
- `seed` files use `overwrite_on_create = false`, so an existing file is never clobbered: if one appears between plan and apply, the Contents API returns 422 and the apply fails rather than overwriting. Re-plan to recover — the new plan drops that pair.

## Limitations

- An empty repository (no default branch) makes the tree lookup and the file write fail. Add it to `excluded_repos`.
- Changing a template from `seed` to `enforce` overwrites repo-local edits on the next apply.

## API cost

- Plan time: one `github_repository` read and one `github_tree` read per target repo. This grows with repo count, not template count.
- Apply time: one commit per file that is created or changed. A first rollout writes roughly repos × templates commits.
