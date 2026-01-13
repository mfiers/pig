const std = @import("std");
const json = std.json;
const http = std.http;
const mem = std.mem;

const Config = struct {
    token: []const u8,
    address: []const u8,
};

const PingData = struct {
    type: []const u8,
    date: ?[]const u8 = null,
    host: ?[]const u8 = null,
    username: ?[]const u8 = null,
    pwd: ?[]const u8 = null,
    message: ?[]const u8 = null,
    title: ?[]const u8 = null,
    tags: ?[]const u8 = null,
};

fn readConfig(allocator: mem.Allocator) !Config {
    // Get home directory (cross-platform)
    const home = std.process.getEnvVarOwned(allocator, "HOME") catch |err| blk: {
        if (err == error.EnvironmentVariableNotFound) {
            break :blk std.process.getEnvVarOwned(allocator, "USERPROFILE") catch return error.NoHomeDir;
        }
        return err;
    };
    defer allocator.free(home);

    const config_path = try std.fs.path.join(allocator, &[_][]const u8{ home, ".config", "pig-client.json" });
    defer allocator.free(config_path);

    const file = try std.fs.cwd().openFile(config_path, .{});
    defer file.close();

    const content = try file.readToEndAlloc(allocator, 1024 * 1024);
    defer allocator.free(content);

    const parsed = try json.parseFromSlice(Config, allocator, content, .{});
    defer parsed.deinit();

    return Config{
        .token = try allocator.dupe(u8, parsed.value.token),
        .address = try allocator.dupe(u8, parsed.value.address),
    };
}

fn getHostname(allocator: mem.Allocator) ![]u8 {
    const builtin = @import("builtin");
    if (builtin.os.tag == .windows) {
        // Windows: use COMPUTERNAME environment variable
        const hostname = std.process.getEnvVarOwned(allocator, "COMPUTERNAME") catch |err| {
            if (err == error.EnvironmentVariableNotFound) {
                return allocator.dupe(u8, "unknown");
            }
            return err;
        };
        return hostname;
    } else {
        // Unix-like: use gethostname
        var buf: [std.posix.HOST_NAME_MAX]u8 = undefined;
        const hostname = try std.posix.gethostname(&buf);
        return try allocator.dupe(u8, hostname);
    }
}

fn getUsername(allocator: mem.Allocator) ![]u8 {
    const username = std.process.getEnvVarOwned(allocator, "USER") catch |err| blk: {
        if (err == error.EnvironmentVariableNotFound) {
            break :blk std.process.getEnvVarOwned(allocator, "USERNAME") catch return error.NoUsername;
        }
        return err;
    };
    return username;
}

fn getCwd(allocator: mem.Allocator) ![]u8 {
    return try std.fs.cwd().realpathAlloc(allocator, ".");
}

fn isJsonValid(input: []const u8, allocator: mem.Allocator) bool {
    const parsed = json.parseFromSlice(json.Value, allocator, input, .{}) catch return false;
    parsed.deinit();
    return true;
}

fn readStdin(allocator: mem.Allocator) !?[]u8 {
    const stdin = std.io.getStdIn();
    const builtin = @import("builtin");

    if (builtin.os.tag == .windows) {
        // On Windows, just try to read - if nothing available, returns empty
        const content = stdin.readToEndAlloc(allocator, 1024 * 1024) catch return null;

        if (content.len == 0) {
            allocator.free(content);
            return null;
        }

        return content;
    } else {
        // Unix-like: Check if stdin has data (not a TTY or has data)
        const stat = std.posix.fstat(stdin.handle) catch return null;

        // If it's a character device (TTY), no piped input
        if (std.posix.S.ISCHR(stat.mode)) {
            return null;
        }

        // Read from stdin
        const content = stdin.readToEndAlloc(allocator, 1024 * 1024) catch return null;

        if (content.len == 0) {
            allocator.free(content);
            return null;
        }

        return content;
    }
}

pub fn main() !void {
    var gpa = std.heap.GeneralPurposeAllocator(.{}){};
    defer _ = gpa.deinit();
    const allocator = gpa.allocator();

    const args = try std.process.argsAlloc(allocator);
    defer std.process.argsFree(allocator, args);

    // Read config
    const config = readConfig(allocator) catch |err| {
        std.debug.print("Error reading config: {}\n", .{err});
        std.debug.print("Create ~/.config/pig-client.json with token and address fields\n", .{});
        return err;
    };
    defer {
        allocator.free(config.token);
        allocator.free(config.address);
    }

    // Auto-fill hostname, username, pwd
    const hostname = try getHostname(allocator);
    defer allocator.free(hostname);

    const username = try getUsername(allocator);
    defer allocator.free(username);

    const pwd = try getCwd(allocator);
    defer allocator.free(pwd);

    // Check for stdin input
    const stdin_content = try readStdin(allocator);
    defer if (stdin_content) |content| allocator.free(content);

    var ping_type: ?[]const u8 = null;
    var message: ?[]const u8 = null;
    var title: ?[]const u8 = null;
    var tags: ?[]const u8 = null;
    var provided_host: ?[]const u8 = null;
    var provided_username: ?[]const u8 = null;
    var provided_pwd: ?[]const u8 = null;
    var provided_date: ?[]const u8 = null;
    var provided_tags: ?[]const u8 = null;

    // If stdin has content, process it
    if (stdin_content) |content| {
        const trimmed = mem.trim(u8, content, &std.ascii.whitespace);

        if (isJsonValid(trimmed, allocator)) {
            // Parse as JSON
            const parsed = try json.parseFromSlice(json.Value, allocator, trimmed, .{});
            defer parsed.deinit();

            if (parsed.value != .object) {
                std.debug.print("Error: JSON input must be an object\n", .{});
                return error.InvalidJson;
            }

            const obj = parsed.value.object;

            // Extract fields from JSON
            if (obj.get("type")) |t| {
                if (t == .string) {
                    ping_type = try allocator.dupe(u8, t.string);
                }
            }
            if (obj.get("message")) |m| {
                if (m == .string) {
                    message = try allocator.dupe(u8, m.string);
                }
            }
            if (obj.get("title")) |t| {
                if (t == .string) {
                    title = try allocator.dupe(u8, t.string);
                }
            }
            if (obj.get("host")) |h| {
                if (h == .string) {
                    provided_host = try allocator.dupe(u8, h.string);
                }
            }
            if (obj.get("username")) |u| {
                if (u == .string) {
                    provided_username = try allocator.dupe(u8, u.string);
                }
            }
            if (obj.get("pwd")) |p| {
                if (p == .string) {
                    provided_pwd = try allocator.dupe(u8, p.string);
                }
            }
            if (obj.get("date")) |d| {
                if (d == .string) {
                    provided_date = try allocator.dupe(u8, d.string);
                }
            }
            if (obj.get("tags")) |t| {
                if (t == .string) {
                    provided_tags = try allocator.dupe(u8, t.string);
                }
            }
        } else {
            // Not valid JSON, use as message
            message = try allocator.dupe(u8, trimmed);
        }
    }

    // Parse command-line arguments (override stdin)
    if (args.len >= 2 and !mem.eql(u8, args[1], "--help") and !mem.eql(u8, args[1], "-h")) {
        ping_type = args[1];
    }

    var i: usize = 2;
    while (i < args.len) : (i += 1) {
        if (mem.eql(u8, args[i], "--message") or mem.eql(u8, args[i], "-m")) {
            i += 1;
            if (i < args.len) message = args[i];
        } else if (mem.eql(u8, args[i], "--title") or mem.eql(u8, args[i], "-t")) {
            i += 1;
            if (i < args.len) title = args[i];
        } else if (mem.eql(u8, args[i], "--tags")) {
            i += 1;
            if (i < args.len) tags = args[i];
        }
    }

    // Type is required
    if (ping_type == null) {
        std.debug.print("Usage: pig <type> [--message <msg>] [--title <title>] [--tags <tags>]\n", .{});
        std.debug.print("   or: echo 'message' | pig <type>\n", .{});
        std.debug.print("   or: echo '{{\"type\":\"note\",\"message\":\"text\",\"tags\":\"tag1,tag2\"}}' | pig\n", .{});
        return;
    }

    // Build JSON manually
    var json_parts = std.ArrayList([]const u8).init(allocator);
    defer json_parts.deinit();

    try json_parts.append("{\"type\":\"");
    try json_parts.append(ping_type.?);
    try json_parts.append("\"");

    // Host (use provided or auto-filled)
    try json_parts.append(",\"host\":\"");
    try json_parts.append(provided_host orelse hostname);
    try json_parts.append("\"");

    // Username (use provided or auto-filled)
    try json_parts.append(",\"username\":\"");
    try json_parts.append(provided_username orelse username);
    try json_parts.append("\"");

    // Pwd (use provided or auto-filled)
    try json_parts.append(",\"pwd\":\"");
    try json_parts.append(provided_pwd orelse pwd);
    try json_parts.append("\"");

    // Optional date
    if (provided_date) |date| {
        try json_parts.append(",\"date\":\"");
        try json_parts.append(date);
        try json_parts.append("\"");
    }

    // Optional message
    if (message) |msg| {
        try json_parts.append(",\"message\":\"");
        // Escape JSON special characters in message
        for (msg) |c| {
            switch (c) {
                '"' => try json_parts.append("\\\""),
                '\\' => try json_parts.append("\\\\"),
                '\n' => try json_parts.append("\\n"),
                '\r' => try json_parts.append("\\r"),
                '\t' => try json_parts.append("\\t"),
                else => {
                    const char_str = &[_]u8{c};
                    try json_parts.append(try allocator.dupe(u8, char_str));
                },
            }
        }
        try json_parts.append("\"");
    }

    // Optional title
    if (title) |ttl| {
        try json_parts.append(",\"title\":\"");
        try json_parts.append(ttl);
        try json_parts.append("\"");
    }

    // Optional tags (use provided or command-line)
    const final_tags = provided_tags orelse tags;
    if (final_tags) |tgs| {
        try json_parts.append(",\"tags\":\"");
        try json_parts.append(tgs);
        try json_parts.append("\"");
    }

    try json_parts.append("}");

    const json_body = try mem.concat(allocator, u8, json_parts.items);
    defer allocator.free(json_body);

    // Parse server URL
    const uri = try std.Uri.parse(config.address);

    // Create HTTP client
    var client = http.Client{ .allocator = allocator };
    defer client.deinit();

    // Prepare authorization header
    const auth_header = try std.fmt.allocPrint(allocator, "Bearer {s}", .{config.token});
    defer allocator.free(auth_header);

    // Prepare request
    var header_buffer: [4096]u8 = undefined;
    var request = try client.open(.POST, uri, .{
        .server_header_buffer = &header_buffer,
        .extra_headers = &[_]http.Header{
            .{ .name = "Authorization", .value = auth_header },
            .{ .name = "Content-Type", .value = "application/json" },
        },
    });
    defer request.deinit();

    request.transfer_encoding = .{ .content_length = json_body.len };

    try request.send();
    try request.writeAll(json_body);
    try request.finish();

    try request.wait();

    // Check response
    if (request.response.status != .ok and request.response.status != .created) {
        std.debug.print("Server returned status: {}\n", .{request.response.status});
        return error.ServerError;
    }
}
