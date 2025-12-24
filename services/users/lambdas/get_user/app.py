"""
Lambda function for getting a user by ID.
"""

import json
from typing import Any, Dict
from uuid import UUID

from shared.python.aws.dynamodb import DynamoDBClient
from shared.python.common.config import config
from shared.python.common.log import get_logger, with_correlation_id
from shared.python.common.tracing import get_correlation_id

from domain.usecases import GetUserUseCase

logger = get_logger(__name__)


def lambda_handler(event: Dict[str, Any], context: Any) -> Dict[str, Any]:
    """
    Lambda handler for getting a user.

    Algorithm steps:
    1. Extract correlation ID from event/context
    2. Extract user_id from path parameters or query string
    3. Initialize dependencies (DynamoDB)
    4. Execute GetUserUseCase
    5. Return user or 404 if not found
    6. Handle errors and return appropriate status codes
    """
    correlation_id = get_correlation_id(event, context)
    logger.info("get_user invoked", extra=with_correlation_id(correlation_id))

    try:
        # Extract user_id from path parameters (API Gateway) or query string
        path_params = event.get("pathParameters") or {}
        query_params = event.get("queryStringParameters") or {}
        user_id_str = path_params.get("user_id") or query_params.get("user_id")

        if not user_id_str:
            return {
                "statusCode": 400,
                "headers": {"x-correlation-id": correlation_id},
                "body": json.dumps({"error": "user_id is required"}),
            }

        try:
            user_id = UUID(user_id_str)
        except ValueError:
            return {
                "statusCode": 400,
                "headers": {"x-correlation-id": correlation_id},
                "body": json.dumps({"error": "Invalid user_id format"}),
            }

        # Initialize dependencies
        table_name = config.get_env("USERS_TABLE_NAME")
        if not table_name:
            raise ValueError("USERS_TABLE_NAME not configured")

        dynamodb = DynamoDBClient(table_name)

        # Execute use case
        use_case = GetUserUseCase(dynamodb)
        user = use_case.execute(user_id)

        if not user:
            return {
                "statusCode": 404,
                "headers": {"x-correlation-id": correlation_id},
                "body": json.dumps({"error": "User not found"}),
            }

        logger.info(f"User retrieved: {user.user_id}", extra=with_correlation_id(correlation_id))

        return {
            "statusCode": 200,
            "headers": {"x-correlation-id": correlation_id, "Content-Type": "application/json"},
            "body": json.dumps(user.to_dict()),
        }

    except Exception as e:
        logger.error(f"Unexpected error: {e}", exc_info=True, extra=with_correlation_id(correlation_id))
        return {
            "statusCode": 500,
            "headers": {"x-correlation-id": correlation_id},
            "body": json.dumps({"error": "Internal server error"}),
        }

