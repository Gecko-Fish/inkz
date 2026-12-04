const std = @import("std");
const ink = @import("inkz");
const TEST_RESOURCE_DIR = "tests/ink-bin/";

test "Lists" {
    const story = try ink.Story.fromFile(TEST_RESOURCE_DIR ++ "ListStory.bin");
    const store = try story.globals();
    const runner = try story.runner(store);

    const val = store.get("list");
    try std.testing.expect(std.meta.activeTag(val) == .list);
    var list = val.list.?;

    var iter: ink.ListIter = .{};

    // iterate through all flags
    {
        var hits = [_]bool{false} ** 3;
        if (list.hasFlags(&iter)) {
            std.debug.print("has flags", .{});
            while ((&iter).next() == 1) {
                std.debug.print("Colors: {s}", .{std.mem.span(iter.flag_name)});
                if (std.mem.eql(u8, std.mem.span(iter.flag_name), "bird") and std.mem.eql(u8, std.mem.span(iter.list_name), "animals")) {
                    hits[0] = true;
                } else if (std.mem.eql(u8, std.mem.span(iter.flag_name), "red") and std.mem.eql(u8, std.mem.span(iter.list_name), "colors")) {
                    hits[1] = true;
                } else if (std.mem.eql(u8, std.mem.span(iter.flag_name), "yellow") and std.mem.eql(u8, std.mem.span(iter.list_name), "colors")) {
                    hits[2] = true;
                } else {
                    std.debug.assert(false);
                }
            }
            try std.testing.expect(hits[0] and hits[1] and hits[2]);
        }
    }
    // through all animals in list
    {
        var hits = [_]bool{false} ** 2;
        if (list.hasFlagsFrom("colors", &iter)) {
            while ((&iter).next() == 1) {
                if (std.mem.eql(u8, std.mem.span(iter.flag_name), "red") and std.mem.eql(u8, std.mem.span(iter.list_name), "colors")) {
                    hits[0] = true;
                } else if (std.mem.eql(u8, std.mem.span(iter.flag_name), "yellow") and std.mem.eql(u8, std.mem.span(iter.list_name), "colors")) {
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
    try std.testing.expectEqualStrings(choice.text().?, "list: bird, white, red");
}
