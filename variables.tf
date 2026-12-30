variable "project_id" {
  description = "GCP project hosting the BigQuery billing export."
  type        = string

  validation {
    condition     = can(regex("^[a-z][a-z0-9-]{4,28}[a-z0-9]$", var.project_id))
    error_message = "Must be a valid GCP project ID."
  }
}

variable "billing_dataset_id" {
  description = "BigQuery dataset holding the detailed billing export, e.g. \"billing_export\"."
  type        = string

  validation {
    condition     = can(regex("^[a-zA-Z0-9_]+$", var.billing_dataset_id))
    error_message = "Must be a valid BigQuery dataset ID (letters, digits and underscores)."
  }
}

variable "billing_account_id" {
  description = "Cloud Billing account whose export the dataset holds, e.g. \"012345-ABCDEF-678901\"."
  type        = string

  validation {
    condition     = can(regex("^[0-9A-F]{6}-[0-9A-F]{6}-[0-9A-F]{6}$", var.billing_account_id))
    error_message = "Must be a Cloud Billing account ID: three hyphenated groups of six uppercase hexadecimal characters."
  }
}

variable "service_account_email" {
  description = "The service account Costnative provisioned for your organization, the service_account_email of the costnative_provider_trust_identity resource with provider_key = \"gcp\". Without the Costnative provider: In Costnative, open Settings, Integrations, Google Cloud, Connect, Other ways to connect, Add billing account."
  type        = string

  validation {
    condition     = can(regex("^[a-z][a-z0-9-]{4,28}[a-z0-9]@[a-z][a-z0-9-]{4,28}[a-z0-9]\\.iam\\.gserviceaccount\\.com$", var.service_account_email))
    error_message = "Must be a GCP service account email ending in .iam.gserviceaccount.com."
  }
}

variable "grant_idle_resources" {
  description = "Whether Costnative may find idle GKE clusters: grants Recommender Container Diagnosis Viewer (roles/recommender.containerDiagnosisViewer) on every project, folder and organization the cost recommendation roles are granted on. The role also lists the clusters' certificate and version diagnoses, which Costnative never reads. False grants nothing more."
  type        = bool
  default     = false
  nullable    = false
}

variable "carbon_dataset_id" {
  description = "BigQuery dataset in project_id that the Carbon Footprint export writes its carbon_footprint table to, e.g. \"carbon_footprint\". Null grants nothing on it and leaves Costnative's carbon footprint report empty for this billing account."
  type        = string
  default     = null

  validation {
    condition     = var.carbon_dataset_id == null || can(regex("^[a-zA-Z0-9_]+$", var.carbon_dataset_id))
    error_message = "Must be null or a valid BigQuery dataset ID (letters, digits and underscores)."
  }
}

variable "cud_dataset_id" {
  description = "BigQuery dataset in project_id that the committed use discount metadata export (Preview) writes its cud_subscriptions_export table to, e.g. \"cud_metadata\". It is a dataset of its own, because Google's export setup says not to use an existing one, and enabling the export needs Billing Account Administrator. Null grants nothing on it and leaves Costnative's committed use discount inventory empty for this billing account."
  type        = string
  default     = null

  validation {
    condition     = var.cud_dataset_id == null || can(regex("^[a-zA-Z0-9_]+$", var.cud_dataset_id))
    error_message = "Must be null or a valid BigQuery dataset ID (letters, digits and underscores)."
  }
}

variable "recommender_project_ids" {
  description = "Projects whose cost recommendations Costnative reads into its savings queue. Each is granted Compute, project committed use discount and Cloud SQL Recommender viewer for the Costnative service account. Empty grants nothing beyond the billing dataset."
  type        = set(string)
  default     = []
  nullable    = false

  validation {
    condition     = alltrue([for id in var.recommender_project_ids : can(regex("^[a-z][a-z0-9-]{4,28}[a-z0-9]$", id))])
    error_message = "Each entry must be a valid GCP project ID."
  }
}

variable "recommender_folder_ids" {
  description = "Folders whose projects' cost recommendations Costnative reads, by numeric folder ID. Each folder is granted the same three Recommender viewer roles, which every project under it inherits, including projects created later. Costnative reads only the projects that appear in the billing export's recent cost rows. Empty grants nothing on a folder."
  type        = set(string)
  default     = []
  nullable    = false

  validation {
    condition     = alltrue([for id in var.recommender_folder_ids : can(regex("^[0-9]{1,20}$", id))])
    error_message = "Each entry must be a numeric folder ID, such as 123456789012, not folders/123456789012 or a display name."
  }
}

variable "recommender_organization_id" {
  description = "Organization whose projects' cost recommendations Costnative reads, by numeric organization ID. The organization is granted the same three Recommender viewer roles, which every project in it inherits. Costnative reads only the projects that appear in the billing export's recent cost rows. Null grants nothing on the organization."
  type        = string
  default     = null

  validation {
    condition     = var.recommender_organization_id == null || can(regex("^[0-9]{1,20}$", var.recommender_organization_id))
    error_message = "Must be null or a numeric organization ID, such as 123456789012, not organizations/123456789012 or a domain."
  }
}

variable "monitoring_project_ids" {
  description = "Projects whose Cloud Monitoring metrics Costnative reads for the business metrics you bind, or scoping projects whose metrics scope covers the projects to read. Each is granted Monitoring Viewer for the Costnative service account, which also reads the project's dashboards, alerting policies, uptime checks and notification channel settings. Empty grants nothing on a project for metrics."
  type        = set(string)
  default     = []
  nullable    = false

  validation {
    condition     = alltrue([for id in var.monitoring_project_ids : can(regex("^[a-z][a-z0-9-]{4,28}[a-z0-9]$", id))])
    error_message = "Each entry must be a valid GCP project ID."
  }
}

variable "job_projects" {
  description = "Projects whose finished BigQuery query jobs Costnative reads, each with the BigQuery locations its jobs run in, e.g. { \"analytics-prod\" = [\"US\", \"europe-west3\"] }. Each project is granted BigQuery Resource Viewer for the Costnative service account. Costnative reads job metadata: IDs, times, statement type, labels, bytes billed, slot time, reservation and error reason. The role also covers the user who ran a job, which Costnative does not read, and each job's statement, which it reads live, for one job at a time, only where the connection's job_statements setting is \"true\", and neither stores nor logs. At most 20 project and location pairs. Empty grants nothing on a project for jobs."
  type        = map(list(string))
  default     = {}
  nullable    = false

  validation {
    condition     = alltrue([for id in keys(var.job_projects) : can(regex("^[a-z][a-z0-9-]{4,28}[a-z0-9]$", id))])
    error_message = "Each key must be a valid GCP project ID."
  }

  validation {
    condition = alltrue([
      for locations in values(var.job_projects) :
      length(locations) > 0 && alltrue([for location in locations : can(regex("^([Uu][Ss]|[Ee][Uu]|[a-z]{2,20}-[a-z]{2,20}[0-9]{1,2})$", location))])
    ])
    error_message = "Each project needs at least one BigQuery location, such as US, EU or europe-west3, not region-us."
  }

  # Costnative reads this many pairs on one connection and reports the rest as not configured, so a
  # further project would be granted and never read. Costnative's own build checks the number.
  validation {
    condition     = length(flatten([for locations in values(var.job_projects) : distinct(locations)])) <= 20
    error_message = "At most 20 project and location pairs: Costnative reads no more on one connection."
  }
}
