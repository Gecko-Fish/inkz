const std = @import("std");
const ink = @import("inkz");
const INK_TEST_RESOURCE_DIR = @import("options").INK_TEST_RESOURCE_DIR;

test "Lists" {
    const story = try ink.Story.fromFile(INK_TEST_RESOURCE_DIR ++ "/ListStory.bin");
    const store = try story.globals();
    const runner = try story.runner(store);

    const val = store.get("list");
    try std.testing.expect(std.meta.activeTag(val) == .list);
    var list = val.list;

    var iter = ink.ListIter{};

    // iterate through all flags
    {
        var hits: [3]bool = @splat(false);
        if (list.hasFlags(&iter)) {
            while (true) : (if (!iter.next()) break) { // do-while
                if (std.mem.eql(u8, iter.getFlagName(), "bird") and std.mem.eql(u8, iter.getListName(), "animals")) {
                    hits[0] = true;
                } else if (std.mem.eql(u8, iter.getFlagName(), "red") and std.mem.eql(u8, iter.getListName(), "colors")) {
                    hits[1] = true;
                } else if (std.mem.eql(u8, iter.getFlagName(), "yellow") and std.mem.eql(u8, iter.getListName(), "colors")) {
                    hits[2] = true;
                } else {
                    std.debug.assert(false);
                }
            }
            try std.testing.expect(hits[0] and hits[1] and hits[2]);
        }
    }
    // through all colors in list
    {
        var hits: [2]bool = @splat(false);
        if (list.hasFlagsFrom("colors", &iter)) {
            while (true) : (if (!iter.next()) break) { // do-while
                if (std.mem.eql(u8, iter.getFlagName(), "red") and std.mem.eql(u8, iter.getListName(), "colors")) {
                    hits[0] = true;
                } else if (std.mem.eql(u8, iter.getFlagName(), "yellow") and std.mem.eql(u8, iter.getListName(), "colors")) {
                    hits[1] = true;
                } else {
                    std.debug.assert(false);
                }
            }
        }
        try std.testing.expect(hits[0] and hits[1]);
    }

    try std.testing.expect(list.contains("yellow"));
    try std.testing.expect(!list.contains("white"));

    list.add("white");
    list.remove("yellow");
    try std.testing.expect(!list.contains("yellow"));
    try std.testing.expect(list.contains("white"));

    try std.testing.expect(store.set("list", val));

    try std.testing.expectEqualStrings(runner.getLine(), "cat, snake\n");
    try std.testing.expect(runner.numChoices() == 2);
    const choice = runner.getChoice(0).?;
    try std.testing.expectEqualStrings(choice.text(), "list: bird, white, red");
}
