"""IPython magic for Pig note-taking system"""

import json
import os
import socket
from datetime import datetime
from pathlib import Path
from typing import Optional

import requests
from IPython.core.magic import Magics, cell_magic, magics_class
from IPython.display import display, Markdown


def get_config_path() -> Path:
    """Get the pig client config path"""
    home = Path.home()
    return home / ".config" / "pig-client.json"


def load_config() -> dict:
    """Load pig client configuration"""
    config_path = get_config_path()

    if not config_path.exists():
        raise FileNotFoundError(
            f"Config file not found at {config_path}\n"
            f"Create it with:\n"
            f'  {{"token": "your-token", "address": "https://pig.fie.rs"}}'
        )

    with open(config_path, "r") as f:
        return json.load(f)


def get_hostname() -> str:
    """Get the system hostname"""
    try:
        return socket.gethostname()
    except Exception:
        return "unknown"


def get_username() -> str:
    """Get the current username"""
    return os.environ.get("USER") or os.environ.get("USERNAME") or "unknown"


def get_pwd() -> str:
    """Get the current working directory"""
    try:
        return str(Path.cwd())
    except Exception:
        return "unknown"


def get_notebook_path() -> Optional[str]:
    """Get the current Jupyter notebook path if available

    This tries multiple methods to detect the notebook path.
    If unable to detect automatically, users can set it manually:
        __notebook_path__ = "/path/to/notebook.ipynb"
    """
    try:
        from IPython import get_ipython
        ipython = get_ipython()

        if ipython is None:
            return None

        # Method 1: Check if user manually set it
        if hasattr(ipython, 'user_ns') and '__notebook_path__' in ipython.user_ns:
            return ipython.user_ns['__notebook_path__']

        # Method 2: Try ipykernel (works in JupyterLab and Notebook)
        try:
            import ipykernel
            connection_file = Path(ipykernel.get_connection_file())
            # Connection file is in the notebook's directory for some setups
            return str(connection_file.parent)
        except Exception:
            pass

        # Method 3: Check __file__ if available (VS Code)
        if hasattr(ipython, '__file__'):
            return ipython.__file__

    except Exception:
        pass

    return None


def parse_args(line: str) -> tuple[str, dict]:
    """Parse the magic line into type and arguments

    Example: "jupyter --tags tag1,tag2 --title My Title"
    Returns: ("jupyter", {"tags": "tag1,tag2", "title": "My Title"})
    """
    parts = line.strip().split()

    if not parts:
        raise ValueError("Usage: %%pig <type> [--tags <tags>] [--title <title>]")

    ping_type = parts[0]
    args = {}

    i = 1
    while i < len(parts):
        if parts[i].startswith("--"):
            flag = parts[i][2:]  # Remove --
            if i + 1 < len(parts) and not parts[i + 1].startswith("--"):
                args[flag] = parts[i + 1]
                i += 2
            else:
                i += 1
        else:
            i += 1

    return ping_type, args


@magics_class
class PigMagic(Magics):
    """IPython magic for Pig note-taking"""

    @cell_magic
    def pig(self, line: str, cell: str):
        """Send a note to the Pig server

        Usage:
            %%pig <type> [--tags <tags>] [--title <title>]
            message content here

        Example:
            %%pig jupyter --tags experiment,ml --title "Training Results"
            The model achieved 95% accuracy after 10 epochs.
        """
        try:
            # Parse arguments
            ping_type, args = parse_args(line)

            # Load configuration
            config = load_config()
            token = config["token"]
            address = config["address"]

            # Get system info
            hostname = get_hostname()
            username = get_username()
            pwd = get_pwd()

            # Build request payload
            payload = {
                "type": ping_type,
                "message": cell.strip(),
                "host": hostname,
                "username": username,
                "pwd": pwd,
                "date": datetime.now().isoformat(),
            }

            # Build tags: always include jupyter, hostname, username

            auto_tags = ["jupyter", hostname, username]

            # Add notebook path if available
            notebook_path = get_notebook_path()
            if notebook_path:
                auto_tags.append(f"notebook:{Path(notebook_path).stem}")
                payload["notebook"] = notebook_path

            # Combine with user-provided tags
            existing_tags = args.get("tags", "")
            all_tags = auto_tags + ([existing_tags] if existing_tags else [])
            args["tags"] = ",".join(all_tags)

            # Add optional fields
            if "tags" in args:
                payload["tags"] = args["tags"]
            if "title" in args:
                payload["title"] = args["title"]

            # Make HTTP request
            response = requests.post(
                address,
                json=payload,
                headers={
                    "Authorization": f"Bearer {token}",
                    "Content-Type": "application/json",
                },
                timeout=10,
            )

            # Handle response
            if response.status_code in (200, 201):
                result = response.json()
                display(Markdown(
                    f"✅ **Pig note created**\n\n"
                    f"- **Type:** {ping_type}\n"
                    f"- **File:** `{result['file_path']}`\n"
                    f"- **Timestamp:** {result['timestamp']}"
                ))
            else:
                display(Markdown(
                    f"❌ **Error:** {response.status_code}\n\n"
                    f"```\n{response.text}\n```"
                ))

        except FileNotFoundError as e:
            display(Markdown(f"❌ **Config Error**\n\n{str(e)}"))
        except ValueError as e:
            display(Markdown(f"❌ **Usage Error**\n\n{str(e)}"))
        except requests.exceptions.RequestException as e:
            display(Markdown(f"❌ **Network Error**\n\n{str(e)}"))
        except Exception as e:
            display(Markdown(f"❌ **Unexpected Error**\n\n{str(e)}"))


def load_ipython_extension(ipython):
    """Load the extension in IPython"""
    ipython.register_magics(PigMagic)
