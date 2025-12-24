"""
Structured logging utilities for Lambda functions.

Provides consistent logging format with correlation IDs and context.
"""

import json
import logging
import os
from typing import Any, Dict, Optional

# Configure root logger
logger = logging.getLogger()
logger.setLevel(logging.INFO if os.getenv("LOG_LEVEL", "INFO") == "INFO" else logging.DEBUG)


def get_logger(name: Optional[str] = None) -> logging.Logger:
    """
    Get a logger instance with structured formatting.

    Args:
        name: Logger name (defaults to root logger)

    Returns:
        Configured logger instance
    """
    return logging.getLogger(name)


def log_event(logger_instance: logging.Logger, event: Dict[str, Any], level: int = logging.INFO) -> None:
    """
    Log an event in structured JSON format.

    Args:
        logger_instance: Logger to use
        event: Event dictionary to log
        level: Logging level (default: INFO)
    """
    logger_instance.log(level, json.dumps(event, default=str))


def with_correlation_id(correlation_id: str) -> Dict[str, Any]:
    """
    Create a context dictionary with correlation ID for structured logging.

    Args:
        correlation_id: Correlation ID for request tracing

    Returns:
        Context dictionary
    """
    return {"correlation_id": correlation_id}

