# Cost recommendations for every project under some folders, or the whole organization, instead of a
# project list: the folders and organization get the Recommender viewer roles, and their projects,
# including ones created later, inherit them.
module "costnative" {
  source = "../.."

  project_id                  = var.project_id
  billing_dataset_id          = var.billing_dataset_id
  billing_account_id          = var.billing_account_id
  service_account_email       = var.service_account_email
  recommender_folder_ids      = var.recommender_folder_ids
  recommender_organization_id = var.recommender_organization_id
}

output "connection_json" {
  value = module.costnative.connection_json
}

output "granted_roles" {
  value = module.costnative.granted_roles
}
