#!/bin/bash
# Prepare all Lambda functions
# 
# NOTE: If using Lambda Layers (recommended), this script is optional.
# Layers are created automatically by Terraform modules.
#
# This script is kept for backward compatibility or when layers are not used.

set -e

PROJECT_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
SHARED_DIR="$PROJECT_ROOT/shared"
USE_LAYERS="${USE_LAYERS:-true}"

echo "Preparing Lambda functions..."
echo "USE_LAYERS=$USE_LAYERS (set USE_LAYERS=false to copy code instead of using layers)"

# Find all Lambda directories
find "$PROJECT_ROOT/services" -type d -name "lambdas" | while read lambdas_dir; do
    # Find service directory (parent of lambdas)
    SERVICE_DIR="$(dirname "$lambdas_dir")"
    DOMAIN_DIR="$SERVICE_DIR/domain"
    
    find "$lambdas_dir" -mindepth 1 -maxdepth 1 -type d | while read lambda_dir; do
        echo "Preparing $(basename "$lambda_dir")..."
        
        if [ "$USE_LAYERS" = "false" ]; then
            # Remove old shared and domain directories if exist
            if [ -d "$lambda_dir/shared" ]; then
                rm -rf "$lambda_dir/shared"
            fi
            if [ -d "$lambda_dir/domain" ]; then
                rm -rf "$lambda_dir/domain"
            fi
            
            # Copy shared code (common across all services)
            if [ -d "$SHARED_DIR" ]; then
                cp -r "$SHARED_DIR" "$lambda_dir/"
                echo "  ✓ Copied shared code to $lambda_dir"
            fi
            
            # Copy domain code (service-specific)
            if [ -d "$DOMAIN_DIR" ]; then
                cp -r "$DOMAIN_DIR" "$lambda_dir/"
                echo "  ✓ Copied domain code to $lambda_dir"
            fi
        else
            # When using layers, just clean up old copies
            if [ -d "$lambda_dir/shared" ]; then
                rm -rf "$lambda_dir/shared"
                echo "  ✓ Removed old shared code (using layer instead)"
            fi
            if [ -d "$lambda_dir/domain" ]; then
                rm -rf "$lambda_dir/domain"
                echo "  ✓ Removed old domain code (using layer instead)"
            fi
        fi
    done
done

echo "✓ All Lambda functions prepared"

