const std = @import("std");

fn addUpstreamCSource(mod: *std.Build.Module, upstream: *std.Build.Dependency, flags: [][]const u8) void {
    // inkcpp/CMakeLists.txt
    // source
    mod.addCSourceFiles(.{
        .root = upstream.path("inkcpp"),
        .flags = flags,
        .files = &.{
            // "array.h",
            "choice.cpp",
            "functional.cpp",
            // "functions.h",
            "functions.cpp",
            // "globals_impl.h",
            "globals_impl.cpp",
            // "output.h",
            "output.cpp",
            // "platform.h",
            // "runner_impl.h",
            "runner_impl.cpp",
            // "simple_restorable_stack.h",
            // "stack.h",
            "stack.cpp",
            // "story_impl.h",
            "story_impl.cpp",
            // "snapshot_impl.h",
            "snapshot_impl.cpp",
            // "snapshot_interface.h",
            "story_ptr.cpp",
            "system.cpp",
            // "value.h",
            "value.cpp",
            // "tuple.hpp",
            // "string_table.h",
            "string_table.cpp",
            // "list_table.h",
            "list_table.cpp",
            // "list_impl.h",
            "list_impl.cpp",
            // "operations.h",
            // "operation_bases.h",
            // "list_operations.h",
            "list_operations.cpp",
            // "container_operations.h",
            "container_operations.cpp",
            // "numeric_operations.h",
            "numeric_operations.cpp",
            // "string_operations.h",
            "string_operations.cpp",
            "string_operations.cpp",
            "numeric_operations.cpp",
            // "hungarian_solver.h",
            "hungarian_solver.cpp",
            // "casting.h",
            // "executioner.h",
            // "string_utils.h",
            "header.cpp",
            // "random.h",
        },
    });
    mod.addIncludePath(upstream.path("inkcpp/include"));
    mod.addIncludePath(upstream.path("shared/public"));
    mod.addIncludePath(upstream.path("shared/private"));

    mod.addCSourceFiles(.{
        .root = upstream.path("inkcpp/collections"),
        .flags = flags,
        .files = &.{"restorable.cpp"},
    });

    // C wrapper
    mod.addCSourceFiles(.{
        .root = upstream.path("inkcpp_c"),
        .flags = flags,
        .files = &.{"inkcpp.cpp"},
    });
    mod.addIncludePath(upstream.path("inkcpp_c/include"));
}

pub fn build(b: *std.Build) !void {
    const target = b.standardTargetOptions(.{});
    const optimize = b.standardOptimizeOption(.{});
    const upstream = b.dependency("inkcpp", .{});

    const mod = b.addModule("inkz", .{
        .root_source_file = b.path("src/root.zig"),
        .target = target,
        .link_libcpp = true,
        .sanitize_c = .off,
    });

    // cpp flags
    var cpp_flags: std.ArrayList([]const u8) = .empty;

    // CMakeLists.txt CMAKE_CXX_STANDARD 17
    try cpp_flags.append(b.allocator, "-std=c++17");

    // inkcpp_c/CMakeLists.txt
    const MSVC = b.option(bool, "MSVC", "") orelse false;
    if (MSVC) {
        // # this archive is built with MSVC's default dynamic CRT (/MD in Release).
        try cpp_flags.appendSlice(b.allocator, &.{ "-fms-runtime-lib=dll", "-lmsvcrt", "-lvcruntime", "-lucrt", "-loldnames" });
    }

    // inkcpp_c/CMakeLists.txt
    // target_compile_definitions(inkcpp_o PRIVATE INKCPP_BUILD_CLIB INKCPP_NO_EXCEPTIONS INKCPP_NO_RTTI)
    // inkcpp_c/CMakeLists.txt
    // target_compile_definitions(inkcpp_c PRIVATE INKCPP_BUILD_CLIB INKCPP_NO_EXCEPTIONS INKCPP_NO_RTTI)
    try cpp_flags.appendSlice(b.allocator, &.{ "-DINKCPP_BUILD_CLIB", "-DINKCPP_NO_EXCEPTIONS", "-DINKCPP_NO_RTTI" });

    // CMakeLists.txt
    // if(INKCPP_NO_RTTI)
    //     add_definitions(-DINKCPP_NO_RTTI)
    // endif()
    // if(INKCPP_NO_EXCEPTIONS)
    //     add_definitions(-DINKCPP_NO_EXCEPTIONS)
    // endif()
    // if(INKCPP_NO_STD)
    //     add_definitions(-DINKCPP_NO_STD)
    // endif()

    const INK_NO_STD = b.option(bool, "INK_NO_STD", "") orelse false;
    if (INK_NO_STD) {
        try cpp_flags.append(b.allocator, "-DINKCPP_NO_STD");
    }
    const INK_ENABLE_STL = b.option(bool, "INK_ENABLE_STL", "If `INK_ENABLE_STL` is defined then STL extensions are added such as stream operators and `std::string` support.") orelse false;
    if (INK_ENABLE_STL) {
        try cpp_flags.append(b.allocator, "-DINK_ENABLE_STL");
    }
    const INK_ENABLE_UNREAL = b.option(bool, "INK_ENABLE_UNREAL", "If `INK_ENABLE_UNREAL`, then FStrings, Delegates and other Unreal classes will be supported.") orelse false;
    if (INK_ENABLE_UNREAL) {
        try cpp_flags.append(b.allocator, "-DINK_ENABLE_UNREAL");
    }
    const INK_ENABLE_CSTD = b.option(bool, "INK_ENABLE_CSTD", "Guarding lingering C standard library calls in the runtime") orelse false;
    if (INK_ENABLE_CSTD) {
        try cpp_flags.append(b.allocator, "-DINK_ENABLE_CSTD");
    }

    // // inkcpp_c/include/inkcpp.h
    // try cpp_flags.append(b.allocator, "-D__cplusplus");
    addUpstreamCSource(mod, upstream, cpp_flags.items);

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
    upstream_translate.addIncludePath(upstream.path("inkcpp_c/include"));

    mod.addImport("clib", upstream_translate.createModule());

    // Compiler
    const inkcpp_cl_mod = b.addModule("inkcpp_cl", .{ .target = target, .link_libcpp = true, .sanitize_c = .off, .optimize = optimize });

    // inkcpp_compiler/CmakeLists.txt
    var cpp_flags_compiler = try cpp_flags.clone(b.allocator);
    // try cpp_flags_compiler.append(b.allocator, "-DINK_EXPOSE_JSON");
    try cpp_flags_compiler.append(b.allocator, "-DINK_ENABLE_STL");

    // Add source to the compiler
    addUpstreamCSource(inkcpp_cl_mod, upstream, cpp_flags_compiler.items);

    // //https://stackoverflow.com/questions/58324230/undefined-reference-to-winmain-when-trying-to-use-wwinmain-c-mingw
    // try cpp_flags_compiler.append(b.allocator, "-municode");

    inkcpp_cl_mod.addCSourceFiles(.{
        .root = upstream.path("inkcpp_compiler"),
        .flags = cpp_flags_compiler.items,
        .files = &.{
            // inkcpp_compiler/CmakeLists.txt
            "compiler.cpp",
            // "binary_stream.h",
            "binary_stream.cpp",
            // "json.hpp",
            // "json_compiler.h",
            "json_compiler.cpp",
            // "emitter.h",
            "emitter.cpp",
            // "reporter.h",
            "reporter.cpp",
            // "binary_emitter.h",
            "binary_emitter.cpp",
            // "list_data.h",
            "list_data.cpp",
            // "command_strings.h",
            "command.cpp",
        },
    });
    inkcpp_cl_mod.addIncludePath(upstream.path("inkcpp_compiler/include"));

    // Comandline
    inkcpp_cl_mod.addCSourceFiles(.{
        .root = upstream.path("inkcpp_cl"),
        .flags = cpp_flags_compiler.items,
        .files = &.{ "inkcpp_cl.cpp", "test.cpp" },
    });

    const inkcpp_cl_exe = b.addExecutable(.{
        .name = "inkcpp_cl",
        .root_module = inkcpp_cl_mod,
    });

    const inkcpp_cl_run = b.addRunArtifact(inkcpp_cl_exe);

    const inklecate = b.option([]const u8, "inklecate", "Path to inklecate executable");
    // if (inklecate) |inklecate_| inkcpp_cl_run.addArgs(&.{ "--inklecate", inklecate_ });
    if (inklecate) |inklecate_| {
        inkcpp_cl_run.addArg("--inklecate");
        inkcpp_cl_run.addFileArg(.{ .cwd_relative = inklecate_ });
    }

    const inkout_path = b.option([]const u8, "inkout", "Output file name");
    if (inkout_path) |inkout_path_| inkcpp_cl_run.addArgs(&.{ "-o", inkout_path_ });

    // Note input arg has to come last
    const inkfile_path = b.option([]const u8, "inkfile", "Path to .ink or .json");
    if (inkfile_path) |inkfile_path_| inkcpp_cl_run.addFileArg(.{ .cwd_relative = inkfile_path_ });

    const inkcpp_cl_step = b.step("inkcl", "Compile ink files");
    inkcpp_cl_step.dependOn(&inkcpp_cl_run.step);

    // tests
    const test_step = b.step("test", "Run tests");

    const mod_test_run = b.addRunArtifact(b.addTest(.{ .root_module = mod }));
    test_step.dependOn(&mod_test_run.step);

    const test_path = b.path("tests");
    try createTest(b, "ExternalFunction", test_path, mod, target, optimize, test_step);
    try createTest(b, "Globals", test_path, mod, target, optimize, test_step);
    try createTest(b, "Lists", test_path, mod, target, optimize, test_step);
    try createTest(b, "Observer", test_path, mod, target, optimize, test_step);
    try createTest(b, "Snapshot", test_path, mod, target, optimize, test_step);
    try createTest(b, "Tags", test_path, mod, target, optimize, test_step);
    try createTest(b, "WhitespaceMode", test_path, mod, target, optimize, test_step);
}

fn createTest(b: *std.Build, name: []const u8, path: std.Build.LazyPath, import: *std.Build.Module, target: ?std.Build.ResolvedTarget, optimize: ?std.builtin.OptimizeMode, step: *std.Build.Step) !void {
    var test_mod = b.addModule(name, .{
        .root_source_file = path.path(b, try std.mem.join(b.allocator, "", &.{ name, ".zig" })),
        .target = target,
        .optimize = optimize,
    });
    test_mod.addImport("inkz", import);

    const test_run = b.addRunArtifact(b.addTest(.{ .root_module = test_mod }));
    step.dependOn(&test_run.step);
}
