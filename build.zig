const std = @import("std");

pub fn build(b: *std.Build) void {
    const optimize = b.standardOptimizeOption(.{});

    // Default target (native)
    const target = b.standardTargetOptions(.{});

    const root_module = b.createModule(.{
        .root_source_file = b.path("src/main.zig"),
        .target = target,
        .optimize = optimize,
    });

    const exe = b.addExecutable(.{
        .name = "pig",
        .root_module = root_module,
    });

    b.installArtifact(exe);

    const run_cmd = b.addRunArtifact(exe);
    run_cmd.step.dependOn(b.getInstallStep());

    if (b.args) |args| {
        run_cmd.addArgs(args);
    }

    const run_step = b.step("run", "Run the app");
    run_step.dependOn(&run_cmd.step);

    // Build all platforms
    const all_step = b.step("all", "Build for all platforms (Linux x86_64, macOS ARM64, Windows x86_64)");

    // Linux x86_64
    const linux_target = b.resolveTargetQuery(.{
        .cpu_arch = .x86_64,
        .os_tag = .linux,
        .abi = .musl,
    });

    const linux_module = b.createModule(.{
        .root_source_file = b.path("src/main.zig"),
        .target = linux_target,
        .optimize = optimize,
    });

    const linux_exe = b.addExecutable(.{
        .name = "pig-x86_64",
        .root_module = linux_module,
    });

    const linux_install = b.addInstallArtifact(linux_exe, .{
        .dest_dir = .{ .override = .{ .custom = "../bin" } },
    });
    all_step.dependOn(&linux_install.step);

    // macOS ARM64
    const macos_target = b.resolveTargetQuery(.{
        .cpu_arch = .aarch64,
        .os_tag = .macos,
    });

    const macos_module = b.createModule(.{
        .root_source_file = b.path("src/main.zig"),
        .target = macos_target,
        .optimize = optimize,
    });

    const macos_exe = b.addExecutable(.{
        .name = "pig-aarch64",
        .root_module = macos_module,
    });

    const macos_install = b.addInstallArtifact(macos_exe, .{
        .dest_dir = .{ .override = .{ .custom = "../bin" } },
    });
    all_step.dependOn(&macos_install.step);

    // Windows x86_64
    const windows_target = b.resolveTargetQuery(.{
        .cpu_arch = .x86_64,
        .os_tag = .windows,
    });

    const windows_module = b.createModule(.{
        .root_source_file = b.path("src/main.zig"),
        .target = windows_target,
        .optimize = optimize,
    });

    const windows_exe = b.addExecutable(.{
        .name = "pig-x86_64",
        .root_module = windows_module,
    });

    const windows_install = b.addInstallArtifact(windows_exe, .{
        .dest_dir = .{ .override = .{ .custom = "../bin" } },
    });
    all_step.dependOn(&windows_install.step);
}
