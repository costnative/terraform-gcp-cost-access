# terraform-google-cost-access

Grants [Costnative](https://costnative.com) read-only access to one GCP billing export and,
optionally, to its Carbon Footprint and committed use discount metadata exports, to the cost
recommendations of the projects, folders or organization you list, and to the Cloud Monitoring
metrics and BigQuery jobs of the projects you list.

Guide: <https://docs.costnative.com/connect/google-cloud#connect-with-terraform>.

Costnative provisions a service account for your organization in its own project and runs the
BigQuery queries there, at its own cost. This module grants that account **BigQuery Data Viewer**
on your billing export dataset and, when you name them, on your Carbon Footprint and committed use
discount metadata export datasets, and, on each project in `recommender_project_ids`, each folder in
`recommender_folder_ids` and the organization in `recommender_organization_id`, the Recommender
viewer roles for Compute, committed use discounts and Cloud SQL. On each project in
`monitoring_project_ids` it grants **Monitoring Viewer**, so Costnative can read the Cloud Monitoring
metrics you bind to a business metric, and on each project in `job_projects` **BigQuery Resource
Viewer**, so Costnative can read what each query job used. No service account or key is created in
your cloud, and no secret ever leaves it.

## Requirements

- Terraform >= 1.9 or OpenTofu >= 1.12, with the Google provider >= 6.0.0, < 9.0.0.
- Permission to set IAM policy on the billing export dataset and, when you list any, on each
  project, folder or organization the recommender inputs name and each project in
  `monitoring_project_ids` and `job_projects`.
- A **Detailed usage cost** BigQuery billing export, in a US or EU multi-region dataset. Standard
  export does not carry the per-resource cost fields Costnative needs. A dedicated project for the
  export is recommended. Enable it under **Billing → Billing export → BigQuery export**; it takes a
  few hours to start populating.

## Install

Terraform downloads the module and its providers from the Terraform Registry. Put the configuration of
**Quick start** in a directory of its own, with your values, and run:

```bash
terraform init
terraform apply
```

## Setup

1. Enable the Detailed usage cost export, and note the project, the dataset and the billing
   account ID.
2. Get your organization's Costnative service account. In Costnative, open **Settings**,
   **Integrations**, **Google Cloud**, **Connect**, **Other ways to connect**, **Add billing account**.
   With the Costnative Terraform provider, the `costnative_provider_trust_identity` resource returns it
   instead, as `service_account_email`.
3. Apply this module with that email, which grants it BigQuery Data Viewer on the dataset. To have
   Costnative read the projects' cost recommendations into **Savings**, list them in
   `recommender_project_ids`, or their folders in `recommender_folder_ids` or their organization in
   `recommender_organization_id`. To have Costnative read the billing account's provider-reported
   carbon footprint, export it to BigQuery (**Carbon Footprint → Export**) into a dataset in the same
   project and name that dataset in `carbon_dataset_id`. To have Costnative list the billing
   account's spend-based committed use discounts, enable the committed use discount metadata export
   (Preview, under **Billing → Billing export**; it needs Billing Account Administrator) into a new
   dataset in the same project, since Google's export setup says not to use an existing one, and
   name that dataset in `cud_dataset_id`. To have Costnative read Cloud Monitoring metrics for
   business metrics, list the projects the queries name in `monitoring_project_ids`, with the
   Cloud Monitoring API (`monitoring.googleapis.com`) enabled on each. To have Costnative read what
   the projects' BigQuery query jobs used, name them with their locations in `job_projects`.
4. If your organization restricts who may get access, allow the customer ID (policy Domain
   Restricted Sharing) or the organization ID (policy Restrict allowed policy members in IAM allow
   policies) Costnative shows beside the email.
5. Connect the billing account in Costnative with the three values. One connection per billing
   account.

## Quick start

```hcl
provider "google" {
  project = "my-billing-project"
}

module "costnative" {
  source  = "costnative/cost-access/google"
  version = "~> 0.1.0"

  project_id            = "my-billing-project"
  billing_dataset_id    = "billing_export"
  billing_account_id    = "012345-ABCDEF-678901"
  service_account_email = "org-aaaaaaaaaaaaaaaaaaaaaaaaaa@costnative-prod-connect.iam.gserviceaccount.com"

  # Optional: read these projects' cost recommendations into Savings.
  recommender_project_ids = ["my-app-prod", "my-app-dev"]

  # Optional: read the Carbon Footprint export in this dataset of the same project.
  carbon_dataset_id = "carbon_footprint"

  # Optional: read the committed use discount metadata export in this dataset of the same project.
  cud_dataset_id = "cud_metadata"

  # Optional: read these projects' Cloud Monitoring metrics for business metrics.
  monitoring_project_ids = ["my-app-prod"]

  # Optional: read these projects' finished BigQuery query jobs, in the locations they run in.
  job_projects = { "my-analytics-prod" = ["US", "europe-west3"] }
}
```

Add this output and read it after the apply:

```hcl
output "connection_json" {
  value = module.costnative.connection_json
}
```

```bash
terraform output -raw connection_json
```

In Costnative, open **Settings**, **Integrations**, **Google Cloud**, **Connect** and paste the JSON under
**Paste the output here**. It holds the billing account ID, project and dataset, and in `settings` the
carbon and committed use discount datasets and the job projects when you set them.

### Recommendations across a folder or organization

Instead of listing projects, grant the Recommender viewer roles on folders or the whole
organization, by numeric ID. Every project under them inherits the roles, including projects created
later:

```hcl
provider "google" {
  project = "my-billing-project"
}

module "costnative" {
  source  = "costnative/cost-access/google"
  version = "~> 0.1.0"

  project_id            = "my-billing-project"
  billing_dataset_id    = "billing_export"
  billing_account_id    = "012345-ABCDEF-678901"
  service_account_email = "org-aaaaaaaaaaaaaaaaaaaaaaaaaa@costnative-prod-connect.iam.gserviceaccount.com"

  # Optional: read the cost recommendations of every project under these folders, or under the
  # whole organization.
  recommender_folder_ids      = ["123456789012"]
  recommender_organization_id = null
}
```

Costnative reads recommendations only for the projects that appear in the billing export's recent
cost rows, at most 100 per connection, whichever inputs grant the roles. A grant on a folder or the
organization lets the service account read the cost recommendations of every project under it.

### Terraform only

With the Costnative provider, the whole connection is one apply:

```hcl
terraform {
  required_providers {
    google = {
      source = "hashicorp/google"
    }
    costnative = {
      source  = "costnative/costnative"
      version = "~> 0.1.0"
    }
  }
}

provider "google" {
  project = "my-billing-project"
}

provider "costnative" {}

resource "costnative_provider_trust_identity" "this" {
  provider_key = "gcp"
}

module "costnative" {
  source  = "costnative/cost-access/google"
  version = "~> 0.1.0"

  project_id            = "my-billing-project"
  billing_dataset_id    = "billing_export"
  billing_account_id    = "012345-ABCDEF-678901"
  service_account_email = costnative_provider_trust_identity.this.service_account_email
}

resource "costnative_connection" "gcp" {
  provider_key = "gcp"
  name         = "GCP billing"
  credentials  = module.costnative.credentials
  settings     = module.costnative.settings
}
```

Set `COSTNATIVE_TERRAFORM_TOKEN` to an organization token with `manageConnections` and
`viewConnections` before you apply. The [Costnative provider's page](https://registry.terraform.io/providers/costnative/costnative/latest/docs)
lists its other settings.

The outputs the connection reads wait for every grant. A dataset grant takes a little while to
propagate, and `costnative_connection` retries the connection for
up to three minutes while Costnative reports the dataset as not yet shared.

Costnative deletes its service account once no connection or Cloud Storage destination has used it
for a while. A refresh of `costnative_provider_trust_identity` then finds it gone, so the next plan creates
the account again and this module grants it its roles again in the same apply.

## Inputs

| Name | Description | Type | Default |
|------|-------------|------|---------|
| `project_id` | Project hosting the BigQuery billing export. | `string` | required |
| `billing_dataset_id` | Dataset holding the detailed billing export. | `string` | required |
| `billing_account_id` | Cloud Billing account whose export the dataset holds. | `string` | required |
| `service_account_email` | The service account Costnative provisioned for your organization. | `string` | required |
| `grant_idle_resources` | Whether Costnative may find idle GKE clusters. True grants the GKE diagnosis viewer role below wherever the three Recommender viewer roles go. | `bool` | `false` |
| `carbon_dataset_id` | Dataset in `project_id` holding the Carbon Footprint export. Null grants nothing on it. | `string` | `null` |
| `cud_dataset_id` | Dataset in `project_id` holding the committed use discount metadata export (Preview), a dataset of its own. Null grants nothing on it. | `string` | `null` |
| `recommender_project_ids` | Projects whose cost recommendations Costnative reads into **Savings**. Each gets the three Recommender viewer roles below. | `set(string)` | `[]` |
| `recommender_folder_ids` | Numeric folder IDs whose projects' cost recommendations Costnative reads; each folder gets the three Recommender viewer roles. | `set(string)` | `[]` |
| `recommender_organization_id` | Numeric organization ID whose projects' cost recommendations Costnative reads; it gets the three Recommender viewer roles. Null grants nothing on it. | `string` | `null` |
| `monitoring_project_ids` | Projects whose Cloud Monitoring metrics Costnative reads for business metrics, or scoping projects whose metrics scope covers them. Each gets Monitoring Viewer. | `set(string)` | `[]` |
| `job_projects` | Projects whose finished BigQuery query jobs Costnative reads, each with the locations its jobs run in, at most 20 pairs in all. Each gets BigQuery Resource Viewer. | `map(list(string))` | `{}` |

## Outputs

| Name | Description |
|------|-------------|
| `credentials` | Map of `billing_account_id`, `project_id`, `billing_dataset`. |
| `settings` | `carbon_dataset` when `carbon_dataset_id` is set, `cud_dataset` when `cud_dataset_id` is set and `job_projects`, as sorted `project:location` pairs, when `job_projects` is set, for `costnative_connection`; otherwise empty. |
| `connection_json` | The connection's credentials and settings as JSON, to paste into Costnative or to read the values from. |
| `granted_roles` | Map of every scope the Costnative service account was granted a role on, a dataset, project, folder or organization, to the roles granted there. |

The field names are Costnative's contract. Do not rename them on the way in. None of them
authenticates: access comes from the dataset grant.

## Permissions granted

- `roles/bigquery.dataViewer` on `billing_dataset_id` only, to the Costnative service account. No
  other dataset in the project is readable, and Costnative runs no job in your project.
- `roles/bigquery.dataViewer` on `carbon_dataset_id`, only when you set it, for the same account.
- `roles/bigquery.dataViewer` on `cud_dataset_id`, only when you set it, for the same account.
- A dataset named in more than one of these inputs is granted once.
- On each project in `recommender_project_ids`, each folder in `recommender_folder_ids` and the
  organization in `recommender_organization_id`, and on none by default:

  | Role | Recommenders Costnative reads with it |
  |---|---|
  | `roles/recommender.computeViewer` | VM and managed instance group machine type, idle VM, idle disk, idle IP address, idle image |
  | `roles/recommender.projectCudViewer` | committed use discount purchase |
  | `roles/recommender.cloudsqlViewer` | idle and overprovisioned Cloud SQL instances |
  | `roles/recommender.containerDiagnosisViewer` | idle GKE clusters, optional: only with `grant_idle_resources` |

  These are the narrowest predefined roles that cover those recommenders. They read
  recommendations and insights only, and change nothing. `roles/recommender.viewer` is not
  granted: it would also expose the project's IAM, firewall and security insights. A folder or
  organization grant is inherited by every project under it. The GKE diagnosis role also lists the
  clusters' certificate and version diagnoses, which Costnative never reads.
- `roles/monitoring.viewer` on `monitoring_project_ids`, on each project in it and on none by
  default, for the Cloud Monitoring metrics you bind to a business metric. A grant on a scoping
  project covers the projects in its metrics scope. It is the narrowest predefined role that reads
  time series, and it also reads the project's dashboards, alerting policies, uptime checks and
  notification channel settings, which Costnative never calls. It is never granted on a folder or
  the organization.
- `roles/bigquery.resourceViewer` on `job_projects`, on each project in it and on none by default, for
  the project's finished query jobs. Costnative reads each job's IDs, times, statement type, labels,
  bytes billed, slot time, reservation, cache use and error reason. The role also covers the user who
  ran each job and the project's slot reservations and commitments, neither of which Costnative reads.
  It covers each job's query text too. Costnative reads that only while the connection's
  `job_statements` setting is `"true"`, which is off until you turn it on. While it is on, anyone who
  may view costs in a workspace that covers the job's project can read the query text, one job at a
  time, in three ways:
  - in the console, by opening the job
  - through the Public API, with `GET /v1/bigquery/jobs/{jobId}` and an API token that has `viewCosts`
  - through the Costnative MCP server, where an AI assistant calls the tool `get_bigquery_job` with
    `viewCosts`, from its token or its user's sign-in

  Each read goes to Google live and also returns the tables the job read and its stages. Costnative
  neither stores nor logs any of it. What a script or an assistant does with the answer is up to
  whoever runs it. The role reads no table data and cannot run a job, and it is never granted on a
  folder or the organization.

## Security

- No credential is created, stored in state or handed to Costnative.
- Removing the module with `terraform destroy` revokes Costnative's access completely. Removing a
  project from `recommender_project_ids`, a folder from `recommender_folder_ids` or the organization
  from `recommender_organization_id` revokes its three roles, and the GKE diagnosis role where
  `grant_idle_resources` granted it, and leaves its other bindings alone. Setting
  `grant_idle_resources`
  back to false revokes only the GKE diagnosis role.
  Removing a project from `monitoring_project_ids` revokes its Monitoring Viewer role, and from
  `job_projects` its BigQuery Resource Viewer role, the same way.

## Versions

Versions are `v0.1.N`, and each release raises the last number. Where a release asks you to change something,
that line of its [release notes](https://github.com/costnative/terraform-google-cost-access/releases) starts with `Breaking:`.

## Support

Questions, bugs, ideas and vulnerabilities all go to <https://costnative.com/contact>. Name the version you
use and the message you saw, and leave out tokens. [SECURITY.md](https://github.com/costnative/terraform-google-cost-access/blob/main/SECURITY.md)
says what else a vulnerability report needs.

## Documentation for AI agents

The documentation is Markdown too. The guide to this package is
<https://docs.costnative.com/connect/google-cloud.md>, and <https://docs.costnative.com/llms.txt> is where an
agent starts. Every guide is Markdown at its address with `.md` at the end, and
<https://docs.costnative.com/llms-full.txt> holds them all in one file to search.

## License

Apache-2.0, see [LICENSE](LICENSE).
