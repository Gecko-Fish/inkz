const std = @import("std");
const ink = @import("inkz");
const TEST_RESOURCE_DIR = "tests/ink-bin/";

var story: ?*ink.Story = null;
var store: ?*ink.Globals = null;
var thread: ?*ink.Runner = null;

fn setup() !void {
    if (story == null) {
        story = try ink.Story.fromFile(TEST_RESOURCE_DIR ++ "GlobalStory.bin");
    }
    if (store != null) {
        store.?.delete();
    }
    store = try story.?.globals();
    if (thread != null) {
        thread.?.delete();
    }
    thread = try story.?.runner(store);
}

test "Globals" {
    //====== Just reading Globals =====
    try setup();

    // check story
    try std.testing.expectEqualStrings(
        thread.?.getLine().?,
        "My name is Jean Passepartout, but my friend's call me Jackie. I'm 23 years old.\n",
    );
    try std.testing.expectEqualStrings(thread.?.getLine().?, "Foo:23\n");

    // check values in store
    var val = store.?.get("age");
    try std.testing.expect(std.meta.activeTag(val) == ink.ValueType.int and val.int == 23);
    val = store.?.get("friendly_name_of_player");
    try std.testing.expect(std.meta.activeTag(val) == ink.ValueType.string and std.mem.eql(u8, val.string, "Jackie"));

    //===== Modifing Globals =====
    try setup();

    // set value of 'age'
    val = ink.Value{ .int = 30 };
    try std.testing.expect(store.?.set("age", val));

    // set value of 'friendly_name_of_player'
    val = ink.Value{ .string = "Freddy" };
    try std.testing.expect(store.?.set("friendly_name_of_player", val));

    // check story output
    try std.testing.expectEqualStrings(
        thread.?.getLine().?,
        "My name is Jean Passepartout, but my friend's call me Freddy. I'm 30 years old.\n",
    );
    try std.testing.expectEqualStrings(thread.?.getLine().?, "Foo:30\n");

    // check variable content
    val = store.?.get("age");
    try std.testing.expect(std.meta.activeTag(val) == ink.ValueType.int and val.int == 30);
    val = store.?.get("friendly_name_of_player");
    try std.testing.expect(std.meta.activeTag(val) == ink.ValueType.string and std.mem.eql(u8, val.string, "Freddy"));
    val = store.?.get("concat");
    try std.testing.expect(std.meta.activeTag(val) == ink.ValueType.string and std.mem.eql(u8, val.string, "Foo:30"));

    //===== Fail to set variables with invalid types or non existing variables =====
    try setup();
    val = store.?.get("foo");
    try std.testing.expect(std.meta.activeTag(val) == ink.ValueType.none);
    // not existing variable
    val = ink.Value{ .string = "o" };
    try std.testing.expect(!store.?.set("foo", val));
    val = ink.Value{ .string = "o" };
    // wrong type
    try std.testing.expect(!store.?.set("age", val));
}
