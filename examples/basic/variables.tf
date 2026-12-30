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

variable "recommender_project_ids" {
  description = "Projects whose cost recommendations Costnative may read. Empty grants none."
  type        = set(string)
  default     = []
}

variable "carbon_dataset_id" {
  description = "Dataset holding the Carbon Footprint export, in the same project. Null grants none."
  type        = string
  default     = null
}

variable "cud_dataset_id" {
  description = "Dataset holding the committed use discount metadata export, in the same project. Null grants none."
  type        = string
  default     = null
}

variable "monitoring_project_ids" {
  description = "Projects whose Cloud Monitoring metrics Costnative may read for business metrics. Empty grants none."
  type        = set(string)
  default     = []
}
