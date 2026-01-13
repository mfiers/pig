# Changes Summary

## Server Updates

✅ **Added `username` field** - Now captures username in addition to host/pwd
✅ **Storage path configurable** - Already configurable via `storage_path` in `server-config.yaml`
✅ **uv integration** - All commands now use `uv` (Makefile, docs)
✅ **Updated frontmatter** - Includes username in markdown files
✅ **Docker support** - Binds to `0.0.0.0` by default for Docker container access

## Client Updates

✅ **HTTPS by default** - Config example now uses `https://pig.fie.rs`
✅ **Server address configurable** - Via `~/.config/pig-client.json`
✅ **Stdin support** - Accepts piped input:
  - Plain text → automatically goes to `message` field
  - Valid JSON → parsed and used directly
  - JSON can include `type` field

✅ **Auto-fill fields** - Automatically captures:
  - `hostname` - from system
  - `username` - from $USER env var
  - `pwd` - current working directory
  - `timestamp` - server-side generation

✅ **JSON field override** - Piped JSON can override auto-filled fields

## New Features

### Server
- Username tracking in all notes
- Full field capture in frontmatter
- Obsidian-compatible markdown output

### Client
- **Command-line mode:**
  ```bash
  pig debug --message "text"
  ```

- **Plain text pipe:**
  ```bash
  echo "text" | pig debug
  ```

- **JSON pipe:**
  ```bash
  echo '{"type":"note","message":"text"}' | pig
  ```

- **Multi-line pipe:**
  ```bash
  cat <<EOF | pig debug
  Multi-line
  note content
  EOF
  ```

## Configuration

### Server (`server-config.yaml`)
```yaml
host: "0.0.0.0"          # ← Binds to all interfaces (Docker support)
port: 17654
storage_path: "./notes"  # ← Configurable output folder
tokens:
  - "your-token"
```

**Server accessible from:**
- Localhost: `http://localhost:17654`
- Docker: `http://172.17.0.1:17654`
- LAN: `http://<your-ip>:17654`

### Client (`~/.config/pig-client.json`)
```json
{
  "token": "your-token",
  "address": "https://pig.fie.rs"  # ← Configurable server
}
```

## Example Note Output

```markdown
---
type: debug
date: 2024-01-12T11:40:23.123456
host: laptop
username: mf
pwd: /home/mf/project
title: My Note
---

# My Note

This is the note content.
```

## Usage Examples

```bash
# Traditional
pig debug --message "Test"

# Pipe plain text
echo "Quick note" | pig debug

# Pipe JSON with type
echo '{"type":"error","message":"Failed"}' | pig

# Pipe JSON without type (requires CLI arg)
echo '{"message":"Text","title":"Title"}' | pig note

# Override auto-filled fields
echo '{"type":"note","username":"other","message":"Test"}' | pig
```

## Development Tools

- `make install` - Install deps with uv
- `make server` - Run server with uv
- `make client` - Build Linux binary
- `make client-mac` - Build macOS binary
- `./test_server.sh` - Test server API
- `./test_client.sh` - Test client stdin
