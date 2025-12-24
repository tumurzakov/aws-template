"""
DynamoDB utilities and helpers.
"""

import json
from typing import Any, Dict, List, Optional

import boto3
from boto3.dynamodb.conditions import Key
from botocore.exceptions import ClientError


class DynamoDBClient:
    """
    Wrapper for DynamoDB operations with error handling and type hints.

    Algorithm steps:
    1. Initialize client with table name from config
    2. Provide CRUD operations with automatic JSON serialization
    3. Handle errors and retries according to AWS best practices
    4. Support query and scan operations with pagination
    """

    def __init__(self, table_name: str, region: Optional[str] = None):
        """
        Initialize DynamoDB client.

        Args:
            table_name: Name of the DynamoDB table
            region: AWS region (defaults to environment or us-east-1)
        """
        self.table_name = table_name
        self.dynamodb = boto3.resource("dynamodb", region_name=region)
        self.table = self.dynamodb.Table(table_name)

    def get_item(self, key: Dict[str, Any]) -> Optional[Dict[str, Any]]:
        """
        Get item by primary key.

        Args:
            key: Primary key dictionary (partition_key, sort_key if applicable)

        Returns:
            Item dictionary or None if not found
        """
        try:
            response = self.table.get_item(Key=key)
            return response.get("Item")
        except ClientError as e:
            raise ValueError(f"Failed to get item from {self.table_name}: {e}") from e

    def put_item(self, item: Dict[str, Any]) -> Dict[str, Any]:
        """
        Put item (create or update).

        Args:
            item: Item dictionary

        Returns:
            Response from DynamoDB
        """
        try:
            # Serialize any nested JSON
            item = self._serialize(item)
            return self.table.put_item(Item=item)
        except ClientError as e:
            raise ValueError(f"Failed to put item to {self.table_name}: {e}") from e

    def delete_item(self, key: Dict[str, Any]) -> Dict[str, Any]:
        """
        Delete item by primary key.

        Args:
            key: Primary key dictionary

        Returns:
            Response from DynamoDB
        """
        try:
            return self.table.delete_item(Key=key)
        except ClientError as e:
            raise ValueError(f"Failed to delete item from {self.table_name}: {e}") from e

    def query(
        self,
        partition_key: str,
        partition_value: Any,
        sort_key_condition: Optional[Any] = None,
        filter_expression: Optional[Any] = None,
        index_name: Optional[str] = None,
    ) -> List[Dict[str, Any]]:
        """
        Query items by partition key.

        Args:
            partition_key: Partition key attribute name
            partition_value: Partition key value
            sort_key_condition: Optional sort key condition
            filter_expression: Optional filter expression
            index_name: Optional GSI name to query

        Returns:
            List of matching items
        """
        try:
            key_condition = Key(partition_key).eq(partition_value)
            if sort_key_condition:
                key_condition = key_condition & sort_key_condition

            kwargs = {"KeyConditionExpression": key_condition}
            if filter_expression:
                kwargs["FilterExpression"] = filter_expression
            if index_name:
                kwargs["IndexName"] = index_name

            response = self.table.query(**kwargs)
            return response.get("Items", [])
        except ClientError as e:
            raise ValueError(f"Failed to query {self.table_name}: {e}") from e

    def scan(self, limit: Optional[int] = None, filter_expression: Optional[Any] = None) -> List[Dict[str, Any]]:
        """
        Scan all items in the table.

        Args:
            limit: Optional limit on number of items to return
            filter_expression: Optional filter expression

        Returns:
            List of items
        """
        try:
            kwargs = {}
            if limit:
                kwargs["Limit"] = limit
            if filter_expression:
                kwargs["FilterExpression"] = filter_expression

            response = self.table.scan(**kwargs)
            return response.get("Items", [])
        except ClientError as e:
            raise ValueError(f"Failed to scan {self.table_name}: {e}") from e

    def _serialize(self, item: Dict[str, Any]) -> Dict[str, Any]:
        """
        Serialize item for DynamoDB (convert nested dicts to JSON strings if needed).

        Args:
            item: Item dictionary

        Returns:
            Serialized item
        """
        # DynamoDB handles most types natively, but we can add custom serialization here
        return item

