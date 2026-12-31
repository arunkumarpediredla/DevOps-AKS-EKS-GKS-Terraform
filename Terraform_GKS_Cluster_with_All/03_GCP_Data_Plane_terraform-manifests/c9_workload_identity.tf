resource "google_service_account_iam_member" "workload_identity" {
  for_each = google_service_account.application

  service_account_id = each.value.name
  role               = "roles/iam.workloadIdentityUser"
  member             = "serviceAccount:${var.project_id}.svc.id.goog[default/${each.key}]"
}
