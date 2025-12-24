"""
Configuration management for Lambda functions.

Reads configuration from environment variables, SSM Parameter Store, and Secrets Manager.
"""

import os
from typing import Any, Optional

import boto3
from botocore.exceptions import ClientError


class Config:
    """
    Configuration manager that reads from env vars, SSM, and Secrets Manager.

    Algorithm steps:
    1. Initialize with default values from environment variables
    2. Optionally fetch values from SSM Parameter Store (if parameter name provided)
    3. Optionally fetch secrets from Secrets Manager (if secret ARN provided)
    4. Cache values to avoid repeated AWS API calls
    """

    def __init__(self):
        self._ssm = boto3.client("ssm")
        self._secrets = boto3.client("secretsmanager")
        self._cache: dict[str, Any] = {}

    def get_env(self, key: str, default: Optional[str] = None) -> Optional[str]:
        """
        Get value from environment variable.

        Args:
            key: Environment variable name
            default: Default value if not found

        Returns:
            Environment variable value or default
        """
        return os.getenv(key, default)

    def get_ssm_parameter(self, parameter_name: str, decrypt: bool = True) -> str:
        """
        Get parameter value from SSM Parameter Store.

        Args:
            parameter_name: SSM parameter name
            decrypt: Whether to decrypt SecureString parameters

        Returns:
            Parameter value

        Raises:
            ClientError: If parameter not found or access denied
        """
        if parameter_name in self._cache:
            return self._cache[parameter_name]

        try:
            response = self._ssm.get_parameter(Name=parameter_name, WithDecryption=decrypt)
            value = response["Parameter"]["Value"]
            self._cache[parameter_name] = value
            return value
        except ClientError as e:
            raise ValueError(f"Failed to get SSM parameter {parameter_name}: {e}") from e

    def get_secret(self, secret_arn: str) -> dict[str, Any]:
        """
        Get secret from Secrets Manager.

        Args:
            secret_arn: ARN of the secret

        Returns:
            Secret value (parsed as JSON if possible, otherwise string)

        Raises:
            ClientError: If secret not found or access denied
        """
        if secret_arn in self._cache:
            return self._cache[secret_arn]

        try:
            response = self._secrets.get_secret_value(SecretId=secret_arn)
            secret_string = response["SecretString"]

            # Try to parse as JSON
            try:
                import json

                value = json.loads(secret_string)
            except json.JSONDecodeError:
                value = secret_string

            self._cache[secret_arn] = value
            return value
        except ClientError as e:
            raise ValueError(f"Failed to get secret {secret_arn}: {e}") from e

    def get_database_url(self) -> str:
        """
        Get database connection URL from Secrets Manager.

        Returns:
            Database connection string

        Raises:
            ValueError: If DB_SECRET_ARN not configured
        """
        secret_arn = self.get_env("DB_SECRET_ARN")
        if not secret_arn:
            raise ValueError("DB_SECRET_ARN environment variable not set")

        secret = self.get_secret(secret_arn)
        if isinstance(secret, dict):
            # Construct DSN from secret dict
            return (
                f"postgresql://{secret['username']}:{secret['password']}"
                f"@{secret['host']}:{secret.get('port', 5432)}/{secret['dbname']}"
            )
        return str(secret)


# Global config instance
config = Config()

