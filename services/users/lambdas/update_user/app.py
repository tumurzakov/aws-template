"""
Lambda function for updating a user.
"""

import json
from typing import Any, Dict
from uuid import UUID

from shared.python.aws.dynamodb import DynamoDBClient
from shared.python.aws.events import EventBridgeClient
from shared.python.common.config import config
from shared.python.common.log import get_logger, with_correlation_id
from shared.python.common.tracing import get_correlation_id

from domain.usecases import UpdateUserUseCase

logger = get_logger(__name__)


def lambda_handler(event: Dict[str, Any], context: Any) -> Dict[str, Any]:
    """
    Lambda handler for updating a user.

    Algorithm steps:
    1. Extract correlation ID from event/context
    2. Extract user_id from path parameters
    3. Parse request body for update fields
    4. Initialize dependencies (DynamoDB, EventBridge)
    5. Execute UpdateUserUseCase
    6. Return updated user
    7. Handle errors and return appropriate status codes
    """
    correlation_id = get_correlation_id(event, context)
    logger.info("update_user invoked", extra=with_correlation_id(correlation_id))

    try:
        # Extract user_id from path parameters
        path_params = event.get("pathParameters") or {}
        user_id_str = path_params.get("user_id")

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

        # Parse request body
        if isinstance(event.get("body"), str):
            body = json.loads(event["body"])
        else:
            body = event.get("body", {})

        name = body.get("name")
        email = body.get("email")

        if not name and not email:
            return {
                "statusCode": 400,
                "headers": {"x-correlation-id": correlation_id},
                "body": json.dumps({"error": "At least one field (name or email) is required"}),
            }

        # Initialize dependencies
        table_name = config.get_env("USERS_TABLE_NAME")
        if not table_name:
            raise ValueError("USERS_TABLE_NAME not configured")

        bus_name = config.get_env("EVENT_BUS_NAME", "default")
        email_index_name = config.get_env("EMAIL_INDEX_NAME", "email-index")
        dynamodb = DynamoDBClient(table_name)
        eventbridge = EventBridgeClient(bus_name)

        # Execute use case
        use_case = UpdateUserUseCase(dynamodb, eventbridge, email_index_name=email_index_name)
        user = use_case.execute(user_id=user_id, name=name, email=email)

        logger.info(f"User updated: {user.user_id}", extra=with_correlation_id(correlation_id))

        return {
            "statusCode": 200,
            "headers": {"x-correlation-id": correlation_id, "Content-Type": "application/json"},
            "body": json.dumps(user.to_dict()),
        }

    except ValueError as e:
        logger.warning(f"Validation error: {e}", extra=with_correlation_id(correlation_id))
        return {
            "statusCode": 400,
            "headers": {"x-correlation-id": correlation_id},
            "body": json.dumps({"error": str(e)}),
        }

    except Exception as e:
        logger.error(f"Unexpected error: {e}", exc_info=True, extra=with_correlation_id(correlation_id))
        return {
            "statusCode": 500,
            "headers": {"x-correlation-id": correlation_id},
            "body": json.dumps({"error": "Internal server error"}),
        }

