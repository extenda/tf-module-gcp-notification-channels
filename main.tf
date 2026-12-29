data "google_secret_manager_secret_version" "slack_token" {
  count   = var.slack_token_secret_project_id != "" && length(try(var.notification_channels.slack, [])) >= 1 ? 1 : 0
  project = var.slack_token_secret_project_id
  secret  = var.slack_token_secret_name
}

resource "google_monitoring_notification_channel" "slack" {
  for_each     = { for nc in try(var.notification_channels.slack, {}) : nc.channel_name => nc }
  type         = "slack"
  project      = var.project
  display_name = try(each.value.display_name, each.value.channel_name)
  enabled      = try(each.value.enabled, true)
  description  = try(each.value.description, null)
  user_labels  = merge(
    var.default_user_labels,
    try(each.value.user_labels, {}),
    try(each.value.fallback_channel, false) ? { "fallback_channel": true } : {}
  )

  force_delete = try(each.value.force_delete, false)

  labels = {
    channel_name = each.value.channel_name
  }

  sensitive_labels {
    auth_token = try(each.value.auth_token, data.google_secret_manager_secret_version.slack_token[0].secret_data)
  }
}

resource "google_monitoring_notification_channel" "email" {
  for_each     = { for nc in try(var.notification_channels.email, {}) : nc.email_address => nc }
  type         = "email"
  project      = var.project
  display_name = try(each.value.display_name, each.value.email_address)
  enabled      = try(each.value.enabled, true)
  description  = try(each.value.description, null)
  force_delete = try(each.value.force_delete, false)
  user_labels  = merge(
    var.default_user_labels,
    try(each.value.user_labels, {}),
    try(each.value.fallback_channel, false) ? { "fallback_channel": true } : {}
  )

  labels = {
    email_address = each.value.email_address
  }
}

resource "google_monitoring_notification_channel" "sms" {
  for_each     = { for nc in try(var.notification_channels.sms, {}) : nc.number => nc }
  type         = "sms"
  project      = var.project
  display_name = try(each.value.display_name, each.value.number)
  enabled      = try(each.value.enabled, true)
  description  = try(each.value.description, null)
  force_delete = try(each.value.force_delete, false)
  user_labels  = merge(
    var.default_user_labels,
    try(each.value.user_labels, {}),
    try(each.value.fallback_channel, false) ? { "fallback_channel": true } : {}
  )

  labels = {
    number = each.value.number
  }
}

resource "google_monitoring_notification_channel" "pubsub" {
  for_each     = { for nc in try(var.notification_channels.pubsub, {}) : nc.topic => nc }
  type         = "pubsub"
  project      = var.project
  display_name = try(each.value.display_name, each.value.topic)
  enabled      = try(each.value.enabled, true)
  description  = try(each.value.description, null)
  force_delete = try(each.value.force_delete, false)
  user_labels  = merge(
    var.default_user_labels,
    try(each.value.user_labels, {}),
    try(each.value.fallback_channel, false) ? { "fallback_channel": true } : {}
  )

  labels = {
    topic = each.value.topic
  }
}

data "google_secret_manager_secret_version_access" "webhook" {
  for_each = {
    for nc in try(var.notification_channels.webhook, {}) : "${nc.url}?${nc.secret_url_param}=${nc.secret}" => nc
    if can(nc.secret)
  }
  project = each.value.secret_project
  secret  = each.value.secret
}

resource "google_monitoring_notification_channel" "webhook_tokenauth" {
  for_each = {
    for nc in try(var.notification_channels.webhook, {}) : try("${nc.url}?${nc.secret_url_param}=${nc.secret}", nc.url) => nc
    if lookup(nc, "password", null) == null
  }
  type         = "webhook_tokenauth"
  project      = var.project
  display_name = each.value.display_name
  enabled      = try(each.value.enabled, true)
  description  = try(each.value.description, null)
  force_delete = try(each.value.force_delete, false)
  user_labels  = merge(
    var.default_user_labels,
    try(each.value.user_labels, {}),
    try(each.value.fallback_channel, false) ? { "fallback_channel": true } : {}
  )

  labels = {
    url = can(each.value.secret) ? "${each.value.url}?${each.value.secret_url_param}=${trimspace(data.google_secret_manager_secret_version_access.webhook[each.key].secret_data)}" : each.value.url
  }
}

resource "google_monitoring_notification_channel" "webhook_basicauth" {
  for_each = {
    for nc in try(var.notification_channels.webhook, {}) : nc.url => nc
    if lookup(nc, "password", null) != null
  }
  type         = "webhook_basicauth"
  project      = var.project
  display_name = each.value.display_name
  enabled      = try(each.value.enabled, true)
  description  = try(each.value.description, null)
  force_delete = try(each.value.force_delete, false)
  user_labels  = merge(
    var.default_user_labels,
    try(each.value.user_labels, {}),
    try(each.value.fallback_channel, false) ? { "fallback_channel": true } : {}
  )

  labels = {
    url      = each.value.url
    username = each.value.username
  }

  sensitive_labels {
    password = each.value.password
  }
}
