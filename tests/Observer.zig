const std = @import("std");
const ink = @import("inkz");
const INK_TEST_RESOURCE_DIR = @import("options").INK_TEST_RESOURCE_DIR;

var cnt: i32 = 0;

// fn observer(new_value: ink.Value, old_value: ink.Value) void {
//     if (cnt == 0) {
//         std.debug.assert(std.meta.activeTag(new_value) == .int and new_value.int == 1);
//         std.debug.assert(std.meta.activeTag(old_value) == .none);
//     } else {
//         std.debug.assert(std.meta.activeTag(new_value) == .int and new_value.int == 5);
//         std.debug.assert(std.meta.activeTag(old_value) == .int and old_value.int == 1);
//     }
//     cnt += 1;
// }

fn observer(new_value: i32, old_value: ?i32) void {
    if (cnt == 0) {
        std.debug.assert(new_value == 1);
        std.debug.assert(old_value == null);
    } else {
        std.debug.assert(new_value == 5);
        std.debug.assert(old_value == 1);
    }
    cnt += 1;
}

test "Observer" {
    const story = try ink.Story.fromFile(INK_TEST_RESOURCE_DIR ++ "/ObserverStory.bin");
    const store = try story.globals();
    const thread = try story.runner(store);

    store.observe("var1", observer);

    try std.testing.expectEqualStrings(thread.getLine(), "hello line 1 1 hello line 2 5 test line 3 5\n");
    try std.testing.expect(cnt == 2);
}
