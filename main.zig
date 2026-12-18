// Local test entrypoint for this plugin (excluded from `z-run sdk plugin pack`).
// For more information, visit https://carlos-sweb.github.io/z-run/#!/es/docs/sdk
const zrun = @import("zrun_sdk");
const config = @import("zrun_config");

pub fn main() !void {
    const engine = try zrun.Engine.initWithFeatures(config.features);
    defer engine.deinit();

    try config.registerPlugins(engine);
    try engine.evalFile(config.script);
}
