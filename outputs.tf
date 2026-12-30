locals {
  # The credential field names are the contract Costnative validates against: the credential fields
  # it requires of a GCP connection. Renaming one here
  # breaks every connection made with this module, and Costnative's own build checks it.
  # None of them authenticates: access comes from the dataset grant, not from these values.
  credentials = {
    billing_account_id = var.billing_account_id
    project_id         = var.project_id
    billing_dataset    = var.billing_dataset_id
  }

  # The optional settings Costnative accepts of a GCP connection, under the same contract.
  settings = {
    carbon_dataset = var.carbon_dataset_id
    cud_dataset    = var.cud_dataset_id
    # The setting is one string, so the pairs are joined the way Costnative splits them.
    job_projects = length(var.job_projects) == 0 ? null : join(",", sort(distinct(flatten([
      for project, locations in var.job_projects : [for location in locations : "${project}:${location}"]
    ]))))
  }

  # A setting the module was not given is left out rather than sent empty.
  stated_settings = { for key, value in local.settings : key => value if value != null }

  # Every grant the module makes, read back from the grants themselves, so the output cannot name one
  # that is not there.
  grants = concat(
    [for grant in concat(
      [google_bigquery_dataset_iam_member.bq_data_viewer],
      google_bigquery_dataset_iam_member.carbon_data_viewer,
      google_bigquery_dataset_iam_member.cud_data_viewer,
    ) : { scope = "projects/${grant.project}/datasets/${grant.dataset_id}", role = grant.role }],
    [for grant in concat(
      values(google_project_iam_member.recommender_viewer),
      values(google_project_iam_member.idle_cluster_viewer),
      values(google_project_iam_member.monitoring_viewer),
      values(google_project_iam_member.job_viewer),
    ) : { scope = "projects/${grant.project}", role = grant.role }],
    [for grant in concat(
      values(google_folder_iam_member.recommender_viewer),
      values(google_folder_iam_member.idle_cluster_viewer),
    ) : { scope = grant.folder, role = grant.role }],
    [for grant in concat(
      values(google_organization_iam_member.recommender_viewer),
      values(google_organization_iam_member.idle_cluster_viewer),
    ) : { scope = "organizations/${grant.org_id}", role = grant.role }],
  )
}

# Outputs a connection reads wait for every grant, so a costnative_connection reading one is made only
# once Costnative can read what it names.
output "credentials" {
  description = "Credential fields for costnative_connection."
  value       = local.credentials

  depends_on = [
    google_bigquery_dataset_iam_member.bq_data_viewer,
    google_bigquery_dataset_iam_member.carbon_data_viewer,
    google_bigquery_dataset_iam_member.cud_data_viewer,
    google_project_iam_member.recommender_viewer,
    google_folder_iam_member.recommender_viewer,
    google_organization_iam_member.recommender_viewer,
    google_project_iam_member.idle_cluster_viewer,
    google_folder_iam_member.idle_cluster_viewer,
    google_organization_iam_member.idle_cluster_viewer,
    google_project_iam_member.monitoring_viewer,
    google_project_iam_member.job_viewer,
  ]
}

output "settings" {
  description = "Settings for costnative_connection: the carbon footprint dataset, when carbon_dataset_id is set, the committed use discount metadata dataset, when cud_dataset_id is set, and the BigQuery job projects with their locations, when job_projects is set."
  value       = local.stated_settings

  depends_on = [
    google_bigquery_dataset_iam_member.bq_data_viewer,
    google_bigquery_dataset_iam_member.carbon_data_viewer,
    google_bigquery_dataset_iam_member.cud_data_viewer,
    google_project_iam_member.recommender_viewer,
    google_folder_iam_member.recommender_viewer,
    google_organization_iam_member.recommender_viewer,
    google_project_iam_member.idle_cluster_viewer,
    google_folder_iam_member.idle_cluster_viewer,
    google_organization_iam_member.idle_cluster_viewer,
    google_project_iam_member.monitoring_viewer,
    google_project_iam_member.job_viewer,
  ]
}

output "connection_json" {
  description = "The connection's credentials and settings as JSON, to paste into Costnative or to read the values from."
  value       = jsonencode({ credentials = local.credentials, settings = local.stated_settings })

  depends_on = [
    google_bigquery_dataset_iam_member.bq_data_viewer,
    google_bigquery_dataset_iam_member.carbon_data_viewer,
    google_bigquery_dataset_iam_member.cud_data_viewer,
    google_project_iam_member.recommender_viewer,
    google_folder_iam_member.recommender_viewer,
    google_organization_iam_member.recommender_viewer,
    google_project_iam_member.idle_cluster_viewer,
    google_folder_iam_member.idle_cluster_viewer,
    google_organization_iam_member.idle_cluster_viewer,
    google_project_iam_member.monitoring_viewer,
    google_project_iam_member.job_viewer,
  ]
}

output "granted_roles" {
  description = "Every role the Costnative service account was granted, by the scope it was granted on: a dataset, a project, a folder or the organization."
  value       = { for scope in distinct(local.grants[*].scope) : scope => sort([for grant in local.grants : grant.role if grant.scope == scope]) }
}
