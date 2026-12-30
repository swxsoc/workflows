variable "github_app" {
  type = object({
    id       = string
    pem_path = string
  })
}

variable "orgs" {
  type = map(object({
    installation_id = string
    excluded_repos  = optional(list(string), [])
    exclude_forks   = optional(bool, true)
  }))

  validation {
    condition     = alltrue([for org in values(var.orgs) : length(org.installation_id) > 0 && can(tonumber(org.installation_id))])
    error_message = "Every orgs entry needs a non-empty, numeric installation_id."
  }
}
