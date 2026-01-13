# Config File Migration

## Change Summary

The client configuration file has been renamed for clarity:

**Old:** `~/.config/ping.json`
**New:** `~/.config/pig-client.json` ✅

## Migration Steps

If you have an existing config file, simply rename it:

```bash
mv ~/.config/ping.json ~/.config/pig-client.json
```

## New Setup

Create `~/.config/pig-client.json`:

```bash
mkdir -p ~/.config

cat > ~/.config/pig-client.json << 'EOF'
{
  "token": "your-secret-token",
  "address": "https://pig.fie.rs"
}
EOF

chmod 600 ~/.config/pig-client.json
```

## File Format

The format is unchanged:

```json
{
  "token": "your-authentication-token",
  "address": "https://pig.fie.rs"
}
```

## Updated Binaries

The client binaries have been rebuilt to use the new config path:

- Linux: `zig-out/bin/pig`
- macOS: `zig-out/macos/bin/pig`

## All Documentation Updated

All references have been updated:
- ✅ README.md
- ✅ QUICKSTART.md
- ✅ SECURITY.md
- ✅ DOCKER.md
- ✅ CHANGES.md
- ✅ All test scripts

## Example Config

See `pig-client.example.json` for a template.
