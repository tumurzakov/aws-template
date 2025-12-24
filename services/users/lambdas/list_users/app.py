"""
Lambda function for listing users.
"""

import json
from typing import Any, Dict

from shared.python.aws.dynamodb import DynamoDBClient
from shared.python.common.config import config
from shared.python.common.log import get_logger, with_correlation_id
from shared.python.common.tracing import get_correlation_id

from domain.usecases import ListUsersUseCase

logger = get_logger(__name__)


def lambda_handler(event: Dict[str, Any], context: Any) -> Dict[str, Any]:
    """
    Lambda handler for listing users.

    Algorithm steps:
    1. Extract correlation ID from event/context
    2. Extract limit from query parameters (optional)
    3. Initialize dependencies (DynamoDB)
    4. Execute ListUsersUseCase
    5. Return list of users
    6. Handle errors and return appropriate status codes
    """
    correlation_id = get_correlation_id(event, context)
    logger.info("list_users invoked", extra=with_correlation_id(correlation_id))

    try:
        # Extract limit from query parameters
        query_params = event.get("queryStringParameters") or {}
        limit_str = query_params.get("limit", "100")

        try:
            limit = int(limit_str)
            if limit < 1 or limit > 1000:
                limit = 100
        except ValueError:
            limit = 100

        # Initialize dependencies
        table_name = config.get_env("USERS_TABLE_NAME")
        if not table_name:
            raise ValueError("USERS_TABLE_NAME not configured")

        dynamodb = DynamoDBClient(table_name)

        # Execute use case
        use_case = ListUsersUseCase(dynamodb)
        users = use_case.execute(limit=limit)

        logger.info(f"Listed {len(users)} users", extra=with_correlation_id(correlation_id))

        return {
            "statusCode": 200,
            "headers": {"x-correlation-id": correlation_id, "Content-Type": "application/json"},
            "body": json.dumps({"users": [user.to_dict() for user in users], "count": len(users)}),
        }

    except Exception as e:
        logger.error(f"Unexpected error: {e}", exc_info=True, extra=with_correlation_id(correlation_id))
        return {
            "statusCode": 500,
            "headers": {"x-correlation-id": correlation_id},
            "body": json.dumps({"error": "Internal server error"}),
        }

