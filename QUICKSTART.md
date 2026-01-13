# Pig - Quick Start Guide

## Server Setup

### 1. Install Dependencies

**Using uv (recommended):**
```bash
uv pip install -r requirements.txt
```

**Or using pip:**
```bash
pip install -r requirements.txt
```

### 2. Configure

Edit `server-config.yaml`:
```yaml
# Use 0.0.0.0 to accept connections from all interfaces (Docker, localhost, LAN)
host: "0.0.0.0"
port: 17654
storage_path: "./notes"

# Authentication tokens - add as many as needed
tokens:
  - "dev-token"              # For development
  - "your-secret-token"      # Generate with: openssl rand -hex 32
```

**Security Note:** Replace "dev-token" with a secure random token for production!
```bash
# Generate a secure token
openssl rand -hex 32
```

**Note:** Using `0.0.0.0` allows access from:
- Localhost: `http://localhost:17654`
- Docker: `http://172.17.0.1:17654`
- LAN: `http://<your-ip>:17654`

### 3. Run Server

```bash
# Using uv
uv run python server.py

# Or directly
python server.py

# Or with make
make server
```

Server starts at: `http://localhost:17654`

### 4. Test Server

In another terminal:
```bash
./test_server.sh
```

Or manually:
```bash
curl -X POST http://localhost:17654/ \
  -H "Content-Type: application/json" \
  -H "Authorization: Bearer dev-token" \
  -d '{
    "type": "debug",
    "title": "First Note",
    "message": "Hello from Pig!"
  }'
```

## Client Setup

### 1. Install Binary

```bash
# Linux
zig build -Doptimize=ReleaseFast --prefix ~/.local

# macOS - copy pre-built binary
cp zig-out/macos/bin/pig ~/.local/bin/
```

### 2. Configure

Create `~/.config/pig-client.json`:

**For localhost:**
```json
{
  "token": "dev-token",
  "address": "http://localhost:17654"
}
```

**For Docker containers:**
```json
{
  "token": "dev-token",
  "address": "http://172.17.0.1:17654"
}
```

### 3. Test Client

**Command-line usage:**
```bash
pig debug --message "Testing pig client"
pig note --title "My Note" --message "This is my first note"
```

**Piping input:**
```bash
# Plain text
echo "Quick note" | pig debug

# JSON input
echo '{"type":"note","title":"Test","message":"Hello"}' | pig

# Multi-line
cat <<EOF | pig debug
This is a longer note
with multiple lines
EOF
```

### 4. Check Notes

```bash
ls -R notes/
cat notes/2024/01_12/debug__*.md
```

## API Documentation

Once server is running, visit:
- Swagger UI: http://localhost:17654/docs
- ReDoc: http://localhost:17654/redoc

## File Structure

Notes are saved as:
```
notes/
└── 2024/
    └── 01_12/
        ├── debug__2024-01-12T10-30-45.md
        ├── note__2024-01-12T10-31-20.md
        └── error__2024-01-12T10-32-15.md
```

Each file contains Obsidian-compatible frontmatter:
```markdown
---
type: debug
date: 2024-01-12T10:30:45.123456
host: laptop
pwd: /home/user/project
title: My Note
---

# My Note

This is the note content.
```

## Production Deployment

### With systemd

1. Create `/etc/systemd/system/pig.service`
2. Enable and start: `sudo systemctl enable --now pig`

### With reverse proxy (nginx)

```nginx
server {
    listen 443 ssl http2;
    server_name pig.fie.rs;

    ssl_certificate /path/to/cert.pem;
    ssl_certificate_key /path/to/key.pem;

    location / {
        proxy_pass http://127.0.0.1:17654;
        proxy_set_header Host $host;
        proxy_set_header X-Real-IP $remote_addr;
        proxy_set_header X-Forwarded-For $proxy_add_x_forwarded_for;
        proxy_set_header X-Forwarded-Proto $scheme;
    }
}
```

## Troubleshooting

### Server won't start

- Check Python version: `python3 --version` (need 3.8+)
- Verify dependencies: `pip list | grep -E "fastapi|uvicorn|pydantic|pyyaml"`
- Check port availability: `netstat -tuln | grep 17654`

### Client connection fails

- Verify server is running: `curl http://localhost:17654/health`
- Check token in `~/.config/pig-client.json` matches `server-config.yaml`
- Verify firewall allows port 17654

### Notes not saving

- Check storage path exists and is writable
- View server logs for errors
- Verify disk space: `df -h`
