#!/bin/bash
# Test script for Pig authentication

echo "Pig Authentication Test"
echo "======================="
echo ""

SERVER="http://localhost:17654"

echo "Testing authentication..."
echo ""

# Test 1: No token
echo "1. Request WITHOUT token (should fail):"
RESPONSE=$(curl -s -X POST "$SERVER/" \
  -H "Content-Type: application/json" \
  -d '{"type":"test","message":"No token"}')

if echo "$RESPONSE" | grep -q "authenticated"; then
    echo "   ✓ Correctly rejected (401)"
else
    echo "   ✗ Unexpected response: $RESPONSE"
fi
echo ""

# Test 2: Invalid token
echo "2. Request with INVALID token (should fail):"
RESPONSE=$(curl -s -X POST "$SERVER/" \
  -H "Content-Type: application/json" \
  -H "Authorization: Bearer invalid-token-xyz" \
  -d '{"type":"test","message":"Invalid token"}')

if echo "$RESPONSE" | grep -q "Invalid"; then
    echo "   ✓ Correctly rejected (401)"
else
    echo "   ✗ Unexpected response: $RESPONSE"
fi
echo ""

# Test 3: Valid token
echo "3. Request with VALID token (should succeed):"
RESPONSE=$(curl -s -X POST "$SERVER/" \
  -H "Content-Type: application/json" \
  -H "Authorization: Bearer dev-token" \
  -d '{"type":"auth-test","message":"Valid token"}')

if echo "$RESPONSE" | grep -q "success"; then
    echo "   ✓ Accepted (200)"
    echo "   Response: $RESPONSE"
else
    echo "   ✗ Failed: $RESPONSE"
fi
echo ""

# Test 4: Check server config
echo "4. Checking server configuration:"
if [ -f "server-config.yaml" ]; then
    echo "   Configured tokens:"
    grep -A 5 "tokens:" server-config.yaml | grep "  -" | sed 's/^/   /'
else
    echo "   ✗ server-config.yaml not found"
fi
echo ""

# Test 5: Check client config
echo "5. Checking client configuration:"
if [ -f ~/.config/pig-client.json ]; then
    echo "   Client token: $(cat ~/.config/pig-client.json | grep token | cut -d'"' -f4)"
    echo "   Server address: $(cat ~/.config/pig-client.json | grep address | cut -d'"' -f4)"
else
    echo "   ✗ ~/.config/pig-client.json not found"
    echo "   Create it with:"
    echo '   {"token": "dev-token", "address": "http://localhost:17654"}'
fi
echo ""

echo "Done!"
echo ""
echo "For more information, see SECURITY.md"
