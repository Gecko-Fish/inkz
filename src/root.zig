const std = @import("std");
pub const c = @import("clib");

/// An unexpected null value surfaced where null from C may be sanding in for an error.
const NullError = error.ClibNull;
/// Cast pointer and Error on Null
fn cen(comptime T: type, ptr: anytype) !*T {
    return @ptrCast(ptr orelse return NullError);
}
/// Cast const pointer and Error on Null
fn ccen(comptime T: type, ptr: anytype) !*const T {
    return @ptrCast(ptr orelse return NullError);
}
/// Cast to Slice and Error on Null
fn cens(ptr: anytype, comptime end: std.meta.Elem(@TypeOf(ptr))) ![:end]std.meta.Elem(@TypeOf(ptr)) {
    return std.mem.sliceTo(ptr orelse return NullError, end);
}
/// Cast const to Slice and Error on Null
fn ccens(ptr: anytype, comptime end: std.meta.Elem(@TypeOf(ptr))) ![:end]const std.meta.Elem(@TypeOf(ptr)) {
    return std.mem.sliceTo(ptr orelse return NullError, end);
}

pub const List = c.HInkList;
pub const Globals = c.HInkGlobals;
pub const WhitespaceMode = enum(u1) {
    // /** Collapse a run of spaces and tabs inside a line to a single space.
    //  * The default, and what the reference ink runtime does for lines.
    //  */
    INK_WHITESPACE_COLLAPSE = 0,
    // /** Keep runs of spaces and tabs inside a line, for text laid out for a
    //  * fixed width display.
    //  */
    INK_WHITESPACE_KEEP_RUNS = 1,
};

pub const Choice = opaque {
    pub fn text(self: *const Choice) ![]const u8 {
        return try ccens(c.ink_choice_text(@ptrCast(self)), 0);
    }
    pub fn numTags(self: *const Choice) u32 {
        return @intCast(c.ink_choice_num_tags(@ptrCast(self)));
    }
    pub fn tag(self: *const Choice, index: u32) ![]const u8 {
        return try ccens(c.ink_choice_get_tag(@ptrCast(self), @intCast(index)), 0);
    }
};

pub const ExternalFunctionVoid = c.InkExternalFunctionVoid;
pub const ExternalFunction = c.InkExternalFunction;

pub const hash_t = c.ink_hash_t;
const Runner = opaque {
    pub fn delete(self: *Runner) void {
        c.ink_runner_delete(@ptrCast(self));
    }
    pub fn setSeed(self: *Runner, seed: u32) void {
        c.ink_runner_set_rng_seed(@ptrCast(self), seed);
    }
    pub fn whitespace_mode(self: *Runner, mode: WhitespaceMode) void {
        c.ink_runner_set_whitespace_mode(@ptrCast(self), @intCast(@intFromEnum(mode)));
    }
    pub fn snapshot(self: *const Runner) !*Snapshot {
        return try cen(Snapshot, c.ink_runner_create_snapshot(@ptrCast(self)));
    }
    pub fn canContinue(self: *const Runner) bool {
        return c.ink_runner_can_continue(@ptrCast(self)) == 1;
    }
    pub fn getLine(self: *Runner) ![]const u8 {
        return try ccens(c.ink_runner_get_line(@ptrCast(self)) orelse return NullError, 0);
    }
    pub fn numTags(self: *const Runner) u32 {
        return @intCast(c.ink_runner_num_tags(@ptrCast(self)));
    }
    pub fn tag(self: *const Runner, index: u32) ![]const u8 {
        return try ccens(c.ink_runner_tag(@ptrCast(self), @intCast(index)), 0);
    }
    pub fn numKnotTags(self: *const Runner) u32 {
        return @intCast(c.ink_runner_num_knot_tags(@ptrCast(self)));
    }
    pub fn currentKnot(self: *const Runner) hash_t {
        return @intCast(c.ink_runner_current_knot(@ptrCast(self)));
    }
    pub fn moveTo(self: *Runner, path: hash_t) bool {
        return c.ink_runner_move_to(@ptrCast(self), path);
    }
    pub fn knotTag(self: *const Runner, index: u32) ![]const u8 {
        return try ccens(c.ink_runner_knot_tag(@ptrCast(self), @intCast(index)), 0);
    }
    pub fn numGlobalTags(self: *const Runner) u32 {
        return @intCast(c.ink_runner_num_global_tags(@ptrCast(self)));
    }
    pub fn globalTag(self: *const Runner, index: u32) ![]const u8 {
        return try ccens(c.ink_runner_global_tag(@ptrCast(self), @intCast(index)), 0);
    }
    pub fn numChoices(self: *const Runner) u32 {
        return @intCast(c.ink_runner_num_choices(@ptrCast(self)));
    }
    pub fn getChoice(self: *const Runner, index: u32) !*const Choice {
        return try ccen(Choice, c.ink_runner_get_choice(@ptrCast(self), @intCast(index)));
    }
    pub fn choose(self: *Runner, index: u32) void {
        c.ink_runner_choose(@ptrCast(self), @intCast(index));
    }
    /// lookaheadsafe: if false stop glue lookahead if encounter this function this prevents double execution of external functions but can lead to missing glues
    pub fn bindVoid(self: *Runner, fn_name: []const u8, callback: ExternalFunctionVoid, lookaheadsafe: bool) void {
        c.ink_runner_bind_void(@ptrCast(self), fn_name.ptr, callback, @intCast(@intFromBool(lookaheadsafe)));
    }
    /// lookaheadsafe: if false stop glue lookahead if encounter this function this prevents double execution of external functions but can lead to missing glues
    pub fn bind(self: *Runner, fn_name: []const u8, callback: ExternalFunction, lookaheadsafe: bool) void {
        c.ink_runner_bind(@ptrCast(self), fn_name.ptr, callback, @intCast(@intFromBool(lookaheadsafe)));
    }
};

const Snapshot = c.HInkSnapshot;

const ValueType = enum(u8) {
    bool = c.ValueTypeBool,
    float = c.ValueTypeFloat,
    int = c.ValueTypeInt32,
    list = c.ValueTypeList,
    none = c.ValueTypeNone,
    string = c.ValueTypeString,
    uint = c.ValueTypeUint32,
};

const ValueUnion = union {
    bool: c_int,
    uint: u32,
    int: i32,
    string: [*c]const u8,
    float: f32,
    list: ?*List,
};

pub const Value = struct { type: ValueType, value: ValueUnion };

pub const Story = opaque {
    pub fn fromFile(filename: [:0]const u8) !*Story {
        return try cen(Story, c.ink_story_from_file(@ptrCast(filename)));
    }
    /// freeOnDestroy potential issue with C vs Zig ownership of data.
    pub fn fromBinary(data: [:0]const u8, freeOnDestroy: bool) !*Story {
        return try cen(Story, c.ink_story_from_binary(@ptrCast(data.ptr), data.len, freeOnDestroy));
    }
    pub fn delete(self: *Story) void {
        c.ink_story_delete(@ptrCast(self));
    }
    pub fn globals(self: *Story) !*Globals {
        return try cen(Globals, c.ink_story_new_globals(@ptrCast(self)));
    }
    pub fn runner(self: *Story, store: ?*Globals) !*Runner {
        return try cen(Runner, c.ink_story_new_runner(@ptrCast(self), store));
    }
    pub fn snapshotGlobals(self: *Story, snapshot: *const Snapshot) !*Globals {
        return try cen(Globals, c.ink_story_new_globals_from_snapshot(@ptrCast(self), snapshot));
    }
    pub fn snapshotRunner(self: *Story, snapshot: *const Snapshot, store: *Globals, runner_id: u32) !*Runner {
        return try cen(Runner, c.ink_story_new_runner_from_snapshot(@ptrCast(self), snapshot, store, @intCast(runner_id)));
    }
};

// Forces semantic analysis of every wrapper method, so a signature drift
// against the C API is caught by `zig build test` even for methods no test
// calls directly.
test "all wrapper declarations compile" {
    std.testing.refAllDecls(Story);
    std.testing.refAllDecls(Runner);
    std.testing.refAllDecls(Choice);
}

// Documentation/cmake_example/main.c
fn ink_add(argc: c_int, argv: [*c]const c.InkValue) callconv(.c) c.InkValue {
    std.debug.assert(argc == 2);
    std.debug.assert(argv[0].type == c.ValueTypeInt32 and argv[1].type == c.ValueTypeInt32);
    return .{ .type = c.ValueTypeInt32, .unnamed_0 = .{ .int32_v = argv[0].unnamed_0.int32_v + argv[1].unnamed_0.int32_v } };
}

// Note failed command is due to the debug print.
test "hello word" {
    const story = try Story.fromFile("test/test.ink.bin");
    const runner = try story.runner(null);

    runner.bind("my_ink_function", ink_add, true);

    const limit = 20;
    var run: usize = 0;
    while (run < limit) : (run += 1) {
        while (runner.canContinue()) {
            std.debug.print("{s}\n", .{try runner.getLine()});
        }
        if (runner.numChoices() == 0)
            break;
        for (0..runner.numChoices()) |i| {
            std.debug.print("{}. {s}\n", .{ i, try (try runner.getChoice(@intCast(i))).text() });
        }

        // int id;
        // while (scanf("%i", &id) != 1) {
        //     printf("Failed to parse input!, try again\n");
        // }
    }
}
