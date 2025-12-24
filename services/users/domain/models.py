"""
Domain models for users service.
"""

from dataclasses import dataclass
from datetime import datetime
from typing import Optional
from uuid import UUID, uuid4


@dataclass
class User:
    """
    User domain model.

    Attributes:
        user_id: Unique user identifier
        email: User email address
        name: User full name
        created_at: Creation timestamp
        updated_at: Last update timestamp
    """

    user_id: UUID
    email: str
    name: Optional[str] = None
    created_at: Optional[datetime] = None
    updated_at: Optional[datetime] = None

    @classmethod
    def create(cls, email: str, name: Optional[str] = None) -> "User":
        """
        Create a new user.

        Args:
            email: User email
            name: Optional user name

        Returns:
            New User instance
        """
        now = datetime.utcnow()
        return cls(
            user_id=uuid4(),
            email=email,
            name=name,
            created_at=now,
            updated_at=now,
        )

    def to_dict(self) -> dict:
        """
        Convert user to dictionary for storage.

        Returns:
            User as dictionary
        """
        return {
            "user_id": str(self.user_id),
            "email": self.email,
            "name": self.name,
            "created_at": self.created_at.isoformat() if self.created_at else None,
            "updated_at": self.updated_at.isoformat() if self.updated_at else None,
        }

    @classmethod
    def from_dict(cls, data: dict) -> "User":
        """
        Create user from dictionary.

        Args:
            data: User data dictionary

        Returns:
            User instance
        """
        return cls(
            user_id=UUID(data["user_id"]),
            email=data["email"],
            name=data.get("name"),
            created_at=datetime.fromisoformat(data["created_at"]) if data.get("created_at") else None,
            updated_at=datetime.fromisoformat(data["updated_at"]) if data.get("updated_at") else None,
        )

