const std = @import("std");
const ink = @import("inkz");
const INK_TEST_RESOURCE_DIR = @import("options").INK_TEST_RESOURCE_DIR;

fn check_end(runner: *ink.Runner) void {
    std.debug.assert(runner.numChoices() == 3);
    runner.choose(2);
    while (runner.canContinue()) {
        _ = runner.getLine();
    }
    std.debug.assert(runner.numChoices() == 2);
}

inline fn CHECK_CHOICE(RUNNER: *ink.Runner, IDX: i32, STR: []const u8) !void {
    try std.testing.expectEqualStrings(RUNNER.getChoice(IDX).?.text(), STR);
}
inline fn CHECK_NEXT_LINE(RUNNER: *ink.Runner, STR: []const u8) !void {
    try std.testing.expectEqualStrings(RUNNER.getLine(), STR);
}

test "Snapshot" {
    {
        var story = try ink.Story.fromFile(INK_TEST_RESOURCE_DIR ++ "/SimpleStoryFlow.bin");
        var runner = try story.runner(null);

        _ = runner.getLine();
        try std.testing.expect(runner.numChoices() == 3);
        runner.choose(2);

        // snapshot after choose -> snapshot will print text after loading
        const snap1 = try runner.snapshot();

        var cnt: i32 = 0;
        while (runner.canContinue()) {
            _ = runner.getLine();
            cnt += 1;
        }

        // snapshot before choose, context (last output lines) can not bet obtained at loading
        const snap2 = try runner.snapshot();

        check_end(runner);

        runner.delete();
        runner = try story.runnerFromSnapshot(snap1, null, 0);

        // same amount at output then before
        while (runner.canContinue()) {
            _ = runner.getLine();
            cnt -= 1;
        }
        try std.testing.expect(cnt == 0);

        check_end(runner);

        runner.delete();
        runner = try story.runnerFromSnapshot(snap2, null, 0);

        try std.testing.expect(!runner.canContinue());
        check_end(runner);
    }
    {
        var before_story = try ink.Story.fromFile(INK_TEST_RESOURCE_DIR ++ "/MigrationBefore.bin");
        var after_story = try ink.Story.fromFile(INK_TEST_RESOURCE_DIR ++ "/MigrationAfter.bin");
        var before_runner = try before_story.runner(null);
        try CHECK_NEXT_LINE(before_runner, "We're going to the seaside!\n");
        try std.testing.expect(before_runner.numChoices() == 3);
        try CHECK_CHOICE(before_runner, 0, "Make a sand castle");
        try CHECK_CHOICE(before_runner, 1, "Go swimming");
        try CHECK_CHOICE(before_runner, 2, "Time to go home");
        before_runner.choose(0);

        try CHECK_NEXT_LINE(before_runner, "We made a great sand castle, it even has a moat!\n");
        try CHECK_NEXT_LINE(before_runner, "We're going to the seaside!\n");
        try CHECK_NEXT_LINE(before_runner, "So far we've done the following: SandCastle\n");
        try std.testing.expect(before_runner.numChoices() == 3);
        try CHECK_CHOICE(before_runner, 0, "Make a sand castle");
        try CHECK_CHOICE(before_runner, 1, "Go swimming");
        try CHECK_CHOICE(before_runner, 2, "Time to go home");
        before_runner.choose(1);

        var snap = try before_runner.snapshot();
        try std.testing.expect(snap.canBeMigrated());

        try CHECK_NEXT_LINE(before_runner, "We swim and swam, it was delightful!\n");
        try CHECK_NEXT_LINE(before_runner, "We're going to the seaside!\n");
        try CHECK_NEXT_LINE(before_runner, "So far we've done the following: Swimming, SandCastle\n");
        try std.testing.expect(before_runner.numChoices() == 2);
        try CHECK_CHOICE(before_runner, 0, "Make a sand castle");
        try CHECK_CHOICE(before_runner, 1, "Time to go home");

        var after_runner = try after_story.runnerFromSnapshot(snap, null, 0);

        try CHECK_NEXT_LINE(after_runner, "We swim and swam, it was delightful!\n");
        try CHECK_NEXT_LINE(after_runner, "We're going to the seaside!\n");
        try CHECK_NEXT_LINE(after_runner, "So far we've done the following: Swimming, SandCastle\n");
        try std.testing.expect(after_runner.numChoices() == 3);
        try CHECK_CHOICE(after_runner, 0, "Make a sand castle");
        try CHECK_CHOICE(after_runner, 1, "Get Ice Cream");
        try CHECK_CHOICE(after_runner, 2, "Time to go home");
        after_runner.choose(1);

        try CHECK_NEXT_LINE(after_runner, "We got ice cream, mine was raspberry!\n");
        try CHECK_NEXT_LINE(after_runner, "We're going to the seaside!\n");
        try CHECK_NEXT_LINE(after_runner, "So far we've done the following: Swimming, SandCastle, IceCream\n");
    }
}
