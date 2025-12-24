"""
Lambda function for syncing users from external CRM.
"""

import json
from typing import Any, Dict

from shared.python.aws.dynamodb import DynamoDBClient
from shared.python.common.config import config
from shared.python.common.log import get_logger, with_correlation_id
from shared.python.common.tracing import get_correlation_id

logger = get_logger(__name__)


def lambda_handler(event: Dict[str, Any], context: Any) -> Dict[str, Any]:
    """
    Lambda handler for syncing users from CRM.

    Algorithm steps:
    1. Extract correlation ID
    2. Initialize DynamoDB client
    3. Fetch users from external CRM (via API or SQS message)
    4. For each user:
       a. Check if exists in DynamoDB
       b. Create or update user record
    5. Return sync statistics
    6. Handle errors and retries
    """
    correlation_id = get_correlation_id(event, context)
    logger.info("sync_from_crm invoked", extra=with_correlation_id(correlation_id))

    try:
        # Initialize dependencies
        table_name = config.get_env("USERS_TABLE_NAME")
        if not table_name:
            raise ValueError("USERS_TABLE_NAME not configured")

        dynamodb = DynamoDBClient(table_name)

        # Get CRM API endpoint from SSM or env
        crm_api_url = config.get_env("CRM_API_URL")
        if not crm_api_url:
            # Try SSM
            try:
                # Get project_name from environment variable
                project_name = config.get_env("PROJECT_NAME", "app")
                crm_api_url = config.get_ssm_parameter(f"/app/{project_name}/crm/api_url")
            except Exception:
                raise ValueError("CRM_API_URL not configured")

        # TODO: Implement CRM API client and sync logic
        # For now, return placeholder
        logger.info(f"Would sync from CRM: {crm_api_url}", extra=with_correlation_id(correlation_id))

        return {
            "statusCode": 200,
            "headers": {"x-correlation-id": correlation_id},
            "body": json.dumps({"message": "Sync completed", "synced": 0}),
        }

    except Exception as e:
        logger.error(f"Sync error: {e}", exc_info=True, extra=with_correlation_id(correlation_id))
        raise  # Let Lambda retry on error

