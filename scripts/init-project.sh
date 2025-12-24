#!/bin/bash
# Script to initialize a new project from this template
# Replaces all occurrences of 'aws-project' with the new project name

set -e

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

echo -e "${GREEN}╔════════════════════════════════════════╗${NC}"
echo -e "${GREEN}║  Project Initialization Script        ║${NC}"
echo -e "${GREEN}╚════════════════════════════════════════╝${NC}"
echo ""

# Get project name
read -p "Enter project name (lowercase, alphanumeric, hyphens only): " PROJECT_NAME

if [ -z "$PROJECT_NAME" ]; then
    echo -e "${RED}Error: Project name is required${NC}"
    exit 1
fi

# Validate project name format
if [[ ! "$PROJECT_NAME" =~ ^[a-z0-9-]+$ ]]; then
    echo -e "${RED}Error: Project name must be lowercase alphanumeric with hyphens only${NC}"
    echo -e "${RED}Example: my-awesome-project${NC}"
    exit 1
fi

# Check if project name is too short
if [ ${#PROJECT_NAME} -lt 3 ]; then
    echo -e "${RED}Error: Project name must be at least 3 characters${NC}"
    exit 1
fi

# Confirm replacement
echo ""
echo -e "${YELLOW}This will replace all occurrences of 'aws-project' with '${PROJECT_NAME}'${NC}"
echo -e "${YELLOW}in the following file types: .tf, .tfvars, .md, .toml, .py, .json${NC}"
read -p "Continue? (y/N): " CONFIRM

if [[ ! "$CONFIRM" =~ ^[Yy]$ ]]; then
    echo "Aborted."
    exit 0
fi

echo ""
echo -e "${GREEN}Initializing project: ${PROJECT_NAME}${NC}"
echo ""

# Count files that will be modified
FILE_COUNT=$(find . -type f \( -name "*.tf" -o -name "*.tfvars" -o -name "*.md" -o -name "*.toml" -o -name "*.py" -o -name "*.json" \) \
    ! -path "./.git/*" \
    ! -path "./node_modules/*" \
    ! -path "./.terraform/*" \
    ! -path "./terraform.tfstate*" \
    ! -path "./*.tfplan" \
    ! -path "./scripts/init-project.sh" \
    -exec grep -l "aws-project" {} + 2>/dev/null | wc -l)

if [ "$FILE_COUNT" -eq 0 ]; then
    echo -e "${YELLOW}No files found containing 'aws-project'. Nothing to replace.${NC}"
    exit 0
fi

echo -e "${GREEN}Found ${FILE_COUNT} files to update${NC}"
echo ""

# Replace aws-project with new project name
find . -type f \( -name "*.tf" -o -name "*.tfvars" -o -name "*.md" -o -name "*.toml" -o -name "*.py" -o -name "*.json" \) \
    ! -path "./.git/*" \
    ! -path "./node_modules/*" \
    ! -path "./.terraform/*" \
    ! -path "./terraform.tfstate*" \
    ! -path "./*.tfplan" \
    ! -path "./scripts/init-project.sh" \
    -exec sed -i "s/aws-project/${PROJECT_NAME}/g" {} +

echo -e "${GREEN}✓ Replacement complete${NC}"
echo ""

# Show summary
echo -e "${GREEN}╔════════════════════════════════════════╗${NC}"
echo -e "${GREEN}║  Project Initialized Successfully!   ║${NC}"
echo -e "${GREEN}╚════════════════════════════════════════╝${NC}"
echo ""
echo -e "${YELLOW}Next steps:${NC}"
echo ""
echo "1. Review and update configuration files:"
echo "   - infra/envs/dev/terraform.tfvars"
echo "   - infra/envs/dev/variables.tf (if needed)"
echo "   - pyproject.toml"
echo ""
echo "2. Update AWS region if needed:"
echo "   - infra/envs/dev/terraform.tfvars (region = \"eu-central-1\")"
echo ""
echo "3. Initialize Terraform:"
echo "   cd infra/envs/dev"
echo "   terraform init"
echo "   terraform plan"
echo ""
echo "4. Create SSM parameter for API keys:"
echo "   aws ssm put-parameter \\"
echo "     --name \"/app/${PROJECT_NAME}/api/keys\" \\"
echo "     --value \"your-api-key-1,your-api-key-2\" \\"
echo "     --type \"SecureString\" \\"
echo "     --region <your-region>"
echo ""
echo -e "${GREEN}Happy coding! 🚀${NC}"

