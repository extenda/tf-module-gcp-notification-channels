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

run "secret_is_added_to_url" {
  command = plan

  variables {
    notification_channels = {
      webhook = [
        { display_name = "one", url = "https://example.com/hook", secret_url_param = "apiKey", secret = "key-one", secret_project = "other-project-456" },
        { display_name = "two", url = "https://example.com/hook", secret_url_param = "apiKey", secret = "key-two", secret_project = "other-project-456" },
        { display_name = "plain", url = "https://example.com/plain" },
        { display_name = "basic", url = "https://example.com/basic", username = "u", password = "p" },
      ]
    }
  }

  assert {
    condition     = nonsensitive(google_monitoring_notification_channel.webhook_tokenauth["https://example.com/hook?apiKey=key-one"].labels.url) == "https://example.com/hook?apiKey=s3cret"
    error_message = "The secret was not added to the url."
  }

  assert {
    condition     = length(google_monitoring_notification_channel.webhook_tokenauth) == 3
    error_message = "Webhooks with the same url and different secrets must all be created."
  }

  assert {
    condition     = google_monitoring_notification_channel.webhook_tokenauth["https://example.com/plain"].labels.url == "https://example.com/plain"
    error_message = "A plain url must not change."
  }

  assert {
    condition     = data.google_secret_manager_secret_version_access.webhook["https://example.com/hook?apiKey=key-one"].project == "other-project-456"
    error_message = "The secret must be read from secret_project."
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
