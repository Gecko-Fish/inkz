const std = @import("std");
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

    const mod_tests = b.addTest(.{
        .root_module = mod,
    });
    const run_mod_tests = b.addRunArtifact(mod_tests);
    const test_step = b.step("test", "Run tests");
    test_step.dependOn(&run_mod_tests.step);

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

    // source
    mod.addCSourceFiles(.{
        .root = upstream.path("inkcpp"),
        .flags = cpp_flags.items,
        .files = &.{
            // inkcpp/CMakeLists.txt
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
        .flags = cpp_flags.items,
        .files = &.{"restorable.cpp"},
    });

    // C wrapper
    mod.addCSourceFiles(.{
        .root = upstream.path("inkcpp_c"),
        .flags = cpp_flags.items,
        .files = &.{"inkcpp.cpp"},
    });
    mod.addIncludePath(upstream.path("inkcpp_c/include"));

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
}
