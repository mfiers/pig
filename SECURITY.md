# Pig Security Guide

## Overview

Pig uses **Bearer Token Authentication** to secure the API. All requests must include a valid token.

## How It Works

1. **Server** maintains a list of valid tokens in `server-config.yaml`
2. **Client** stores its token in `~/.config/pig-client.json`
3. **Request** sends token in HTTP `Authorization` header
4. **Server** validates token and accepts/rejects the request

```
Client                    Server
------                    ------
  |                         |
  | POST / + Bearer token   |
  |------------------------>|
  |                         |
  |      Token valid?       |
  |                         |-- Check tokens list
  |                         |
  |     200 OK / 401        |
  |<------------------------|
```

## Server Configuration

### Define Tokens

Edit `server-config.yaml`:

```yaml
host: "0.0.0.0"
port: 17654
storage_path: "./notes"

# List of valid authentication tokens
tokens:
  - "dev-token"                    # Development token
  - "production-secret-xyz123"     # Production token
  - "alice-personal-token"         # User-specific token
  - "ci-cd-automation-token"       # CI/CD pipeline token
```

**Important:**
- Each token is a string
- Add as many tokens as you need
- Each token can be used by different users/systems
- Keep tokens secret (don't commit to git!)

### Generate Secure Tokens

**Using OpenSSL:**
```bash
openssl rand -hex 32
# Output: 4f3d8e9a2b1c5d6e7f8a9b0c1d2e3f4a5b6c7d8e9f0a1b2c3d4e5f6a7b8c9d0
```

**Using Python:**
```bash
python3 -c "import secrets; print(secrets.token_hex(32))"
```

**Using uuidgen:**
```bash
uuidgen
# Output: 550e8400-e29b-41d4-a716-446655440000
```

### Example Production Config

```yaml
host: "0.0.0.0"
port: 17654
storage_path: "/var/lib/pig/notes"

tokens:
  # Web application token
  - "web-app-prod-8f7e6d5c4b3a2918"

  # Mobile app token
  - "mobile-app-a1b2c3d4e5f6g7h8"

  # CI/CD pipeline
  - "github-actions-xyz789abc"

  # Personal development
  - "dev-local-quicktest"
```

## Client Configuration

### Set Client Token

The client reads its token from `~/.config/pig-client.json`:

```json
{
  "token": "dev-token",
  "address": "https://pig.fie.rs"
}
```

**Steps:**

1. **Create config directory:**
   ```bash
   mkdir -p ~/.config
   ```

2. **Create config file:**
   ```bash
   cat > ~/.config/pig-client.json << 'EOF'
   {
     "token": "your-secret-token-here",
     "address": "https://pig.fie.rs"
   }
   EOF
   ```

3. **Secure the file (recommended):**
   ```bash
   chmod 600 ~/.config/pig-client.json
   ```

### Multiple Environments

Use different tokens for different environments:

**Development:**
```bash
# ~/.config/pig-client.json
{
  "token": "dev-token",
  "address": "http://localhost:17654"
}
```

**Production:**
```bash
# ~/.config/ping-prod.json
{
  "token": "production-secret-xyz123",
  "address": "https://pig.fie.rs"
}
```

Then use different configs:
```bash
# Use default (dev)
pig debug --message "Test"

# Use production (custom location)
PIG_CONFIG=~/.config/ping-prod.json pig debug --message "Production note"
```

**Note:** Custom config path not yet implemented - currently only reads from `~/.config/pig-client.json`

## API Usage

### With curl

```bash
curl -X POST https://pig.fie.rs/ \
  -H "Content-Type: application/json" \
  -H "Authorization: Bearer your-token-here" \
  -d '{
    "type": "note",
    "message": "Hello from curl"
  }'
```

### With pig client

The client automatically adds the Authorization header:

```bash
pig debug --message "Test"
```

Equivalent to:
```bash
curl -X POST https://pig.fie.rs/ \
  -H "Content-Type: application/json" \
  -H "Authorization: Bearer dev-token" \
  -d '{"type":"debug","message":"Test","host":"...","username":"...","pwd":"..."}'
```

## Error Responses

### 401 Unauthorized

**Missing token:**
```bash
curl -X POST http://localhost:17654/
```

Response:
```json
{
  "detail": "Not authenticated"
}
```

**Invalid token:**
```bash
curl -X POST http://localhost:17654/ \
  -H "Authorization: Bearer invalid-token"
```

Response:
```json
{
  "detail": "Invalid authentication token"
}
```

**Valid token:**
```bash
curl -X POST http://localhost:17654/ \
  -H "Authorization: Bearer dev-token" \
  -H "Content-Type: application/json" \
  -d '{"type":"test","message":"OK"}'
```

Response:
```json
{
  "success": true,
  "file_path": "2024/01_12/test__2024-01-12T12-30-45.md",
  "timestamp": "2024-01-12T12:30:45.123456"
}
```

## Security Best Practices

### Token Management

✅ **DO:**
- Generate long, random tokens (32+ characters)
- Use different tokens for different users/systems
- Store tokens securely (not in code/git)
- Rotate tokens periodically
- Use HTTPS in production
- Set restrictive file permissions: `chmod 600 ~/.config/pig-client.json`

❌ **DON'T:**
- Use simple/guessable tokens like "password123"
- Share tokens between users
- Commit tokens to git repositories
- Use HTTP in production (man-in-the-middle attacks)
- Leave default "dev-token" in production

### Production Checklist

- [ ] Generate secure random tokens
- [ ] Remove default "dev-token" from server config
- [ ] Use HTTPS (via reverse proxy)
- [ ] Restrict server bind address if not needed: `host: "127.0.0.1"`
- [ ] Set file permissions on config files: `chmod 600`
- [ ] Use firewall rules to restrict access
- [ ] Monitor for failed authentication attempts
- [ ] Rotate tokens periodically

### Token Storage

**Server tokens:**
```bash
# Store in server-config.yaml
# Protect file permissions
chmod 600 server-config.yaml
```

**Client tokens:**
```bash
# Store in ~/.config/pig-client.json
chmod 600 ~/.config/pig-client.json
```

**Environment variables (alternative):**
```bash
# Export token (client not yet implemented)
export PIG_TOKEN="your-token-here"
pig debug --message "Test"
```

## Revoking Access

To revoke a token:

1. **Remove from server config:**
   ```yaml
   tokens:
     - "still-valid-token"
     # - "revoked-token"  # ← Removed or commented out
   ```

2. **Restart server:**
   ```bash
   # If using systemd
   sudo systemctl restart pig

   # If running directly
   # Ctrl+C and restart: python server.py
   ```

3. **Token is immediately invalid** - any requests with it will return 401

## Multi-User Setup

### Scenario: Team with 3 developers

**server-config.yaml:**
```yaml
tokens:
  - "alice-dev-token-a1b2c3"
  - "bob-dev-token-d4e5f6"
  - "charlie-dev-token-g7h8i9"
```

**Alice's config:**
```json
{
  "token": "alice-dev-token-a1b2c3",
  "address": "https://pig.fie.rs"
}
```

**Bob's config:**
```json
{
  "token": "bob-dev-token-d4e5f6",
  "address": "https://pig.fie.rs"
}
```

Each developer can use pig independently with their own token.

## Troubleshooting

### "Invalid authentication token"

**Check client config:**
```bash
cat ~/.config/pig-client.json
```

**Check server config:**
```bash
cat server-config.yaml | grep -A 10 "tokens:"
```

**Verify token matches:**
- Client token must be in server's token list
- No extra spaces/quotes
- Case-sensitive match

### "Not authenticated"

**Verify config file exists:**
```bash
ls -la ~/.config/pig-client.json
```

**Check file permissions:**
```bash
chmod 644 ~/.config/pig-client.json  # Make readable
cat ~/.config/pig-client.json         # Verify content
```

### Testing tokens

```bash
# Test with curl
TOKEN="your-token-here"
curl -X POST http://localhost:17654/ \
  -H "Authorization: Bearer $TOKEN" \
  -H "Content-Type: application/json" \
  -d '{"type":"test","message":"Token test"}'
```

## Future Enhancements

Potential security improvements (not yet implemented):

- [ ] Environment variable token support
- [ ] Token expiration/TTL
- [ ] API key + secret (two-factor)
- [ ] Rate limiting per token
- [ ] Audit log of token usage
- [ ] Token scopes/permissions
- [ ] OAuth2/JWT support

## Summary

**Quick Setup:**

1. **Server:** Add token to `server-config.yaml`
   ```yaml
   tokens:
     - "your-secret-token"
   ```

2. **Client:** Add same token to `~/.config/pig-client.json`
   ```json
   {
     "token": "your-secret-token",
     "address": "https://pig.fie.rs"
   }
   ```

3. **Test:**
   ```bash
   pig debug --message "Security test"
   ```

Done! 🔒
