variable "project_id" {
  description = "The GCP project ID"
  type        = string
}

variable "region" {
  description = "The GCP region for resources"
  type        = string
  default     = "asia-northeast1"
}

variable "environment" {
  description = "Environment name (dev, staging, prod)"
  type        = string
  default     = "dev"
}

variable "available_models" {
  description = "List of available Gemini models"
  type        = list(string)
  default = [
    "gemini-pro",
    "gemini-1.5-pro",
    "gemini-1.5-flash"
  ]
}
