const std = @import("std");
const ink = @import("inkz");
const INK_TEST_RESOURCE_DIR = "tests/ink-bin/";

var cnt_my_sqrt: i32 = 0;

fn my_sqrt(values: []const ink.Value) ink.Value {
    cnt_my_sqrt += 1;
    var v = values[0];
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

fn greeting(values: []const ink.Value) ink.Value {
    _ = values;
    cnt_greeting += 1;
    const v = ink.Value{ .string = "Hohooh" };
    return v;
}

test "ExternalFunction" {
    const story = try ink.Story.fromFile(INK_TEST_RESOURCE_DIR ++ "FallBack.bin");
    const runner = try story.runner(null);
    runner.bind("greeting", greeting, false);
    runner.bind("sqrt", my_sqrt, false);

    const res = runner.getLine();
    try std.testing.expectEqualStrings("Hohooh ! A small demonstration of my power:\n", res);
    try std.testing.expect(runner.canContinue());

    try std.testing.expectEqualStrings("Math 4 * 4 = 16, stunning i would say\n", runner.getLine());
    try std.testing.expect(!runner.canContinue());

    try std.testing.expect(cnt_my_sqrt == 2);
    try std.testing.expect(cnt_greeting == 1);
}
