#!/bin/bash
# Test script for Pig client stdin functionality

echo "Pig Client - Stdin Tests"
echo "========================"
echo ""

# Note: These are just syntax tests - won't actually send without proper config
echo "1. Testing plain text input:"
echo "This is a test message" | ./zig-out/bin/pig debug --help 2>&1 | head -5 || true

echo ""
echo "2. Testing JSON input:"
echo '{"type":"note","title":"Test","message":"Hello"}' | ./zig-out/bin/pig --help 2>&1 | head -5 || true

echo ""
echo "3. Testing multi-line input:"
cat <<EOF | ./zig-out/bin/pig debug --help 2>&1 | head -5 || true
This is a multi-line
test message for
the pig client
EOF

echo ""
echo "To use properly, create ~/.config/pig-client.json with:"
echo '{"token": "your-token", "address": "https://pig.fie.rs"}'
