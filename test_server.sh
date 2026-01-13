#!/bin/bash
# Test script for Pig server

echo "Testing Pig server..."
echo ""

# Test health endpoint
echo "1. Testing health endpoint:"
curl -s http://localhost:17654/health | python3 -m json.tool

echo ""
echo ""

# Test creating a note
echo "2. Creating a test note:"
curl -s -X POST http://localhost:17654/ \
  -H "Content-Type: application/json" \
  -H "Authorization: Bearer dev-token" \
  -d '{
    "type": "test",
    "title": "Test Note",
    "message": "This is a test message",
    "host": "localhost",
    "pwd": "/tmp"
  }' | python3 -m json.tool

echo ""
echo ""

# Test without authentication
echo "3. Testing without authentication (should fail):"
curl -s -X POST http://localhost:17654/ \
  -H "Content-Type: application/json" \
  -d '{
    "type": "test",
    "message": "This should fail"
  }' | python3 -m json.tool

echo ""
echo ""
echo "Done! Check ./notes/ for created files"
