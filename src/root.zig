const std = @import("std");
pub const c = @import("clib");

/// An unexpected null value surfaced where null from C may be sanding in for an error.
const NullError = error.ClibNull;
/// Cast pointer and error on null
fn cen(comptime T: type, ptr: anytype) !*T {
    return @ptrCast(ptr orelse return NullError);
}
/// Cast const pointer and error on null
fn ccen(comptime T: type, ptr: anytype) !*const T {
    return @ptrCast(ptr orelse return NullError);
}
/// Cast to slice and error on null
fn cens(ptr: anytype, comptime end: std.meta.Elem(@TypeOf(ptr))) ![:end]std.meta.Elem(@TypeOf(ptr)) {
    return std.mem.sliceTo(ptr orelse return NullError, end);
}
/// Cast to const slice and error on null
fn ccens(ptr: anytype, comptime end: std.meta.Elem(@TypeOf(ptr))) ![:end]const std.meta.Elem(@TypeOf(ptr)) {
    return std.mem.sliceTo(ptr orelse return NullError, end);
}

pub const ListIter = c.InkListIter;

pub const List = opaque {
    pub fn add(self: *List, flag_name: [:0]const u8) void {
        c.ink_list_add(@ptrCast(self), flag_name.ptr);
    }
    pub fn remove(self: *List, flag_name: [:0]const u8) void {
        c.ink_list_remove(@ptrCast(self), flag_name.ptr);
    }
    pub fn contains(self: *const List, flag_name: [:0]const u8) bool {
        return c.ink_list_contains(@ptrCast(self), flag_name.ptr) == 1;
    }
    pub fn flags(self: *const List, iter: *ListIter) i32 {
        return @intCast(c.ink_list_flags(@ptrCast(self), @ptrCast(iter)));
    }
    pub fn flagsFrom(self: *const List, list_name: [:0]const u8, iter: *ListIter) i32 {
        return @intCast(c.ink_list_flags_from(@ptrCast(self), list_name.ptr, @ptrCast(iter)));
    }
};

pub const Globals = opaque {
    pub fn delete(self: *Globals) void {
        c.ink_globals_delete(@ptrCast(self));
    }
    pub fn snapshot(self: *const Globals) !*Snapshot {
        return try cen(Snapshot, c.ink_globals_create_snapshot(@ptrCast(self)));
    }
    pub fn setSeed(self: *Globals, seed: u32) void {
        c.ink_globals_set_rng_seed(@ptrCast(self), seed);
    }
    pub fn observe(self: *Globals, variable_name: [:0]const u8, observer: Observer) void {
        c.ink_globals_observe(@ptrCast(self), variable_name.ptr, observer);
    }
    pub fn get(self: *const Globals, variable_name: [:0]const u8) Value {
        const v = c.ink_globals_get(@ptrCast(self), variable_name.ptr);
        return .fromC(v);
    }
    pub fn set(self: *Globals, variable_name: [:0]const u8, value: Value) bool {
        return c.ink_globals_set(@ptrCast(self), variable_name.ptr, value.toC()) == 1;
    }
};

pub const WhitespaceMode = enum(u1) {
    // /** Collapse a run of spaces and tabs inside a line to a single space.
    //  * The default, and what the reference ink runtime does for lines.
    //  */
    collapse = c.INK_WHITESPACE_COLLAPSE,
    // /** Keep runs of spaces and tabs inside a line, for text laid out for a
    //  * fixed width display.
    //  */
    keep_runs = c.INK_WHITESPACE_KEEP_RUNS,
};

pub const Choice = opaque {
    pub fn text(self: *const Choice) ![]const u8 {
        return try ccens(c.ink_choice_text(@ptrCast(self)), 0);
    }
    pub fn numTags(self: *const Choice) u32 {
        return @intCast(c.ink_choice_num_tags(@ptrCast(self)));
    }
    pub fn tag(self: *const Choice, index: i32) ![]const u8 {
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
        return try ccens(c.ink_runner_get_line(@ptrCast(self)), 0);
    }
    pub fn numTags(self: *const Runner) u32 {
        return @intCast(c.ink_runner_num_tags(@ptrCast(self)));
    }
    pub fn tag(self: *const Runner, index: i32) ![]const u8 {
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
    pub fn knotTag(self: *const Runner, index: i32) ![]const u8 {
        return try ccens(c.ink_runner_knot_tag(@ptrCast(self), @intCast(index)), 0);
    }
    pub fn numGlobalTags(self: *const Runner) u32 {
        return @intCast(c.ink_runner_num_global_tags(@ptrCast(self)));
    }
    pub fn globalTag(self: *const Runner, index: i32) ![]const u8 {
        return try ccens(c.ink_runner_global_tag(@ptrCast(self), @intCast(index)), 0);
    }
    pub fn numChoices(self: *const Runner) u32 {
        return @intCast(c.ink_runner_num_choices(@ptrCast(self)));
    }
    pub fn getChoice(self: *const Runner, index: i32) !*const Choice {
        return try ccen(Choice, c.ink_runner_get_choice(@ptrCast(self), @intCast(index)));
    }
    pub fn choose(self: *Runner, index: i32) void {
        c.ink_runner_choose(@ptrCast(self), @intCast(index));
    }
    /// lookaheadsafe: if false stop glue lookahead if encounter this function this prevents double execution of external functions but can lead to missing glues
    pub fn bindVoid(self: *Runner, fn_name: [:0]const u8, callback: ExternalFunctionVoid, lookaheadsafe: bool) void {
        c.ink_runner_bind_void(@ptrCast(self), fn_name.ptr, callback, @intCast(@intFromBool(lookaheadsafe)));
    }
    /// lookaheadsafe: if false stop glue lookahead if encounter this function this prevents double execution of external functions but can lead to missing glues
    pub fn bind(self: *Runner, fn_name: [:0]const u8, callback: ExternalFunction, lookaheadsafe: bool) void {
        c.ink_runner_bind(@ptrCast(self), fn_name.ptr, callback, @intCast(@intFromBool(lookaheadsafe)));
    }
};

const Snapshot = opaque {
    pub fn numRunners(self: *const Snapshot) u32 {
        return @intCast(c.ink_snapshot_num_runners(@ptrCast(self)));
    }
    pub fn toFile(self: *const Snapshot, filename: [:0]const u8) void {
        c.ink_snapshot_write_to_file(@ptrCast(self), filename.ptr);
    }
    pub fn getBinary(self: *const Snapshot, comptime len: usize, data: [len][:0]const u8) void {
        var lengths: [len]usize = undefined;
        for (0..data.len) |i| {
            lengths[i] = data[i].len;
        }
        c.ink_snapshot_get_binary(@ptrCast(self), data.ptr, lengths); //TODO check if a pointer of [][:0] casts to [][*c]
    }
    pub fn canBeMigrated(self: *const Snapshot) bool {
        return c.ink_snapshot_can_be_migrated(@ptrCast(self));
    }
};

const ValueType = enum(u3) {
    bool = c.ValueTypeBool,
    float = c.ValueTypeFloat,
    int = c.ValueTypeInt32,
    list = c.ValueTypeList,
    none = c.ValueTypeNone,
    string = c.ValueTypeString,
    uint = c.ValueTypeUint32,
};

pub const Value = union(enum) {
    bool: bool,
    uint: u32,
    int: i32,
    string: [*c]const u8,
    float: f32,
    list: ?*List,

    pub fn fromC(value: c.InkValue) Value {
        switch (value.type) {
            0 => {
                return Value{ .bool = value.unnamed_0.bool_v == 0 };
            },
            1 => {
                return Value{ .uint = value.unnamed_0.uint32_v };
            },
            2 => {
                return Value{ .int = value.unnamed_0.int32_v };
            },
            3 => {
                return Value{ .string = value.unnamed_0.string_v };
            },
            4 => {
                return Value{ .float = value.unnamed_0.float_v };
            },
            5 => {
                return Value{ .list = if (value.unnamed_0.list_v) |v_| @as(*List, @ptrCast(v_)) else null };
            },
            else => unreachable,
        }
    }

    pub fn toC(self: Value) c.InkValue {
        var value = c.InkValue{ .type = @intCast(@intFromEnum(self)) };
        switch (self) {
            .bool => |v| {
                value.unnamed_0.bool_v = @intCast(@intFromBool(v));
            },
            .uint => |v| {
                value.unnamed_0.uint32_v = v;
            },
            .int => |v| {
                value.unnamed_0.int32_v = v;
            },
            .string => |v| {
                value.unnamed_0.string_v = v;
            },
            .float => |v| {
                value.unnamed_0.float_v = v;
            },
            .list => |v| {
                value.unnamed_0.list_v = if (v) |v_| @as(*c.HInkList, @ptrCast(v_)) else null;
            },
        }
        return value;
    }
};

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
        return try cen(Runner, c.ink_story_new_runner(@ptrCast(self), @ptrCast(store)));
    }
    pub fn snapshotGlobals(self: *Story, snapshot: *const Snapshot) !*Globals {
        return try cen(Globals, c.ink_story_new_globals_from_snapshot(@ptrCast(self), @ptrCast(snapshot)));
    }
    pub fn snapshotRunner(self: *Story, snapshot: *const Snapshot, store: *Globals, runner_id: i32) !*Runner {
        return try cen(Runner, c.ink_story_new_runner_from_snapshot(@ptrCast(self), @ptrCast(snapshot), @ptrCast(store), @intCast(runner_id)));
    }
};

const Observer = c.InkObserver;

// Forces semantic analysis of every wrapper method, so a signature drift
// against the C API is caught by `zig build test` even for methods no test
// calls directly.
test "all wrapper declarations compile" {
    std.testing.refAllDecls(Story);
    std.testing.refAllDecls(Runner);
    std.testing.refAllDecls(Choice);
    std.testing.refAllDecls(ListIter);
    std.testing.refAllDecls(List);
    std.testing.refAllDecls(Globals);
    std.testing.refAllDecls(Snapshot);
    std.testing.refAllDecls(Value);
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
