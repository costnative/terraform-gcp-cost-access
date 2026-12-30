variable "project_id" {
  description = "Project hosting the BigQuery billing export."
  type        = string
}

variable "billing_dataset_id" {
  description = "Dataset holding the detailed billing export."
  type        = string
}

variable "billing_account_id" {
  description = "Cloud Billing account whose export the dataset holds."
  type        = string
}

variable "service_account_email" {
  description = "The service account Costnative provisioned for your organization. In Costnative, open Settings, Integrations, Google Cloud, Connect, Other ways to connect, Add billing account."
  type        = string
}

variable "recommender_folder_ids" {
  description = "Numeric IDs of the folders whose projects' cost recommendations Costnative may read."
  type        = set(string)
  default     = []
}

variable "recommender_organization_id" {
  description = "Numeric ID of the organization whose projects' cost recommendations Costnative may read. Null grants none."
  type        = string
  default     = null
}
