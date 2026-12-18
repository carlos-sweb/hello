//! z-run C-ABI v1 plugin: `hello` (exposes global `Hello`).
//! For more information, visit https://carlos-sweb.github.io/z-run/#!/es/docs/sdk
const std = @import("std");
const builtin = @import("builtin");
const zrun = @import("zrun_sdk");

pub fn formatGreeting(name: []const u8, buf: []u8) ?[]const u8 {
    const prefix = "Hello from hello, ";
    if (prefix.len + name.len + 1 > buf.len) return null;
    @memcpy(buf[0..prefix.len], prefix);
    @memcpy(buf[prefix.len..][0..name.len], name);
    buf[prefix.len + name.len] = '!';
    return buf[0 .. prefix.len + name.len + 1];
}

fn versionFn(
    engine: *zrun.Engine,
    _: ?*anyopaque,
    _: zrun.Value,
    _: [*]const zrun.Value,
    _: usize,
) callconv(.c) zrun.Value {
    return engine.newString("0.1.0");
}

fn helloFn(
    engine: *zrun.Engine,
    _: ?*anyopaque,
    _: zrun.Value,
    args: [*]const zrun.Value,
    argc: usize,
) callconv(.c) zrun.Value {
    if (argc < 1) return engine.throwTypeError("Hello.hello(name): expected string");
    const name = args[0].asString() orelse
        return engine.throwTypeError("Hello.hello(name): expected string");
    var buf: [256]u8 = undefined;
    const out = formatGreeting(name, &buf) orelse
        return engine.throwRangeError("Hello.hello(name): input too long");
    return engine.newString(out);
}

fn initPlugin(engine: *zrun.Engine) callconv(.c) c_int {
    const obj = engine.newObject();
    engine.setProp(obj, "version", engine.newFunction("version", 0, versionFn, null)) catch return 1;
    engine.setProp(obj, "hello", engine.newFunction("hello", 1, helloFn, null)) catch return 1;
    engine.defineGlobal("Hello", obj) catch return 1;
    return 0;
}

// Export the C-ABI v1 entry symbol when building the library (skipped during `zig build test`
// so unit tests run standalone without linking `libzrun-core.a`).
comptime {
    if (!builtin.is_test) {
        @export(&initPlugin, .{ .name = "zrun_plugin_hello_init" });
    }
}

test "formatGreeting formats plugin greeting" {
    var buf: [64]u8 = undefined;
    const msg = formatGreeting("z-run", &buf).?;
    try std.testing.expectEqualStrings("Hello from hello, z-run!", msg);
}
