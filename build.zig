const std = @import("std");

fn createTest(b: *std.Build, name: []const u8, path: std.Build.LazyPath, import: *std.Build.Module, target: ?std.Build.ResolvedTarget, optimize: ?std.builtin.OptimizeMode, step: *std.Build.Step) !*std.Build.Step.Run {
    var test_mod = b.addModule(name, .{
        .root_source_file = path.path(b, try std.mem.join(b.allocator, "", &.{ name, ".zig" })),
        .target = target,
        .optimize = optimize,
    });
    test_mod.addImport("inkz", import);

    const options = b.addOptions();
    options.addOptionPathDirectory("INK_TEST_COMPILE_DIR", path.path(b, "ink"));
    options.addOption([]const u8, "INK_TEST_RESOURCE_DIR", "tests/ink-bin"); // using lazypath only works if path exists
    test_mod.addOptions("options", options);

    const test_run = b.addRunArtifact(b.addTest(.{ .root_module = test_mod }));
    step.dependOn(&test_run.step);

    return test_run;
}

pub fn build(b: *std.Build) !void {
    const target = b.standardTargetOptions(.{});
    const optimize = b.standardOptimizeOption(.{});
    const upstream = b.dependency("inkcpp", .{ .INKCPP_C = true, .INKCPP_CL = true });

    const mod = b.addModule("inkz", .{
        .root_source_file = b.path("src/root.zig"),
        .target = target,
        .optimize = optimize,
        .link_libcpp = true,
        .sanitize_c = .off,
    });

    const inkcpp_c = upstream.artifact("inkcpp_c");

    // https://ziggit.dev/t/addtranslatec-for-system-headers/9976/2
    const files = b.addWriteFiles();
    const translate_header = files.add("upstream-translateC.h",
        \\#include "inkcpp.h"
    );

    const upstream_translate = b.addTranslateC(.{
        .link_libc = true,
        .target = target,
        .optimize = optimize,
        .root_source_file = translate_header,
    });

    for (inkcpp_c.root_module.include_dirs.items) |include| {
        upstream_translate.addIncludePath(include.path);
    }

    const inkcpp_c_mod = upstream_translate.createModule();
    // https://github.com/ziglang/zig/issues/8527
    // https://github.com/allyourcodebase/SDL/blob/main/build.zig
    inkcpp_c_mod.linkLibrary(inkcpp_c); // link extern generated functions to their source
    mod.addImport("clib", inkcpp_c_mod);

    const inkcpp_cl_exe = upstream.artifact("inkcpp_cl");
    const inkcpp_cl_run = b.addRunArtifact(inkcpp_cl_exe);
    inkcpp_cl_run.addPassthruArgs();

    // get option or fallback to find program
    const inklecate =
        b.option([]const u8, "inklecate", "Path to inklecate executable") orelse
        b.findProgram(.{ .names = &.{"inklecate"} });

    if (inklecate) |inklecate_| {
        inkcpp_cl_run.addArg("--inklecate");
        inkcpp_cl_run.addFileArg(.{ .cwd_relative = inklecate_ });
    }

    const inkout_path = b.option([]const u8, "inkout", "Output file name");
    if (inkout_path) |inkout_path_| inkcpp_cl_run.addArgs(&.{ "-o", inkout_path_ });

    // Note input arg has to come last
    const inkfile_path = b.option([]const u8, "inkfile", "Path to .ink or .json");
    if (inkfile_path) |inkfile_path_| inkcpp_cl_run.addFileArg(.{ .cwd_relative = inkfile_path_ });

    const inkcpp_cl_step = b.step("inkcpp_cl", "Compile ink files");
    inkcpp_cl_step.dependOn(&inkcpp_cl_run.step);

    const options = b.addOptions();
    options.addOption(@TypeOf(inklecate), "inklecate_exe", inklecate);
    options.addOptionPath("inkcpp_cl_exe", inkcpp_cl_exe.getEmittedBin());
    mod.addOptions("options", options);

    // tests
    const test_step = b.step("test", "Run tests");

    const mod_test_run = b.addRunArtifact(b.addTest(.{ .root_module = mod }));
    test_step.dependOn(&mod_test_run.step);

    const test_path = b.path("tests");

    const compile_run = try createTest(b, "CompileTests", test_path, mod, target, optimize, test_step);
    const compile_step = &compile_run.step;

    _ = (try createTest(b, "ExternalFunction", test_path, mod, target, optimize, test_step)).step.dependOn(compile_step);
    _ = (try createTest(b, "Globals", test_path, mod, target, optimize, test_step)).step.dependOn(compile_step);
    _ = (try createTest(b, "Lists", test_path, mod, target, optimize, test_step)).step.dependOn(compile_step);
    _ = (try createTest(b, "Observer", test_path, mod, target, optimize, test_step)).step.dependOn(compile_step);
    _ = (try createTest(b, "Snapshot", test_path, mod, target, optimize, test_step)).step.dependOn(compile_step);
    _ = (try createTest(b, "Tags", test_path, mod, target, optimize, test_step)).step.dependOn(compile_step);
    _ = (try createTest(b, "WhitespaceMode", test_path, mod, target, optimize, test_step)).step.dependOn(compile_step);
}
