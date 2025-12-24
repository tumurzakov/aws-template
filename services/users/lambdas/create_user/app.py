"""
Lambda function for creating a new user.
"""

import json
from typing import Any, Dict

from shared.python.aws.dynamodb import DynamoDBClient
from shared.python.aws.events import EventBridgeClient
from shared.python.common.config import config
from shared.python.common.log import get_logger, with_correlation_id
from shared.python.common.tracing import get_correlation_id

from domain.usecases import CreateUserUseCase

logger = get_logger(__name__)


def lambda_handler(event: Dict[str, Any], context: Any) -> Dict[str, Any]:
    """
    Lambda handler for creating a user.

    Algorithm steps:
    1. Extract correlation ID from event/context
    2. Parse request body (from API Gateway)
    3. Initialize dependencies (DynamoDB, EventBridge)
    4. Execute CreateUserUseCase
    5. Return success response with created user
    6. Handle errors and return appropriate status codes
    """
    correlation_id = get_correlation_id(event, context)
    logger.info("create_user invoked", extra=with_correlation_id(correlation_id))

    try:
        # Parse request body
        if isinstance(event.get("body"), str):
            body = json.loads(event["body"])
        else:
            body = event.get("body", {})

        email = body.get("email")
        name = body.get("name")

        if not email:
            return {
                "statusCode": 400,
                "headers": {"x-correlation-id": correlation_id},
                "body": json.dumps({"error": "email is required"}),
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
        use_case = CreateUserUseCase(dynamodb, eventbridge, email_index_name=email_index_name)
        user = use_case.execute(email=email, name=name)

        logger.info(f"User created: {user.user_id}", extra=with_correlation_id(correlation_id))

        return {
            "statusCode": 201,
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

