variable "name" {
  type        = string
  default     = "starter"
  description = "Short name put on everything this creates."
  validation {
    condition     = can(regex("^[a-z][a-z0-9-]{1,20}$", var.name))
    error_message = "Use 2 to 21 small letters, digits or dashes, starting with a letter."
  }
}

variable "region" {
  type    = string
  default = "ap-southeast-1"
}

variable "size" {
  type        = string
  default     = "t3.small"
  description = "Server size. The containers need about 2 GB of memory."
}

variable "site_address" {
  type        = string
  description = "Your domain, for example shop.example.com. Point it at the output called address."
  validation {
    condition     = can(regex("^([a-z0-9-]+\\.)+[a-z]{2,}$", var.site_address))
    error_message = "Give the domain only, without https:// or a slash."
  }
}

variable "repo" {
  type        = string
  description = "Public https address of your copy of this repository."
  validation {
    condition     = startswith(var.repo, "https://")
    error_message = "Use an https address."
  }
}

variable "commit" {
  type        = string
  description = "Full commit to install. A fixed commit means the same server every time."
  validation {
    condition     = can(regex("^[0-9a-f]{40}$", var.commit))
    error_message = "Use the full 40-character commit, not a branch name."
  }
}

variable "budget_email" {
  type        = string
  description = "Who hears about it when the month looks expensive."
}

variable "monthly_budget" {
  type    = number
  default = 30
}
