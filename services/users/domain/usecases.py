"""
Use cases for users service.
"""

from datetime import datetime
from typing import Optional
from uuid import UUID

from shared.python.aws.dynamodb import DynamoDBClient
from shared.python.aws.events import EventBridgeClient
from shared.python.common.log import get_logger

from .models import User

logger = get_logger(__name__)


class CreateUserUseCase:
    """
    Use case for creating a new user.

    Algorithm steps:
    1. Validate input (email format, required fields)
    2. Check if user with email already exists
    3. Create user domain model
    4. Save user to DynamoDB
    5. Publish user.created event to EventBridge
    6. Return created user
    """

    def __init__(self, dynamodb: DynamoDBClient, eventbridge: EventBridgeClient, email_index_name: str = "email-index"):
        """
        Initialize use case.

        Args:
            dynamodb: DynamoDB client for user storage
            eventbridge: EventBridge client for event publishing
            email_index_name: Name of the email GSI index
        """
        self.dynamodb = dynamodb
        self.eventbridge = eventbridge
        self.email_index_name = email_index_name

    def execute(self, email: str, name: Optional[str] = None) -> User:
        """
        Execute use case.

        Args:
            email: User email
            name: Optional user name

        Returns:
            Created user

        Raises:
            ValueError: If user already exists or validation fails
        """
        # Validate email
        if not email or "@" not in email:
            raise ValueError("Invalid email address")

        # Check if user exists by email (using GSI)
        existing_users = self.dynamodb.query(
            partition_key="email",
            partition_value=email,
            index_name=self.email_index_name
        )
        if existing_users:
            raise ValueError(f"User with email {email} already exists")

        # Create user
        user = User.create(email=email, name=name)

        # Save to DynamoDB
        self.dynamodb.put_item(user.to_dict())

        # Publish event
        try:
            self.eventbridge.put_event(
                source="users.service",
                detail_type="user.created",
                detail={
                    "user_id": str(user.user_id),
                    "email": user.email,
                    "created_at": user.created_at.isoformat() if user.created_at else None,
                },
            )
            logger.info(f"Published user.created event for user {user.user_id}")
        except Exception as e:
            logger.error(f"Failed to publish event: {e}", exc_info=True)
            # Don't fail the use case if event publishing fails

        return user


class GetUserUseCase:
    """
    Use case for getting a user by ID.

    Algorithm steps:
    1. Validate user_id format
    2. Query DynamoDB by user_id
    3. Return user if found, None otherwise
    """

    def __init__(self, dynamodb: DynamoDBClient):
        """
        Initialize use case.

        Args:
            dynamodb: DynamoDB client
        """
        self.dynamodb = dynamodb

    def execute(self, user_id: UUID) -> Optional[User]:
        """
        Execute use case.

        Args:
            user_id: User ID

        Returns:
            User if found, None otherwise
        """
        item = self.dynamodb.get_item({"user_id": str(user_id)})
        if not item:
            return None
        return User.from_dict(item)


class UpdateUserUseCase:
    """
    Use case for updating a user.

    Algorithm steps:
    1. Validate user_id and input data
    2. Get existing user from DynamoDB
    3. Update user fields (name, email if provided)
    4. Save updated user to DynamoDB
    5. Publish user.updated event to EventBridge
    6. Return updated user
    """

    def __init__(self, dynamodb: DynamoDBClient, eventbridge: EventBridgeClient):
        """
        Initialize use case.

        Args:
            dynamodb: DynamoDB client
            eventbridge: EventBridge client for event publishing
        """
        self.dynamodb = dynamodb
        self.eventbridge = eventbridge

    def execute(
        self, user_id: UUID, name: Optional[str] = None, email: Optional[str] = None
    ) -> User:
        """
        Execute use case.

        Args:
            user_id: User ID to update
            name: Optional new name
            email: Optional new email

        Returns:
            Updated user

        Raises:
            ValueError: If user not found or validation fails
        """
        # Get existing user
        item = self.dynamodb.get_item({"user_id": str(user_id)})
        if not item:
            raise ValueError(f"User with id {user_id} not found")

        user = User.from_dict(item)

        # Update fields
        if name is not None:
            user.name = name
        if email is not None:
            if "@" not in email:
                raise ValueError("Invalid email address")
            # Check if email is already taken by another user
            # Check if email is already taken by another user (using GSI)
            existing_users = self.dynamodb.query(
                partition_key="email",
                partition_value=email,
                index_name=self.email_index_name
            )
            existing = next((u for u in existing_users if str(u.get("user_id")) != str(user_id)), None)
            if existing and existing.get("user_id") != str(user_id):
                raise ValueError(f"Email {email} is already taken")
            user.email = email

        user.updated_at = datetime.utcnow()

        # Save to DynamoDB
        self.dynamodb.put_item(user.to_dict())

        # Publish event
        try:
            self.eventbridge.put_event(
                source="users.service",
                detail_type="user.updated",
                detail={
                    "user_id": str(user.user_id),
                    "email": user.email,
                    "updated_at": user.updated_at.isoformat() if user.updated_at else None,
                },
            )
            logger.info(f"Published user.updated event for user {user.user_id}")
        except Exception as e:
            logger.error(f"Failed to publish event: {e}", exc_info=True)

        return user


class DeleteUserUseCase:
    """
    Use case for deleting a user.

    Algorithm steps:
    1. Validate user_id
    2. Check if user exists
    3. Delete user from DynamoDB
    4. Publish user.deleted event to EventBridge
    5. Return success status
    """

    def __init__(self, dynamodb: DynamoDBClient, eventbridge: EventBridgeClient):
        """
        Initialize use case.

        Args:
            dynamodb: DynamoDB client
            eventbridge: EventBridge client for event publishing
        """
        self.dynamodb = dynamodb
        self.eventbridge = eventbridge

    def execute(self, user_id: UUID) -> bool:
        """
        Execute use case.

        Args:
            user_id: User ID to delete

        Returns:
            True if deleted, False if not found

        Raises:
            ValueError: If validation fails
        """
        # Check if user exists
        item = self.dynamodb.get_item({"user_id": str(user_id)})
        if not item:
            return False

        user = User.from_dict(item)

        # Delete from DynamoDB
        self.dynamodb.delete_item({"user_id": str(user_id)})

        # Publish event
        try:
            self.eventbridge.put_event(
                source="users.service",
                detail_type="user.deleted",
                detail={
                    "user_id": str(user.user_id),
                    "email": user.email,
                    "deleted_at": datetime.utcnow().isoformat(),
                },
            )
            logger.info(f"Published user.deleted event for user {user.user_id}")
        except Exception as e:
            logger.error(f"Failed to publish event: {e}", exc_info=True)

        return True


class ListUsersUseCase:
    """
    Use case for listing users.

    Algorithm steps:
    1. Query DynamoDB for all users (scan or query with pagination)
    2. Convert items to User domain models
    3. Return list of users
    """

    def __init__(self, dynamodb: DynamoDBClient):
        """
        Initialize use case.

        Args:
            dynamodb: DynamoDB client
        """
        self.dynamodb = dynamodb

    def execute(self, limit: int = 100) -> list[User]:
        """
        Execute use case.

        Args:
            limit: Maximum number of users to return

        Returns:
            List of users
        """
        # Note: For production, use pagination with LastEvaluatedKey
        # This is a simple scan implementation
        items = self.dynamodb.scan(limit=limit)
        return [User.from_dict(item) for item in items]

