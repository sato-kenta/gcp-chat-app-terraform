#!/bin/bash

# Setup script for GCP Chat App Terraform project
# This script helps automate the initial setup process

set -e

echo "🚀 GCP Chat App Setup Script"
echo "=============================="
echo ""

# Check if gcloud is installed
if ! command -v gcloud &> /dev/null; then
    echo "❌ gcloud CLI is not installed. Please install it first:"
    echo "   https://cloud.google.com/sdk/docs/install"
    exit 1
fi

# Get project ID
read -p "Enter your GCP Project ID: " PROJECT_ID

if [ -z "$PROJECT_ID" ]; then
    echo "❌ Project ID is required"
    exit 1
fi

# Get region
read -p "Enter GCP Region (default: asia-northeast1): " REGION
REGION=${REGION:-asia-northeast1}

echo ""
echo "📝 Configuration:"
echo "   Project ID: $PROJECT_ID"
echo "   Region: $REGION"
echo ""

read -p "Continue with setup? (y/n) " -n 1 -r
echo ""

if [[ ! $REPLY =~ ^[Yy]$ ]]; then
    echo "Setup cancelled"
    exit 0
fi

echo ""
echo "1️⃣  Setting up GCP project..."
gcloud config set project $PROJECT_ID

echo ""
echo "2️⃣  Enabling required APIs..."
gcloud services enable aiplatform.googleapis.com
gcloud services enable run.googleapis.com
gcloud services enable storage.googleapis.com
gcloud services enable artifactregistry.googleapis.com
gcloud services enable cloudbuild.googleapis.com

echo ""
echo "3️⃣  Creating Terraform state bucket..."
gsutil mb -l $REGION gs://$PROJECT_ID-terraform-state 2>/dev/null || echo "Bucket already exists"
gsutil versioning set on gs://$PROJECT_ID-terraform-state

echo ""
echo "4️⃣  Creating terraform.tfvars..."
cd terraform
cat > terraform.tfvars <<EOF
project_id  = "$PROJECT_ID"
region      = "$REGION"
environment = "dev"
EOF

echo ""
echo "5️⃣  Updating backend configuration in main.tf..."
sed -i.bak "s/your-terraform-state-bucket/$PROJECT_ID-terraform-state/g" main.tf
rm -f main.tf.bak

echo ""
echo "✅ Setup complete!"
echo ""
echo "Next steps:"
echo "1. Review and update terraform/terraform.tfvars if needed"
echo "2. Run: cd terraform && terraform init"
echo "3. Run: terraform plan"
echo "4. Run: terraform apply"
echo "5. Build and deploy the application"
echo ""
echo "For GitHub Actions CI/CD, set these secrets in your repository:"
echo "- GOOGLE_CREDENTIALS (service account key JSON)"
echo "- GCP_PROJECT_ID ($PROJECT_ID)"
echo "- GCP_REGION ($REGION)"
echo ""
