"""
S3 utilities and helpers.
"""

from typing import BinaryIO, Optional

import boto3
from botocore.exceptions import ClientError


class S3Client:
    """
    Wrapper for S3 operations with error handling.

    Algorithm steps:
    1. Initialize client with bucket name
    2. Provide get/put/delete operations
    3. Handle errors and retries
    4. Support streaming for large files
    """

    def __init__(self, bucket_name: str, region: Optional[str] = None):
        """
        Initialize S3 client.

        Args:
            bucket_name: Name of the S3 bucket
            region: AWS region (defaults to environment or us-east-1)
        """
        self.bucket_name = bucket_name
        self.s3 = boto3.client("s3", region_name=region)

    def get_object(self, key: str) -> bytes:
        """
        Get object from S3.

        Args:
            key: Object key

        Returns:
            Object content as bytes

        Raises:
            ValueError: If object not found or access denied
        """
        try:
            response = self.s3.get_object(Bucket=self.bucket_name, Key=key)
            return response["Body"].read()
        except ClientError as e:
            raise ValueError(f"Failed to get object s3://{self.bucket_name}/{key}: {e}") from e

    def put_object(self, key: str, body: bytes | BinaryIO, content_type: Optional[str] = None) -> dict:
        """
        Put object to S3.

        Args:
            key: Object key
            body: Object content (bytes or file-like object)
            content_type: Optional content type

        Returns:
            Response from S3
        """
        try:
            kwargs = {"Bucket": self.bucket_name, "Key": key, "Body": body}
            if content_type:
                kwargs["ContentType"] = content_type
            return self.s3.put_object(**kwargs)
        except ClientError as e:
            raise ValueError(f"Failed to put object to s3://{self.bucket_name}/{key}: {e}") from e

    def delete_object(self, key: str) -> dict:
        """
        Delete object from S3.

        Args:
            key: Object key

        Returns:
            Response from S3
        """
        try:
            return self.s3.delete_object(Bucket=self.bucket_name, Key=key)
        except ClientError as e:
            raise ValueError(f"Failed to delete object s3://{self.bucket_name}/{key}: {e}") from e

