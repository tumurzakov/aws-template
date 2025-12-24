"""
Distributed tracing utilities for AWS Lambda.

Provides correlation IDs and trace context propagation.
"""

import os
import uuid
from typing import Any, Dict, Optional


def get_correlation_id(event: Optional[Dict] = None, context: Optional[Any] = None) -> str:
    """
    Extract or generate correlation ID from event or context.

    Algorithm steps:
    1. Check for correlation_id in event headers/attributes
    2. Check for X-Amzn-Trace-Id in event (X-Ray)
    3. Check for requestId in Lambda context
    4. Generate new UUID if none found

    Args:
        event: Lambda event dictionary
        context: Lambda context object

    Returns:
        Correlation ID string
    """
    # Try to get from event headers (API Gateway)
    if event:
        headers = event.get("headers") or {}
        correlation_id = (
            headers.get("x-correlation-id")
            or headers.get("X-Correlation-ID")
            or event.get("correlation_id")
        )
        if correlation_id:
            return correlation_id

        # Try X-Ray trace ID
        trace_id = event.get("_xray_trace_id") or headers.get("X-Amzn-Trace-Id")
        if trace_id:
            return trace_id.split("=")[-1] if "=" in trace_id else trace_id

    # Try Lambda context request ID
    if context and hasattr(context, "aws_request_id"):
        return context.aws_request_id

    # Generate new correlation ID
    return str(uuid.uuid4())


def add_trace_context(headers: Dict[str, str], correlation_id: str) -> Dict[str, str]:
    """
    Add tracing context to headers for downstream services.

    Args:
        headers: Existing headers dictionary
        correlation_id: Correlation ID to add

    Returns:
        Headers dictionary with trace context
    """
    headers = headers.copy()
    headers["x-correlation-id"] = correlation_id
    return headers

