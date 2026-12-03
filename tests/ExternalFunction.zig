const std = @import("std");
const ink = @import("inkz");
const test_source = "tests/ink-bin/";

var cnt_my_sqrt: i32 = 0;

// fn my_sqrt(argc: c_int, argv: [*c]const ink.c.InkValue) callconv(.c) ink.c.InkValue {
//     cnt_my_sqrt += 1;
//     std.debug.assert(argc == 1);
//     var v = argv[0];
//     switch (@as(ink.ValueType, @enumFromInt(v.type))) {
//         ink.ValueType.float => {
//             v.unnamed_0.float_v = std.math.sqrt(v.unnamed_0.float_v);
//         },
//         ink.ValueType.int => {
//             v.unnamed_0.int32_v = @intCast(std.math.sqrt(@abs(v.unnamed_0.int32_v)));
//         },
//         ink.ValueType.uint => {
//             v.unnamed_0.uint32_v = std.math.sqrt(v.unnamed_0.uint32_v);
//         },
//         else => {
//             std.debug.assert(false);
//         },
//     }
//     return v;
// }

fn my_sqrt(argv: []const ink.Value) ink.Value {
    cnt_my_sqrt += 1;
    var v = argv[0];
    switch (v) {
        .float => {
            v.float = std.math.sqrt(v.float);
        },
        .int => {
            v.int = @intCast(std.math.sqrt(@abs(v.int)));
        },
        .uint => {
            v.uint = std.math.sqrt(v.uint);
        },
        else => {
            std.debug.assert(false);
        },
    }
    return v;
}

var cnt_greeting: i32 = 0;

// fn greeting(argc: c_int, argv: [*c]const ink.c.InkValue) callconv(.c) ink.c.InkValue {
//     _ = argv;
//     cnt_greeting += 1;
//     std.debug.assert(argc == 0);
//     const v = ink.c.InkValue{
//         .type = @intFromEnum(ink.ValueType.string),
//         .unnamed_0 = .{ .string_v = "Hohooh" },
//     };
//     return v;
// }

fn greeting(argv: []const ink.Value) ink.Value {
    _ = argv;
    cnt_greeting += 1;
    const v = ink.Value{ .string = "Hohooh" };
    return v;
}

test "ExternalFunction" {
    const story = try ink.Story.fromFile("tests/ink-bin/FallBack.bin"); //test_source ++ "FallBack.bin");
    const runner = try story.runner(null);
    runner.bind("greeting", greeting, false);
    runner.bind("sqrt", my_sqrt, false);

    const res = runner.getLine().?;
    try std.testing.expectEqualStrings("Hohooh ! A small demonstration of my power:\n", res);
    try std.testing.expect(runner.canContinue());

    try std.testing.expectEqualStrings("Math 4 * 4 = 16, stunning i would say\n", runner.getLine().?);
    try std.testing.expect(!runner.canContinue());

    try std.testing.expect(cnt_my_sqrt == 2);
    try std.testing.expect(cnt_greeting == 1);
}
