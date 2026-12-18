const std = @import("std");

fn defaultSdkDir(b: *std.Build) []const u8 {
    if (b.graph.environ_map.get("ZRUN_SDK_ROOT")) |root| {
        if (root.len > 0) return b.fmt("{s}/v0.1.50", .{root});
    }
    if (b.graph.environ_map.get("HOME")) |home| {
        if (home.len > 0) return b.fmt("{s}/.z-run/sdk/v0.1.50", .{home});
    }
    return "zrun-sdk";
}

pub fn build(b: *std.Build) void {
    const target = b.standardTargetOptions(.{});
    const optimize = b.standardOptimizeOption(.{});
    const sdk_dir = b.option([]const u8, "sdk-dir", "Path to z-run SDK directory") orelse
        defaultSdkDir(b);
    const out_target = b.option([]const u8, "out-target", "Target subdirectory under lib/") orelse
        (target.result.zigTriple(b.allocator) catch @panic("OOM"));

    const zrun_sdk_mod = b.createModule(.{
        .root_source_file = .{ .cwd_relative = b.fmt("{s}/sdk/zrun_sdk.zig", .{sdk_dir}) },
        .target = target,
        .optimize = optimize,
    });

    const plugin_mod = b.createModule(.{
        .root_source_file = b.path("plugin.zig"),
        .target = target,
        .optimize = optimize,
        .pic = true,
        .strip = optimize != .debug,
        .imports = &.{
            .{ .name = "zrun_sdk", .module = zrun_sdk_mod },
        },
    });

    // Add any Zig dependencies from build.zig.zon here, e.g.:
    // const dep = b.dependency("foo", .{ .target = target, .optimize = optimize });
    // plugin_mod.addImport("foo", dep.module("foo"));

    const lib = b.addLibrary(.{
        .linkage = .static,
        .name = "hello",
        .root_module = plugin_mod,
    });

    const out_dir: std.Build.InstallDir = .{ .custom = b.fmt("lib/{s}", .{out_target}) };
    const install_lib = b.addInstallArtifact(lib, .{
        .dest_dir = .{ .override = out_dir },
        .h_dir = .disabled,
    });
    b.getInstallStep().dependOn(&install_lib.step);

    // Unit tests (`zig build test`)
    const test_mod = b.createModule(.{
        .root_source_file = b.path("plugin.zig"),
        .target = target,
        .optimize = optimize,
        .imports = &.{
            .{ .name = "zrun_sdk", .module = zrun_sdk_mod },
        },
    });
    const tests = b.addTest(.{ .root_module = test_mod });
    const test_step = b.step("test", "Run plugin unit tests");
    test_step.dependOn(&b.addRunArtifact(tests).step);
}
