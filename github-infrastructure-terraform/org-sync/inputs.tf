variable "name" {
  type = string
}

variable "templates" {
  type = map(object({
    path   = string
    source = string
    mode   = optional(string, "enforce")
    orgs   = optional(list(string), [])
  }))
}

variable "excluded_repos" {
  type    = list(string)
  default = []
}

variable "exclude_forks" {
  type    = bool
  default = true
}
