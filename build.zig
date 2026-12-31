const std = @import("std");

pub fn build(b: *std.Build) void {
    const vst3_zig = b.addModule("vst3_zig", .{
        .root_source_file = b.path("src/root.zig"),
    });

    if (@This() != @import("root").root) return;

    const optimize = b.standardOptimizeOption(.{});
    const test_step = b.step("test", "Check the VST3 ABI for every supported target");

    const vst3_c_api = b.dependencyStep(test_step, "vst3_c_api", .{}) orelse return;
    const translate_c = b.dependencyStep(test_step, "translate_c", .{}) orelse return;
    const Translator = (b.lazyImport(@This(), "translate_c") orelse return).Translator;

    for (targets) |query| {
        const target = b.resolveTargetQuery(query);
        const translator: Translator = .init(b, translate_c, .{
            .c_source_file = vst3_c_api.path("vst3_c_api.h"),
            .target = target,
            .optimize = optimize,
            .char_signedness = null,
        });
        const tests = b.addTest(.{
            .root_module = b.createModule(.{
                .root_source_file = b.path("tests/root.zig"),
                .target = target,
                .optimize = optimize,
                .imports = &.{
                    .{ .name = "vst3_zig", .module = vst3_zig },
                    .{ .name = "vst3_c_api", .module = translator.mod },
                },
            }),
        });
        test_step.dependOn(&tests.step);
    }
}

const targets = [_]std.Target.Query{
    .{ .cpu_arch = .x86_64, .os_tag = .windows },
    .{ .cpu_arch = .x86, .os_tag = .windows },
    .{ .cpu_arch = .aarch64, .os_tag = .windows },
    .{ .cpu_arch = .x86_64, .os_tag = .macos },
    .{ .cpu_arch = .aarch64, .os_tag = .macos },
    .{ .cpu_arch = .x86_64, .os_tag = .linux },
    .{ .cpu_arch = .x86, .os_tag = .linux },
    .{ .cpu_arch = .aarch64, .os_tag = .linux },
};
