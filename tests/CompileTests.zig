const std = @import("std");
const ink = @import("inkz");
const INK_TEST_COMPILE_DIR = @import("options").INK_TEST_COMPILE_DIR;
const INK_TEST_RESOURCE_DIR = @import("options").INK_TEST_RESOURCE_DIR;

test {
    if (ink.inklecate_exe != null) {
        try std.Io.Dir.cwd().createDirPath(std.testing.io, INK_TEST_RESOURCE_DIR);

        inline for ([_][]const u8{
            "FallBack",
            "GlobalStory",
            "ListStory",
            "MigrationAfter",
            "MigrationBefore",
            "ObserverStory",
            "SimpleStoryFlow",
            "TagsStory",
            "WhitespaceMode",
        }) |name| {
            const path = INK_TEST_COMPILE_DIR ++ "/" ++ name ++ ".ink";
            try ink.compile(std.testing.allocator, std.testing.io, .{
                .path = path,
                .out = INK_TEST_RESOURCE_DIR ++ "/" ++ name ++ ".bin",
                .inklecate = ink.inklecate_exe,
            });
        }
    }
}
