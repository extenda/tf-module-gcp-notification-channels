mock_provider "google" {
  mock_data "google_secret_manager_secret_version_access" {
    defaults = {
      secret_data = "s3cret\n"
    }
  }
}

variables {
  project = "my-project-123"
}

run "placeholder_is_replaced" {
  command = plan

  variables {
    notification_channels = {
      webhook = [
        { display_name = "jsm", url = "https://example.com/hook?apiKey={{other-project-456/my-webhook-key}}" },
        { display_name = "plain", url = "https://example.com/plain" },
        { display_name = "basic", url = "https://example.com/{{my-project-123/PATH_KEY}}/x", username = "u", password = "p" },
      ]
    }
  }

  assert {
    condition     = nonsensitive(google_monitoring_notification_channel.webhook_tokenauth["https://example.com/hook?apiKey={{other-project-456/my-webhook-key}}"].labels.url) == "https://example.com/hook?apiKey=s3cret"
    error_message = "The placeholder was not replaced with the secret."
  }

  assert {
    condition     = google_monitoring_notification_channel.webhook_tokenauth["https://example.com/plain"].labels.url == "https://example.com/plain"
    error_message = "A plain url must not change."
  }

  assert {
    condition     = nonsensitive(google_monitoring_notification_channel.webhook_basicauth["https://example.com/{{my-project-123/PATH_KEY}}/x"].labels.url) == "https://example.com/s3cret/x"
    error_message = "The placeholder was not replaced for a basic auth webhook."
  }

  assert {
    condition     = data.google_secret_manager_secret_version_access.webhook_url["https://example.com/hook?apiKey={{other-project-456/my-webhook-key}}"].project == "other-project-456" && data.google_secret_manager_secret_version_access.webhook_url["https://example.com/hook?apiKey={{other-project-456/my-webhook-key}}"].secret == "my-webhook-key"
    error_message = "The project or secret name was parsed incorrectly."
  }
}

run "no_webhooks" {
  command = plan

  variables {
    notification_channels = {
      email = [{ email_address = "a@example.com" }]
    }
  }
}

run "placeholder_without_project_is_rejected" {
  command = plan

  variables {
    notification_channels = {
      webhook = [{ display_name = "bad", url = "https://example.com/hook?apiKey={{my-webhook-key}}" }]
    }
  }

  expect_failures = [var.notification_channels]
}
