output "cloud_run_url" {
  description = "URL of the deployed chat application"
  value       = google_cloud_run_service.chat_app.status[0].url
}

output "service_account_email" {
  description = "Email of the service account used by the chat application"
  value       = google_service_account.chat_app_sa.email
}

output "artifact_registry_repository" {
  description = "Artifact Registry repository for Docker images"
  value       = google_artifact_registry_repository.chat_app_repo.name
}

output "chat_logs_bucket" {
  description = "Storage bucket for chat logs"
  value       = google_storage_bucket.chat_logs.name
}

output "terraform_state_bucket" {
  description = "Storage bucket for Terraform state"
  value       = google_storage_bucket.terraform_state.name
}

output "docker_image_path" {
  description = "Full path to push Docker images"
  value       = "${var.region}-docker.pkg.dev/${var.project_id}/${google_artifact_registry_repository.chat_app_repo.repository_id}/chat-app"
}
