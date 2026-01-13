# Using Pig with Docker

The Pig server can be accessed from Docker containers by binding to `0.0.0.0`.

## Server Configuration

**server-config.yaml:**
```yaml
# Bind to all interfaces to allow Docker access
host: "0.0.0.0"
port: 17654
storage_path: "./notes"
tokens:
  - "dev-token"
```

## Docker Network Access

When you run the server on your host machine, Docker containers can access it via the Docker bridge gateway:

- **Default Docker bridge IP:** `172.17.0.1`
- **Server URL from container:** `http://172.17.0.1:17654`

## Client Configuration in Docker

Inside your Docker container, configure the pig client:

**~/.config/pig-client.json:**
```json
{
  "token": "dev-token",
  "address": "http://172.17.0.1:17654"
}
```

## Testing from Docker

**1. Run server on host:**
```bash
# On host machine
cd /path/to/pig
python server.py
```

**2. Test from Docker container:**
```bash
# From inside a Docker container
curl -X POST http://172.17.0.1:17654/ \
  -H "Content-Type: application/json" \
  -H "Authorization: Bearer dev-token" \
  -d '{
    "type": "docker-test",
    "message": "Hello from Docker container"
  }'
```

**3. Verify note was created:**
```bash
# On host machine
ls -R notes/
cat notes/2024/*/docker-test__*.md
```

## Example: Using pig Client in Docker

**Dockerfile:**
```dockerfile
FROM alpine:latest

# Install dependencies
RUN apk add --no-cache curl

# Copy pig binary
COPY zig-out/bin/pig /usr/local/bin/pig
RUN chmod +x /usr/local/bin/pig

# Create config directory
RUN mkdir -p /root/.config

# Configure pig to use host server
RUN echo '{"token":"dev-token","address":"http://172.17.0.1:17654"}' \
    > /root/.config/pig-client.json

CMD ["/bin/sh"]
```

**Build and run:**
```bash
# Build Docker image
docker build -t pig-client .

# Run container and test
docker run -it pig-client pig debug --message "Test from Docker"
```

## Docker Compose Example

**docker-compose.yml:**
```yaml
version: '3.8'

services:
  app:
    image: your-app
    volumes:
      - ./zig-out/bin/pig:/usr/local/bin/pig:ro
      - ./pig-config.json:/root/.config/pig-client.json:ro
    environment:
      - PIG_SERVER=http://172.17.0.1:17654
```

**pig-config.json:**
```json
{
  "token": "dev-token",
  "address": "http://172.17.0.1:17654"
}
```

## Troubleshooting

### Cannot connect to 172.17.0.1

**Check Docker network:**
```bash
docker network inspect bridge | grep Gateway
```

**Try host.docker.internal (Docker Desktop):**
```json
{
  "address": "http://host.docker.internal:17654"
}
```

**Use custom bridge network:**
```bash
docker network create --driver bridge pig-network
docker run --network pig-network your-container
```

### Firewall blocking access

**Check if server is listening on all interfaces:**
```bash
netstat -tuln | grep 17654
# Should show: 0.0.0.0:17654 (not 127.0.0.1:17654)
```

**Allow port in firewall:**
```bash
# UFW
sudo ufw allow 17654/tcp

# iptables
sudo iptables -A INPUT -p tcp --dport 17654 -j ACCEPT
```

### Permission denied

If the server can't bind to 0.0.0.0:
- Check if another service is using port 17654
- Try running with sudo (not recommended for production)
- Choose a different port (> 1024 doesn't need root)

## Security Note

Binding to `0.0.0.0` makes the server accessible from all network interfaces. For production:

1. Use a reverse proxy (nginx/caddy) with HTTPS
2. Use strong authentication tokens
3. Consider firewall rules to restrict access
4. Use Docker networks instead of bridge mode when possible
