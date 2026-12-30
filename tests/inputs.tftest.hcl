mock_provider "google" {}

variables {
  project_id            = "billing-project"
  billing_dataset_id    = "billing_export"
  billing_account_id    = "012345-ABCDEF-678901"
  service_account_email = "org-aaaaaaaaaaaaaaaaaaaaaaaaaa@costnative-prod-connect.iam.gserviceaccount.com"
}

run "a_six_character_project_id_and_a_mixed_case_dataset_id_are_accepted" {
  command = plan

  variables {
    project_id         = "a-b-c1"
    billing_dataset_id = "Billing_Export_2"
  }

  assert {
    condition = alltrue([
      google_bigquery_dataset_iam_member.bq_data_viewer.project == "a-b-c1",
      google_bigquery_dataset_iam_member.bq_data_viewer.dataset_id == "Billing_Export_2",
    ])
    error_message = "A six-character project ID and a dataset ID of letters, digits and underscores must be accepted as given."
  }
}

run "a_thirty_character_project_id_is_accepted" {
  command = plan

  variables {
    project_id = join("", ["p", join("", [for i in range(28) : "0"]), "z"])
  }

  assert {
    condition     = length(google_bigquery_dataset_iam_member.bq_data_viewer.project) == 30
    error_message = "A 30-character project ID is the longest GCP allows and must be accepted."
  }
}

run "a_lower_case_billing_account_is_refused" {
  command = plan

  variables {
    billing_account_id = "012345-abcdef-678901"
  }

  expect_failures = [var.billing_account_id]
}

run "a_service_account_outside_iam_gserviceaccount_is_refused" {
  command = plan

  variables {
    service_account_email = "costnative-connector@example.com"
  }

  expect_failures = [var.service_account_email]
}

run "a_project_id_with_upper_case_is_refused" {
  command = plan

  variables {
    project_id = "Billing-Project"
  }

  expect_failures = [var.project_id]
}

run "a_project_id_over_30_characters_is_refused" {
  command = plan

  variables {
    project_id = join("", ["p", join("", [for i in range(29) : "0"]), "z"])
  }

  expect_failures = [var.project_id]
}

run "a_project_id_under_6_characters_is_refused" {
  command = plan

  variables {
    project_id = "a-bc1"
  }

  expect_failures = [var.project_id]
}

run "a_dataset_id_with_a_dash_is_refused" {
  command = plan

  variables {
    billing_dataset_id = "billing-export"
  }

  expect_failures = [var.billing_dataset_id]
}

run "the_outputs_a_connection_reads_hold_the_credentials_and_the_settings" {
  command = plan

  variables {
    carbon_dataset_id = "carbon_footprint"
    cud_dataset_id    = "cud_metadata"
    job_projects      = { "analytics-prod" = ["US"] }
  }

  assert {
    condition = output.credentials == {
      billing_account_id = "012345-ABCDEF-678901"
      project_id         = "billing-project"
      billing_dataset    = "billing_export"
    }
    error_message = "The credentials must be the three values Costnative requires of a Google Cloud connection."
  }

  assert {
    condition = jsondecode(output.connection_json) == {
      credentials = {
        billing_account_id = "012345-ABCDEF-678901"
        project_id         = "billing-project"
        billing_dataset    = "billing_export"
      }
      settings = {
        carbon_dataset = "carbon_footprint"
        cud_dataset    = "cud_metadata"
        job_projects   = "analytics-prod:US"
      }
    }
    error_message = "connection_json must hold the credentials and every setting, in one object."
  }

  assert {
    condition = jsonencode(output.granted_roles) == jsonencode({
      "projects/billing-project/datasets/billing_export"   = ["roles/bigquery.dataViewer"]
      "projects/billing-project/datasets/carbon_footprint" = ["roles/bigquery.dataViewer"]
      "projects/billing-project/datasets/cud_metadata"     = ["roles/bigquery.dataViewer"]
      "projects/analytics-prod"                            = ["roles/bigquery.resourceViewer"]
    })
    error_message = "granted_roles must name every dataset and project with the roles granted on it."
  }
}

run "connection_json_leaves_out_a_setting_that_was_not_given" {
  command = plan

  assert {
    condition     = jsonencode(jsondecode(output.connection_json).settings) == "{}"
    error_message = "A setting the module was not given must not reach connection_json as null."
  }
}

# A list, a set, a map or a switch refuses null, so null falls back to the default.
run "null_lists_and_switches_take_their_defaults" {
  command = plan

  variables {
    recommender_project_ids = null
    recommender_folder_ids  = null
    monitoring_project_ids  = null
    job_projects            = null
    grant_idle_resources    = null
  }

  assert {
    condition     = jsonencode(keys(output.granted_roles)) == jsonencode(["projects/billing-project/datasets/billing_export"])
    error_message = "A null input must read as its default, which grants nothing beyond the billing dataset."
  }
}
