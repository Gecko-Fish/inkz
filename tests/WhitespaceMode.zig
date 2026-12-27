const std = @import("std");
const ink = @import("inkz");
const INK_TEST_RESOURCE_DIR = @import("options").INK_TEST_RESOURCE_DIR;

test "WhitespaceMode" {
    const story = try ink.Story.fromFile(INK_TEST_RESOURCE_DIR ++ "/WhitespaceMode.bin");
    const store = try story.globals();

    // the default collapses a run to one space, as the reference ink runtime does
    const collapse = try story.runner(store);
    try std.testing.expectEqualStrings(collapse.getLine(), "A B\n");
    try std.testing.expect(collapse.numChoices() == 1);
    try std.testing.expectEqualStrings(collapse.getChoice(0).?.text(), "Pick me");

    // with INK_WHITESPACE_KEEP_RUNS the runs survive, in lines and in choice text
    const keep = try story.runner(store);
    keep.whitespaceMode(ink.WhitespaceMode.keep_runs);
    try std.testing.expectEqualStrings(keep.getLine(), "A    B\n");
    try std.testing.expect(keep.numChoices() == 1);
    try std.testing.expectEqualStrings(keep.getChoice(0).?.text(), "Pick   me");

    // setting it back gives the default again
    const back = try story.runner(store);
    back.whitespaceMode(ink.WhitespaceMode.keep_runs);
    back.whitespaceMode(ink.WhitespaceMode.collapse);
    back.setSeed(1337);
    store.setSeed(1337);
    try std.testing.expectEqualStrings(back.getLine(), "A B\n");
}
