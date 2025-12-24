"""
Lambda authorizer for API Gateway.

Validates API keys from Authorization header.
"""

import json
import os
from typing import Any, Dict

from shared.python.common.config import config
from shared.python.common.log import get_logger

logger = get_logger(__name__)


def lambda_handler(event: Dict[str, Any], context: Any) -> Dict[str, Any]:
    """
    Lambda authorizer handler for API Gateway.

    Algorithm steps:
    1. Extract Authorization header from event
    2. Validate API key format (Bearer <token> or <token>)
    3. Check API key against allowed keys (from SSM or env var)
    4. Return IAM policy if valid, deny if invalid

    Args:
        event: API Gateway authorizer event
        context: Lambda context

    Returns:
        IAM policy document for API Gateway
    """
    try:
        # Extract authorization token
        # For HTTP API (payload format 2.0), headers are lowercase
        # Also check identitySource array (for HTTP API)
        headers = event.get("headers") or {}
        identity_source = event.get("identitySource") or []
        
        # Try to get from headers first (lowercase for HTTP API)
        auth_header = (
            headers.get("authorization")
            or headers.get("Authorization")
            or (identity_source[0] if identity_source else None)
            or event.get("authorizationToken", "")
        )

        # Remove "Bearer " prefix if present
        if auth_header.startswith("Bearer "):
            api_key = auth_header[7:]
        else:
            api_key = auth_header

        if not api_key:
            logger.warning("Missing authorization token")
            return generate_response(False, {})

        # Get allowed API keys from SSM or environment variable
        allowed_keys = get_allowed_api_keys()

        # If no keys configured, allow all (for development)
        if not allowed_keys:
            logger.warning("No API keys configured, allowing request")
            return generate_response(True, {"api_key": "dev"})

        # Validate API key
        if api_key not in allowed_keys:
            logger.warning(f"Invalid API key: {api_key[:10]}...")
            return generate_response(False, {})

        logger.info("API key validated successfully")
        return generate_response(True, {"api_key": api_key})

    except Exception as e:
        logger.error(f"Authorizer error: {e}", exc_info=True)
        return generate_response(False, {})


def get_allowed_api_keys() -> list[str]:
    """
    Get list of allowed API keys from SSM or environment variable.

    Returns:
        List of allowed API keys
    """
    # Get project_name from environment variable
    project_name = config.get_env("PROJECT_NAME", "app")
    ssm_path = f"/app/{project_name}/api/keys"
    
    # Try SSM parameter first
    try:
        ssm_key = config.get_ssm_parameter(ssm_path, decrypt=True)
        # Keys can be comma-separated or JSON array
        if ssm_key.startswith("["):
            import json as json_lib
            return json_lib.loads(ssm_key)
        else:
            return [k.strip() for k in ssm_key.split(",") if k.strip()]
    except Exception:
        pass

    # Fallback to environment variable
    env_key = config.get_env("ALLOWED_API_KEYS", "")
    if env_key:
        if env_key.startswith("["):
            import json as json_lib
            return json_lib.loads(env_key)
        else:
            return [k.strip() for k in env_key.split(",") if k.strip()]

    # Default: allow empty (for development)
    logger.warning("No API keys configured, allowing all requests")
    return []


def generate_response(is_authorized: bool, context: Dict[str, Any]) -> Dict[str, Any]:
    """
    Generate authorizer response for HTTP API Gateway (payload format 2.0).

    Args:
        is_authorized: Whether the request is authorized
        context: Context to pass to Lambda function

    Returns:
        Authorizer response
    """
    return {
        "isAuthorized": is_authorized,
        "context": context,
    }

