output "all_repos" {
  value = local.org_repos
}

output "synced_repos" {
  value = local.synced_repos
}

output "enforce_file_keys" {
  value = sort(keys(github_repository_file.enforce))
}

output "seed_file_keys" {
  value = sort(keys(github_repository_file.seed))
}

output "managed_file_count" {
  value = length(github_repository_file.enforce) + length(github_repository_file.seed)
}
