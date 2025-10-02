terraform {
  required_version = ">= 1.5.0"
  
  required_providers {
    google = {
      source  = "hashicorp/google"
      version = "~> 5.0"
    }
  }

  backend "gcs" {
    bucket = "your-terraform-state-bucket"
    prefix = "terraform/state"
  }
}

provider "google" {
  project = var.project_id
  region  = var.region
}

# Enable required APIs
resource "google_project_service" "run_api" {
  service            = "run.googleapis.com"
  disable_on_destroy = false
}

resource "google_project_service" "artifactregistry_api" {
  service            = "artifactregistry.googleapis.com"
  disable_on_destroy = false
}

resource "google_project_service" "aiplatform_api" {
  service            = "aiplatform.googleapis.com"
  disable_on_destroy = false
}

resource "google_project_service" "storage_api" {
  service            = "storage.googleapis.com"
  disable_on_destroy = false
}

resource "google_project_service" "cloudbuild_api" {
  service            = "cloudbuild.googleapis.com"
  disable_on_destroy = false
}

# Create Terraform state bucket
resource "google_storage_bucket" "terraform_state" {
  name          = "${var.project_id}-terraform-state"
  location      = var.region
  force_destroy = false

  versioning {
    enabled = true
  }

  lifecycle_rule {
    condition {
      age = 30
    }
    action {
      type = "Delete"
    }
  }
}

# Create Artifact Registry repository for Docker images
resource "google_artifact_registry_repository" "chat_app_repo" {
  location      = var.region
  repository_id = "chat-app-repo"
  description   = "Docker repository for chat application"
  format        = "DOCKER"

  depends_on = [google_project_service.artifactregistry_api]
}

# Create service account for Cloud Run
resource "google_service_account" "chat_app_sa" {
  account_id   = "chat-app-service-account"
  display_name = "Chat Application Service Account"
  description  = "Service account for chat application running on Cloud Run"
}

# Grant AI Platform User role to service account
resource "google_project_iam_member" "chat_app_ai_user" {
  project = var.project_id
  role    = "roles/aiplatform.user"
  member  = "serviceAccount:${google_service_account.chat_app_sa.email}"
}

# Grant Vertex AI User role
resource "google_project_iam_member" "chat_app_vertex_ai_user" {
  project = var.project_id
  role    = "roles/ml.developer"
  member  = "serviceAccount:${google_service_account.chat_app_sa.email}"
}

# Create Cloud Run service
resource "google_cloud_run_service" "chat_app" {
  name     = "chat-app"
  location = var.region

  template {
    spec {
      service_account_name = google_service_account.chat_app_sa.email
      
      containers {
        image = "${var.region}-docker.pkg.dev/${var.project_id}/${google_artifact_registry_repository.chat_app_repo.repository_id}/chat-app:latest"
        
        ports {
          container_port = 4567
        }
        
        env {
          name  = "GCP_PROJECT_ID"
          value = var.project_id
        }
        
        env {
          name  = "GCP_REGION"
          value = var.region
        }
        
        resources {
          limits = {
            cpu    = "1000m"
            memory = "512Mi"
          }
        }
      }
    }
    
    metadata {
      annotations = {
        "autoscaling.knative.dev/minScale" = "0"
        "autoscaling.knative.dev/maxScale" = "10"
      }
    }
  }

  traffic {
    percent         = 100
    latest_revision = true
  }

  depends_on = [
    google_project_service.run_api,
    google_project_service.aiplatform_api
  ]
}

# Make Cloud Run service publicly accessible
resource "google_cloud_run_service_iam_member" "chat_app_public_access" {
  service  = google_cloud_run_service.chat_app.name
  location = google_cloud_run_service.chat_app.location
  role     = "roles/run.invoker"
  member   = "allUsers"
}

# Create a storage bucket for chat logs (optional)
resource "google_storage_bucket" "chat_logs" {
  name          = "${var.project_id}-chat-logs"
  location      = var.region
  force_destroy = true

  lifecycle_rule {
    condition {
      age = 90
    }
    action {
      type = "Delete"
    }
  }

  uniform_bucket_level_access = true
}

# Grant storage access to service account
resource "google_storage_bucket_iam_member" "chat_logs_writer" {
  bucket = google_storage_bucket.chat_logs.name
  role   = "roles/storage.objectAdmin"
  member = "serviceAccount:${google_service_account.chat_app_sa.email}"
}
