# Pig

> Fast, minimal note-taking system with CLI client and Jupyter integration

Pig is a lightweight system for capturing timestamped notes that are stored as Obsidian-compatible markdown files. Notes are sent via a fast Zig CLI client or Jupyter magic to a Python REST API server.

## Quick Start

**Install the client:**
```bash
# Linux/macOS
cp bin/pig-x86_64 ~/.local/bin/pig  # or bin/pig-aarch64 for macOS ARM

# Windows
copy bin\pig-x86_64.exe C:\Users\YourName\bin\pig.exe
```

**Configure:**
```bash
mkdir -p ~/.config
cat > ~/.config/pig-client.json << 'EOF'
{
  "token": "your-secret-token",
  "address": "https://<YOUR-PIG_SERVER>"
}
EOF
chmod 600 ~/.config/pig-client.json
```

**Use:**
```bash
# Simple note
pig note --message "Meeting went well"

# With tags
pig todo --tags urgent,work --message "Fix deployment bug"

# From stdin
echo "Quick reminder" | pig note
```

## Jupyter Integration

Use Pig in Jupyter notebooks (JupyterLab, VS Code):

```bash
# Install from PyPI (recommended)
pip install pig-jupyter

# Or install from Test PyPI
pip install --index-url https://test.pypi.org/simple/ --extra-index-url https://pypi.org/simple/ pig-jupyter

# Or install locally
make install-jupyter
```

```python
# In your notebook
%load_ext pig_jupyter

%%pig experiment --tags ml,training --title Model Results
Training completed successfully!
Accuracy: 94.3%
Loss: 0.125
```

**Auto-tagging**: Notes are automatically tagged with `#jupyter`, `#hostname`, `#username`, plus any custom tags you add.

Works in JupyterLab, VS Code, and Classic Notebooks. See [example_notebook.ipynb](example_notebook.ipynb).

## Features

- ⚡ **Fast**: Zig client with <5ms startup time
- 📝 **Obsidian-compatible**: Stores notes as markdown with YAML frontmatter
- 🏷️ **Tagged**: Organize with tags rendered as hashtags
- 📓 **Jupyter magic**: `%%pig` cell magic for notebooks
- 🔒 **Secure**: Bearer token authentication
- 🌐 **Cross-platform**: Linux, macOS, Windows binaries

## API

**Endpoint:** `POST https://<YOUR-PIG-SERVER>` (or your server)

**Request:**
```json
{
  "type": "note",
  "message": "Your note content",
  "title": "Optional Title",
  "tags": "tag1,tag2",
  "host": "auto-filled",
  "username": "auto-filled",
  "pwd": "auto-filled"
}
```

**Headers:**
```
Authorization: Bearer <token>
Content-Type: application/json
```

## Server Setup

Run your own Pig server:

```bash
# Install dependencies
make install

# Configure server-config.yaml
cat > server-config.yaml << EOF
host: 0.0.0.0
port: 17654
storage_path: ./notes
tokens:
  - your-secret-token-here
EOF

# Run server
make server
```

Notes are stored as:
```
notes/
├── 2026/
│   └── 01_13/
│       ├── note__2026-01-13T10-30-45.md
│       └── experiment__2026-01-13T14-22-10.md
```

**Markdown format:**
```markdown
---
type: experiment
date: 2026-01-13T14:22:10
host: laptop
username: user
pwd: /home/user/project
tags: ml,training
title: Model Results
---

# Model Results

Training completed successfully!

#ml #training
```

## Building

**Client binaries:**
```bash
make client-all
# Creates: bin/pig-x86_64, bin/pig-aarch64, bin/pig-x86_64.exe
```

**From source:**
```bash
# Requires Zig 0.14.1
zig build -Doptimize=ReleaseFast
```

## Documentation

- [QUICKSTART.md](QUICKSTART.md) - Step-by-step setup guide
- [SECURITY.md](SECURITY.md) - Token generation and security best practices
- [DOCKER.md](DOCKER.md) - Docker container access configuration
- [pig_jupyter/README.md](pig_jupyter/README.md) - Jupyter extension documentation
- [example_notebook.ipynb](example_notebook.ipynb) - Jupyter usage examples

## Client Usage

```bash
# Basic
pig <type> [--message <msg>] [--title <title>] [--tags <tags>]

# Examples
pig note --message "Quick thought"
pig todo -m "Review PR" -t "Code Review" --tags urgent
pig debug --tags backend,api --message "Found race condition"

# Pipe input
echo "Meeting notes" | pig meeting --tags team
cat long-note.txt | pig note
echo '{"type":"note","message":"JSON input"}' | pig
```

## Requirements

**Client:** None (static binary)

**Server:**
- Python 3.8+
- FastAPI
- PyYAML
- uvicorn

**Jupyter:**
- Python 3.8+
- IPython 7.0+
- requests

## License

MIT

## Links

- **Issues**: https://github.com/mfiers/pig/issues
