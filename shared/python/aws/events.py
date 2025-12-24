"""
EventBridge, SNS, and SQS utilities.
"""

import json
from typing import Any, Dict, Optional

import boto3
from botocore.exceptions import ClientError


class EventBridgeClient:
    """
    Wrapper for EventBridge operations.

    Algorithm steps:
    1. Initialize client with event bus name
    2. Provide put_event method with automatic detail serialization
    3. Handle errors and retries
    4. Support custom event sources and detail types
    """

    def __init__(self, bus_name: str = "default", region: Optional[str] = None):
        """
        Initialize EventBridge client.

        Args:
            bus_name: Name of the EventBridge bus
            region: AWS region (defaults to environment or us-east-1)
        """
        self.bus_name = bus_name
        self.events = boto3.client("events", region_name=region)

    def put_event(
        self,
        source: str,
        detail_type: str,
        detail: Dict[str, Any],
        resources: Optional[list[str]] = None,
    ) -> Dict[str, Any]:
        """
        Put event to EventBridge.

        Args:
            source: Event source (e.g., "users.service")
            detail_type: Detail type (e.g., "user.created")
            detail: Event detail dictionary
            resources: Optional list of resource ARNs

        Returns:
            Response from EventBridge
        """
        try:
            kwargs = {
                "EventBusName": self.bus_name,
                "Source": source,
                "DetailType": detail_type,
                "Detail": json.dumps(detail),
            }
            if resources:
                kwargs["Resources"] = resources

            return self.events.put_events(Entries=[kwargs])
        except ClientError as e:
            raise ValueError(f"Failed to put event to {self.bus_name}: {e}") from e


class SNSClient:
    """
    Wrapper for SNS operations.
    """

    def __init__(self, region: Optional[str] = None):
        """
        Initialize SNS client.

        Args:
            region: AWS region (defaults to environment or us-east-1)
        """
        self.sns = boto3.client("sns", region_name=region)

    def publish(self, topic_arn: str, message: Dict[str, Any], subject: Optional[str] = None) -> Dict[str, Any]:
        """
        Publish message to SNS topic.

        Args:
            topic_arn: SNS topic ARN
            message: Message dictionary (will be JSON serialized)
            subject: Optional message subject

        Returns:
            Response from SNS
        """
        try:
            kwargs = {"TopicArn": topic_arn, "Message": json.dumps(message)}
            if subject:
                kwargs["Subject"] = subject
            return self.sns.publish(**kwargs)
        except ClientError as e:
            raise ValueError(f"Failed to publish to {topic_arn}: {e}") from e


class SQSClient:
    """
    Wrapper for SQS operations.
    """

    def __init__(self, queue_url: str, region: Optional[str] = None):
        """
        Initialize SQS client.

        Args:
            queue_url: SQS queue URL
            region: AWS region (defaults to environment or us-east-1)
        """
        self.queue_url = queue_url
        self.sqs = boto3.client("sqs", region_name=region)

    def send_message(self, message: Dict[str, Any], delay_seconds: int = 0) -> Dict[str, Any]:
        """
        Send message to SQS queue.

        Args:
            message: Message dictionary (will be JSON serialized)
            delay_seconds: Optional delay in seconds

        Returns:
            Response from SQS
        """
        try:
            kwargs = {"QueueUrl": self.queue_url, "MessageBody": json.dumps(message)}
            if delay_seconds > 0:
                kwargs["DelaySeconds"] = delay_seconds
            return self.sqs.send_message(**kwargs)
        except ClientError as e:
            raise ValueError(f"Failed to send message to {self.queue_url}: {e}") from e

