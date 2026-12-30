module "costnative" {
  source = "../.."

  project_id              = var.project_id
  billing_dataset_id      = var.billing_dataset_id
  billing_account_id      = var.billing_account_id
  service_account_email   = var.service_account_email
  recommender_project_ids = var.recommender_project_ids
  carbon_dataset_id       = var.carbon_dataset_id
  cud_dataset_id          = var.cud_dataset_id
  monitoring_project_ids  = var.monitoring_project_ids
}

output "credentials" {
  value = module.costnative.credentials
}

output "settings" {
  value = module.costnative.settings
}

output "connection_json" {
  value = module.costnative.connection_json
}
