#!/usr/bin/env python3
"""
Package Lambda function for deployment.

Creates a zip file with Lambda code and dependencies.
"""

import argparse
import os
import shutil
import subprocess
import sys
import tempfile
import zipfile
from pathlib import Path


def create_zip(source_dir: Path, output_path: Path, exclude_patterns: list[str] = None) -> None:
    """
    Create zip file from source directory.

    Algorithm steps:
    1. Create temporary directory for staging
    2. Copy source files excluding patterns
    3. Install dependencies to staging directory
    4. Create zip archive from staging directory
    5. Clean up temporary directory

    Args:
        source_dir: Source directory path
        output_path: Output zip file path
        exclude_patterns: Patterns to exclude (default: common exclusions)
    """
    if exclude_patterns is None:
        exclude_patterns = [
            "__pycache__",
            "*.pyc",
            ".pytest_cache",
            "tests",
            "*.pyc",
            ".git",
            ".gitignore",
            "*.md",
            ".terraform",
        ]

    with tempfile.TemporaryDirectory() as temp_dir:
        staging_dir = Path(temp_dir) / "lambda"
        staging_dir.mkdir()

        # Copy source files
        for item in source_dir.iterdir():
            if any(item.match(pattern) for pattern in exclude_patterns):
                continue

            dest = staging_dir / item.name
            if item.is_dir():
                shutil.copytree(item, dest, ignore=shutil.ignore_patterns(*exclude_patterns))
            else:
                shutil.copy2(item, dest)

        # Install dependencies if requirements.txt exists
        requirements_file = source_dir / "requirements.txt"
        if requirements_file.exists():
            print(f"Installing dependencies from {requirements_file}")
            subprocess.run(
                [
                    sys.executable,
                    "-m",
                    "pip",
                    "install",
                    "-r",
                    str(requirements_file),
                    "-t",
                    str(staging_dir),
                    "--no-deps",  # Don't install dependencies of dependencies
                ],
                check=True,
            )

        # Create zip file
        print(f"Creating zip file: {output_path}")
        with zipfile.ZipFile(output_path, "w", zipfile.ZIP_DEFLATED) as zipf:
            for root, dirs, files in os.walk(staging_dir):
                for file in files:
                    file_path = Path(root) / file
                    arcname = file_path.relative_to(staging_dir)
                    zipf.write(file_path, arcname)

        print(f"Created {output_path} ({output_path.stat().st_size / 1024:.1f} KB)")


def main():
    """Main entry point."""
    parser = argparse.ArgumentParser(description="Package Lambda function")
    parser.add_argument("source_dir", type=Path, help="Source directory path")
    parser.add_argument("-o", "--output", type=Path, help="Output zip file path")
    parser.add_argument(
        "-e",
        "--exclude",
        action="append",
        help="Pattern to exclude (can be used multiple times)",
    )

    args = parser.parse_args()

    source_dir = args.source_dir.resolve()
    if not source_dir.exists():
        print(f"Error: Source directory does not exist: {source_dir}", file=sys.stderr)
        sys.exit(1)

    if args.output:
        output_path = args.output.resolve()
    else:
        output_path = source_dir.parent / f"{source_dir.name}.zip"

    exclude_patterns = args.exclude or []

    create_zip(source_dir, output_path, exclude_patterns)


if __name__ == "__main__":
    main()

