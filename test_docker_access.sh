#!/bin/bash
# Test script to verify Pig server is accessible from Docker

echo "Testing Pig Server Docker Access"
echo "================================="
echo ""

# Check if server is running
echo "1. Checking if server is accessible from localhost..."
if curl -s http://localhost:17654/ > /dev/null 2>&1; then
    echo "   ✓ Server is running on localhost:17654"
else
    echo "   ✗ Server is NOT accessible on localhost:17654"
    echo "   Start the server with: python server.py"
    exit 1
fi

echo ""

# Check if listening on all interfaces
echo "2. Checking server bind address..."
BIND_CHECK=$(netstat -tuln 2>/dev/null | grep ":17654" || ss -tuln 2>/dev/null | grep ":17654")
if echo "$BIND_CHECK" | grep -q "0.0.0.0:17654"; then
    echo "   ✓ Server is bound to 0.0.0.0 (accessible from Docker)"
elif echo "$BIND_CHECK" | grep -q "127.0.0.1:17654"; then
    echo "   ✗ Server is bound to 127.0.0.1 (NOT accessible from Docker)"
    echo "   Update server-config.yaml: host: \"0.0.0.0\""
    exit 1
else
    echo "   ? Could not determine bind address"
fi

echo ""

# Test from Docker if available
if command -v docker > /dev/null 2>&1; then
    echo "3. Testing access from Docker container..."

    docker run --rm alpine:latest sh -c '
        apk add --no-cache curl > /dev/null 2>&1
        curl -s -X POST http://172.17.0.1:17654/ \
          -H "Content-Type: application/json" \
          -H "Authorization: Bearer dev-token" \
          -d "{\"type\":\"docker-test\",\"message\":\"Test from Docker\"}"
    ' > /dev/null 2>&1

    if [ $? -eq 0 ]; then
        echo "   ✓ Server is accessible from Docker container"
        echo "   Check notes/ directory for the test note"
    else
        echo "   ✗ Could not access server from Docker"
        echo "   Possible issues:"
        echo "     - Firewall blocking port 17654"
        echo "     - Server not bound to 0.0.0.0"
        echo "     - Docker network issue"
    fi
else
    echo "3. Docker not found, skipping container test"
fi

echo ""
echo "Done!"
echo ""
echo "Docker client config should be:"
echo '{"token": "dev-token", "address": "http://172.17.0.1:17654"}'
