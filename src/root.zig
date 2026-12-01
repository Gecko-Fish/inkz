const std = @import("std");
pub const c = @import("clib");

// // Forces semantic analysis of every wrapper method, so a signature drift
// // against the C API is caught by `zig build test` even for methods no test
// // calls directly.
// test "all wrapper declarations compile" {
//     // std.testing.refAllDecls();
// }

// Documentation/cmake_example/main.c
fn ink_add(argc: c_int, argv: [*c]const c.InkValue) callconv(.c) c.InkValue {
    std.debug.assert(argc == 2);
    std.debug.assert(argv[0].type == c.ValueTypeInt32 and argv[1].type == c.ValueTypeInt32);
    return .{ .type = c.ValueTypeInt32, .unnamed_0 = .{ .int32_v = argv[0].unnamed_0.int32_v + argv[1].unnamed_0.int32_v } };
    // return (InkValue){.type = ValueTypeInt32, .int32_v = argv[0].int32_v + argv[1].int32_v};
}

test "hello word" {
    const story = c.ink_story_from_file("test/test.ink.json");
    const runner = c.ink_story_new_runner(story, null);

    c.ink_runner_bind(runner, "my_ink_function", ink_add, 1);

    while (true) {
        while (c.ink_runner_can_continue(runner) == 1) {
            std.log.debug("{s}", .{c.ink_runner_get_line(runner)[0..20]});
        }
        if (c.ink_runner_num_choices(runner) == 0)
            break;
        for (0..@intCast(c.ink_runner_num_choices(runner))) |i| {
            std.log.debug("{}. {s}", .{ i, c.ink_choice_text(c.ink_runner_get_choice(runner, @intCast(i)))[0..20] });
        }

        // int id;
        // while (scanf("%i", &id) != 1) {
        //     printf("Failed to parse input!, try again\n");
        // }
    }
}
