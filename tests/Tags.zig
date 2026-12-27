const std = @import("std");
const ink = @import("inkz");
const INK_TEST_RESOURCE_DIR = @import("options").INK_TEST_RESOURCE_DIR;

test "Tags" {
    const story = try ink.Story.fromFile(INK_TEST_RESOURCE_DIR ++ "/TagsStory.bin");
    const store = try story.globals();
    const runner = try story.runner(store);

    try std.testing.expect(runner.numTags() == 0);
    try std.testing.expect(runner.numKnotTags() == 0);
    try std.testing.expect(runner.numGlobalTags() == 0);
    try std.testing.expect(runner.currentKnot() == 0);

    try std.testing.expectEqualStrings(runner.getLine(), "First line has global tags only\n");
    try std.testing.expect(runner.currentKnot() == ink.hashString("global_tags_only"));
    try std.testing.expect(runner.numTags() == 1);
    try std.testing.expectEqualStrings(runner.tag(0).?, "global_tag");
    try std.testing.expect(runner.numGlobalTags() == 1);
    try std.testing.expectEqualStrings(runner.globalTag(0).?, "global_tag");
    try std.testing.expect(runner.numKnotTags() == 0);

    try std.testing.expectEqualStrings(runner.getLine(), "Second line has one tag\n");
    try std.testing.expect(runner.currentKnot() == ink.hashString("global_tags_only"));
    try std.testing.expect(runner.numTags() == 1);
    try std.testing.expectEqualStrings(runner.tag(0).?, "tagged");
    try std.testing.expect(runner.numGlobalTags() == 1);
    try std.testing.expectEqualStrings(runner.globalTag(0).?, "global_tag");
    try std.testing.expect(runner.numKnotTags() == 0);

    try std.testing.expectEqualStrings(runner.getLine(), "Third line has two tags\n");
    try std.testing.expect(runner.currentKnot() == ink.hashString("global_tags_only"));
    try std.testing.expect(runner.numTags() == 2);
    try std.testing.expectEqualStrings(runner.tag(0).?, "tag next line");
    try std.testing.expectEqualStrings(runner.tag(1).?, "more tags");
    try std.testing.expect(runner.numGlobalTags() == 1);
    try std.testing.expectEqualStrings(runner.globalTag(0).?, "global_tag");
    try std.testing.expect(runner.numKnotTags() == 0);

    try std.testing.expectEqualStrings(runner.getLine(), "Fourth line has three tags\n");
    try std.testing.expect(runner.currentKnot() == ink.hashString("global_tags_only"));
    try std.testing.expect(runner.numTags() == 3);
    try std.testing.expectEqualStrings(runner.tag(0).?, "above");
    try std.testing.expectEqualStrings(runner.tag(1).?, "side");
    try std.testing.expectEqualStrings(runner.tag(2).?, "across");
    try std.testing.expect(runner.numGlobalTags() == 1);
    try std.testing.expectEqualStrings(runner.globalTag(0).?, "global_tag");
    try std.testing.expect(runner.numKnotTags() == 0);

    try std.testing.expectEqualStrings(runner.getLine(), "Hello\n");
    try std.testing.expect(runner.currentKnot() == ink.hashString("start"));
    try std.testing.expect(runner.numTags() == 4);
    try std.testing.expectEqualStrings(runner.tag(0).?, "knot_tag_start");
    try std.testing.expectEqualStrings(runner.tag(1).?, "second_knot_tag_start");
    try std.testing.expectEqualStrings(runner.tag(2).?, "third_knot_tag");
    try std.testing.expectEqualStrings(runner.tag(3).?, "output_tag_h");
    try std.testing.expect(runner.numKnotTags() == 3);
    try std.testing.expectEqualStrings(runner.knotTag(0).?, "knot_tag_start");
    try std.testing.expectEqualStrings(runner.knotTag(1).?, "second_knot_tag_start");
    try std.testing.expectEqualStrings(runner.knotTag(2).?, "third_knot_tag");
    try std.testing.expect(runner.numGlobalTags() == 1);
    try std.testing.expectEqualStrings(runner.globalTag(0).?, "global_tag");

    try std.testing.expectEqualStrings(runner.getLine(), "Second line has no tags\n");
    try std.testing.expect(runner.numTags() == 0);
    try std.testing.expect(runner.numKnotTags() == 3);
    try std.testing.expectEqualStrings(runner.knotTag(0).?, "knot_tag_start");
    try std.testing.expectEqualStrings(runner.knotTag(1).?, "second_knot_tag_start");
    try std.testing.expectEqualStrings(runner.knotTag(2).?, "third_knot_tag");
    try std.testing.expect(runner.numGlobalTags() == 1);
    try std.testing.expectEqualStrings(runner.globalTag(0).?, "global_tag");

    try std.testing.expect(!runner.canContinue());
    try std.testing.expect(runner.numChoices() == 2);
    var choice: *const ink.Choice = undefined;
    choice = runner.getChoice(0).?;
    try std.testing.expect(choice.numTags() == 0);
    try std.testing.expectEqualStrings(choice.text(), "a");
    choice = runner.getChoice(1).?;
    try std.testing.expect(choice.numTags() == 2);
    try std.testing.expectEqualStrings(choice.text(), "b");
    try std.testing.expectEqualStrings(choice.tag(0).?, "choice_tag_b");
    try std.testing.expectEqualStrings(choice.tag(1).?, "choice_tag_b_2");

    runner.choose(1);
    try std.testing.expect(runner.canContinue());
    try std.testing.expectEqualStrings(runner.getLine(), "Knot2\n");
    try std.testing.expect(runner.currentKnot() == ink.hashString("knot2.sub"));
    try std.testing.expect(!runner.canContinue());
    try std.testing.expect(runner.numTags() == 2);
    try std.testing.expectEqualStrings(runner.tag(0).?, "knot_tag_2");
    try std.testing.expectEqualStrings(runner.tag(1).?, "output_tag_k");
    try std.testing.expect(runner.numKnotTags() == 1);
    try std.testing.expectEqualStrings(runner.knotTag(0).?, "knot_tag_2");
    try std.testing.expect(runner.numGlobalTags() == 1);
    try std.testing.expectEqualStrings(runner.globalTag(0).?, "global_tag");
    try std.testing.expect(runner.numChoices() == 3);
    choice = runner.getChoice(0).?;
    try std.testing.expect(choice.numTags() == 0);
    try std.testing.expectEqualStrings(choice.text(), "e");
    choice = runner.getChoice(1).?;
    try std.testing.expectEqualStrings(choice.text(), "f with detail");
    try std.testing.expect(choice.numTags() == 4);
    try std.testing.expectEqualStrings(choice.tag(0).?, "shared_tag");
    try std.testing.expectEqualStrings(choice.tag(1).?, "shared_tag_2");
    try std.testing.expectEqualStrings(choice.tag(2).?, "choice_tag");
    try std.testing.expectEqualStrings(choice.tag(3).?, "choice_tag_2");
    choice = runner.getChoice(2).?;
    try std.testing.expectEqualStrings(choice.text(), "g");
    try std.testing.expect(choice.numTags() == 1);
    try std.testing.expectEqualStrings(choice.tag(0).?, "choice_tag_g");
    try std.testing.expect(!runner.canContinue());

    runner.choose(1);
    try std.testing.expect(runner.canContinue());
    try std.testing.expectEqualStrings(runner.getLine(), "f and content\n");
    try std.testing.expect(runner.numGlobalTags() == 1);
    try std.testing.expectEqualStrings(runner.globalTag(0).?, "global_tag");
    try std.testing.expect(runner.numKnotTags() == 1);
    try std.testing.expectEqualStrings(runner.knotTag(0).?, "knot_tag_2");
    try std.testing.expect(runner.numTags() == 4);
    try std.testing.expectEqualStrings(runner.tag(0).?, "shared_tag");
    try std.testing.expectEqualStrings(runner.tag(1).?, "shared_tag_2");
    try std.testing.expectEqualStrings(runner.tag(2).?, "content_tag");
    try std.testing.expectEqualStrings(runner.tag(3).?, "content_tag_2");

    try std.testing.expectEqualStrings(runner.getLine(), "out\n");
    try std.testing.expect(runner.currentKnot() == ink.hashString("knot2.sub"));
    try std.testing.expect(runner.numGlobalTags() == 1);
    try std.testing.expectEqualStrings(runner.globalTag(0).?, "global_tag");
    try std.testing.expect(runner.numKnotTags() == 1);
    try std.testing.expectEqualStrings(runner.knotTag(0).?, "knot_tag_2");
    try std.testing.expect(runner.numTags() == 1);

    try std.testing.expect(!runner.canContinue());
}
