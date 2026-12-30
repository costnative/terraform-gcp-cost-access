mock_provider "google" {}

variables {
  project_id            = "billing-project"
  billing_dataset_id    = "billing_export"
  billing_account_id    = "012345-ABCDEF-678901"
  service_account_email = "org-aaaaaaaaaaaaaaaaaaaaaaaaaa@costnative-prod-connect.iam.gserviceaccount.com"
}

run "no_job_project_grants_nothing_on_a_project" {
  command = plan

  assert {
    condition     = length(google_project_iam_member.job_viewer) == 0
    error_message = "Without job_projects the module must grant nothing on any project."
  }

  assert {
    condition     = !contains(keys(output.settings), "job_projects")
    error_message = "Without job_projects the settings output must not carry job_projects."
  }
}

run "each_job_project_is_granted_once_whatever_its_locations" {
  command = plan

  variables {
    job_projects = {
      "etl-prod"       = ["europe-west3"]
      "analytics-prod" = ["US", "EU"]
    }
  }

  assert {
    condition     = toset([for grant in google_project_iam_member.job_viewer : grant.project]) == toset(["analytics-prod", "etl-prod"])
    error_message = "Each project in job_projects must be granted, and no other."
  }

  assert {
    condition     = length(google_project_iam_member.job_viewer) == 2
    error_message = "A project with two locations must be granted once: the role covers every location."
  }

  assert {
    condition = alltrue([
      for grant in google_project_iam_member.job_viewer :
      grant.role == "roles/bigquery.resourceViewer" && grant.member == "serviceAccount:${var.service_account_email}"
    ])
    error_message = "A job project must grant BigQuery Resource Viewer to the Costnative service account, and nothing wider."
  }

  assert {
    condition     = length(output.settings) == 1 && output.settings.job_projects == "analytics-prod:EU,analytics-prod:US,etl-prod:europe-west3"
    error_message = "The settings output must name every project:location pair, sorted and comma-separated, under job_projects, the key and form Costnative reads."
  }
}

run "a_repeated_location_is_named_once" {
  command = plan

  variables {
    job_projects = { "analytics-prod" = ["US", "US"] }
  }

  assert {
    condition     = output.settings.job_projects == "analytics-prod:US"
    error_message = "A location listed twice must reach Costnative once."
  }
}

run "an_invalid_job_project_is_refused" {
  command = plan

  variables {
    job_projects = { "Analytics Prod" = ["US"] }
  }

  expect_failures = [var.job_projects]
}

run "an_invalid_location_is_refused" {
  command = plan

  variables {
    job_projects = { "analytics-prod" = ["region-us"] }
  }

  expect_failures = [var.job_projects]
}

run "a_project_without_a_location_is_refused" {
  command = plan

  variables {
    job_projects = { "analytics-prod" = [] }
  }

  expect_failures = [var.job_projects]
}

run "twenty_pairs_are_accepted" {
  command = plan

  variables {
    job_projects = { for n in range(20) : "analytics-${n}" => ["US"] }
  }

  assert {
    condition     = length(google_project_iam_member.job_viewer) == 20
    error_message = "Twenty pairs, the most Costnative reads on one connection, must be accepted."
  }
}

# Costnative reads the first twenty pairs and no more, so a further project would be granted and never read.
run "more_pairs_than_costnative_reads_are_refused" {
  command = plan

  variables {
    job_projects = merge({ for n in range(19) : "analytics-${n}" => ["US"] }, { "analytics-last" = ["US", "EU"] })
  }

  expect_failures = [var.job_projects]
}
