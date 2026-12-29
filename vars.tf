variable "project" {
  type        = string
  description = "Project ID to create the notification channels in"
}

variable "notification_channels" {
  type        = any
  description = "List of the actual notification channel configs"

  validation {
    condition = alltrue([
      for nc in try(var.notification_channels.webhook, []) :
      can(regex("^[^{}]*(\\{\\{[a-z0-9-]+/[A-Za-z0-9_-]+\\}\\})?[^{}]*$", nc.url))
    ])
    error_message = "A webhook url can contain one secret placeholder, written as {{project-id/secret-name}}."
  }
}

variable "default_user_labels" {
  type        = map(any)
  description = "User labels to be set for all alerts"
  default     = {}
}

variable "slack_token_secret_project_id" {
  type        = string
  description = "Id of the project holding the secret"
  default     = ""
}

variable "slack_token_secret_name" {
  type        = string
  description = "Name of the actual secret that's holding the slack token"
  default     = ""
}
