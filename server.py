#!/usr/bin/env python3
"""
Pig Server - A lightweight note-taking API
Stores notes as Obsidian-compatible markdown files
"""

import os
from datetime import datetime
from pathlib import Path
from typing import Optional

import yaml
from fastapi import FastAPI, HTTPException, Security, status
from fastapi.security import HTTPAuthorizationCredentials, HTTPBearer
from pydantic import BaseModel, Field


# Configuration
class Config:
    def __init__(self, config_path: str = "server-config.yaml"):
        if os.path.exists(config_path):
            with open(config_path, "r") as f:
                config = yaml.safe_load(f)
        else:
            config = {}

        self.port = config.get("port", 17654)
        self.host = config.get("host", "0.0.0.0")
        self.storage_path = Path(config.get("storage_path", "./notes"))
        self.tokens = set(config.get("tokens", ["dev-token"]))

        # Ensure storage directory exists
        self.storage_path.mkdir(parents=True, exist_ok=True)


config = Config()

# FastAPI app
app = FastAPI(
    title="Pig API",
    description="Lightweight note-taking API with Obsidian-compatible storage",
    version="1.0.0",
)

security = HTTPBearer()


# Models
class PingRequest(BaseModel):
    type: str = Field(..., description="Category/type of the note (required)")
    date: Optional[str] = Field(None, description="ISO 8601 timestamp (defaults to now)")
    host: Optional[str] = Field(None, description="Originating hostname")
    username: Optional[str] = Field(None, description="Username")
    pwd: Optional[str] = Field(None, description="Working directory")
    message: Optional[str] = Field(None, description="Note content")
    title: Optional[str] = Field(None, description="Note title")
    tags: Optional[str] = Field(None, description="Comma-separated tags")
    notebook: Optional[str] = Field(None, description="Jupyter notebook path")


class PingResponse(BaseModel):
    success: bool
    file_path: str
    timestamp: str


# Authentication
def verify_token(credentials: HTTPAuthorizationCredentials = Security(security)) -> str:
    """Verify bearer token authentication"""
    token = credentials.credentials
    if token not in config.tokens:
        raise HTTPException(
            status_code=status.HTTP_401_UNAUTHORIZED,
            detail="Invalid authentication token",
            headers={"WWW-Authenticate": "Bearer"},
        )
    return token


# Utilities
def sanitize_filename(text: str) -> str:
    """Sanitize text for use in filenames"""
    # Replace problematic characters
    for char in ['/', '\\', ':', '*', '?', '"', '<', '>', '|', '\n', '\r']:
        text = text.replace(char, '-')
    return text.strip()


def format_timestamp_for_filename(dt: datetime) -> str:
    """Format timestamp for filename: 2024-01-12T10-30-45"""
    return dt.strftime("%Y-%m-%dT%H-%M-%S")


def create_markdown_file(ping: PingRequest, timestamp: datetime) -> Path:
    """Create markdown file with Obsidian-style frontmatter"""

    # Determine file path: [year]/[month]_[day]/[type]__[timestamp].md
    year = timestamp.strftime("%Y")
    month_day = timestamp.strftime("%m_%d")
    filename_ts = format_timestamp_for_filename(timestamp)
    safe_type = sanitize_filename(ping.type)

    filename = f"{safe_type}__{filename_ts}.md"

    dir_path = config.storage_path / year / month_day
    dir_path.mkdir(parents=True, exist_ok=True)

    file_path = dir_path / filename

    # Build frontmatter
    frontmatter = {
        "type": ping.type,
        "date": timestamp.isoformat(),
    }

    if ping.host:
        frontmatter["host"] = ping.host

    if ping.username:
        frontmatter["username"] = ping.username

    if ping.pwd:
        frontmatter["pwd"] = ping.pwd

    if ping.title:
        frontmatter["title"] = ping.title

    if ping.tags:
        frontmatter["tags"] = ping.tags

    if ping.notebook:
        frontmatter["notebook"] = ping.notebook

    # Build markdown content
    content_parts = []

    # Frontmatter
    content_parts.append("---")
    for key, value in frontmatter.items():
        # Escape special YAML characters in values
        if isinstance(value, str) and any(c in value for c in [':', '#', '[', ']', '{', '}']):
            value = f'"{value}"'
        content_parts.append(f"{key}: {value}")
    content_parts.append("---")
    content_parts.append("")

    # Title as header if present
    if ping.title:
        content_parts.append(f"# {ping.title}")
        content_parts.append("")

    # Message content if present
    if ping.message:
        content_parts.append(ping.message)
        content_parts.append("")

    # Tags as hashtags at the end
    if ping.tags:
        tags_list = [tag.strip() for tag in ping.tags.split(',') if tag.strip()]
        if tags_list:
            hashtags = ' '.join(f'#{tag}' for tag in tags_list)
            content_parts.append(hashtags)
            content_parts.append("")

    # Write file
    with open(file_path, "w", encoding="utf-8") as f:
        f.write("\n".join(content_parts))

    return file_path


# Routes
@app.get("/")
async def root():
    """Health check endpoint"""
    return {
        "status": "running",
    }


@app.post("/", response_model=PingResponse)
async def create_ping(
    ping: PingRequest,
    _token: str = Security(verify_token),
):
    """
    Create a new ping/note

    Stores the note as an Obsidian-compatible markdown file with frontmatter.
    """
    try:
        # Parse or generate timestamp
        if ping.date:
            try:
                timestamp = datetime.fromisoformat(ping.date.replace('Z', '+00:00'))
            except ValueError:
                raise HTTPException(
                    status_code=status.HTTP_400_BAD_REQUEST,
                    detail="Invalid date format. Use ISO 8601 format.",
                )
        else:
            timestamp = datetime.now()

        # Create markdown file
        file_path = create_markdown_file(ping, timestamp)

        # Get relative path for response
        relative_path = file_path.relative_to(config.storage_path)

        return PingResponse(
            success=True,
            file_path=str(relative_path),
            timestamp=timestamp.isoformat(),
        )

    except Exception as e:
        raise HTTPException(
            status_code=status.HTTP_500_INTERNAL_SERVER_ERROR,
            detail=f"Failed to create note: {str(e)}",
        )


@app.get("/health")
async def health_check():
    """Detailed health check"""
    return {
        "status": "healthy",
        "storage_path": str(config.storage_path),
        "storage_writable": os.access(config.storage_path, os.W_OK),
    }


if __name__ == "__main__":
    import uvicorn

    print(f"Starting Pig server on {config.host}:{config.port}")
    print(f"Storage path: {config.storage_path}")
    print(f"Configured tokens: {len(config.tokens)}")

    uvicorn.run(
        app,
        host=config.host,
        port=config.port,
        log_level="info",
    )
