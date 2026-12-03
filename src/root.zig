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
fn csen(ptr: anytype, comptime end: std.meta.Elem(@TypeOf(ptr))) ![]std.meta.Elem(@TypeOf(ptr)) {
    return std.mem.sliceTo(ptr orelse return NullError, end);
}
/// Cast to const slice and error on null
fn ccsen(ptr: anytype, comptime end: std.meta.Elem(@TypeOf(ptr))) ![]const std.meta.Elem(@TypeOf(ptr)) {
    return std.mem.sliceTo(ptr orelse return NullError, end);
}

/// Cast pointer optional
fn co(comptime T: type, ptr: anytype) ?*T {
    return if (ptr) |ptr_| @ptrCast(ptr_) else null;
}
/// Cast const optional
fn cco(comptime T: type, ptr: anytype) ?*const T {
    return if (ptr) |ptr_| @ptrCast(ptr_) else null;
}
/// Cast to slice optional
fn cso(ptr: anytype, comptime end: std.meta.Elem(@TypeOf(ptr))) ?[]std.meta.Elem(@TypeOf(ptr)) {
    return if (ptr) |ptr_| std.mem.sliceTo(ptr_, end) else null;
}
/// Cast to const slice optional
fn ccso(ptr: anytype, comptime end: std.meta.Elem(@TypeOf(ptr))) ?[]const std.meta.Elem(@TypeOf(ptr)) {
    return if (ptr) |ptr_| std.mem.sliceTo(ptr_, end) else null;
}

/// TODO make the direct use of c.InkListIter unnecessary.
pub const ListIter = struct {
    const CSource = c.InkListIter;

    data: ?*const anyopaque = null,
    i: i32 = 0,
    single_list: i32 = 0,
    flag_name: [:0]const u8 = &.{},
    list_name: [:0]const u8 = &.{},

    pub fn toC(self: ListIter) c.InkListIter {
        return .{
            ._data = self.data,
            ._i = @intCast(self.i),
            ._single_list = @intCast(self.single_list),
            .flag_name = self.flag_name.ptr,
            .list_name = self.list_name.ptr,
        };
    }

    pub fn fromC(iter: c.InkListIter) ListIter {
        return .{
            .data = iter._data,
            .i = iter._i,
            .single_list = @intCast(iter._single_list),
            .flag_name = std.mem.sliceTo(iter.flag_name, 0),
            .list_name = std.mem.sliceTo(iter.list_name, 0),
        };
    }

    pub fn cpToC(self: *ListIter, iter: *c.InkListIter) void {
        iter._data = self.data;
        iter._i = @intCast(self.i);
        iter._single_list = @intCast(self.single_list);
        iter.flag_name = self.flag_name.ptr;
        iter.list_name = self.list_name.ptr;
    }

    /// Passing C struct due to ptr conversion difficulty.
    pub fn next(iter: *c.InkListIter) i32 {
        return @intCast(c.ink_list_iter_next(iter));
    }
};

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
    pub fn flags(self: *const List, iter: *ListIter.CSource) i32 {
        return @intCast(c.ink_list_flags(@ptrCast(self), iter));
    }
    pub fn flagsFrom(self: *const List, list_name: [:0]const u8, iter: *ListIter.CSource) i32 {
        return @intCast(c.ink_list_flags_from(@ptrCast(self), list_name.ptr, iter));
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
    pub fn text(self: *const Choice) ?[]const u8 {
        return ccso(c.ink_choice_text(@ptrCast(self)), 0);
    }
    pub fn numTags(self: *const Choice) u32 {
        return @intCast(c.ink_choice_num_tags(@ptrCast(self)));
    }
    pub fn tag(self: *const Choice, index: i32) ?[]const u8 {
        return ccso(c.ink_choice_get_tag(@ptrCast(self), @intCast(index)), 0);
    }
};

pub const ExternalFunction = fn (values: []const Value) Value;
pub const ExternalFunctionVoid = fn (values: []const Value) void;

// Note: also treats no return type as void
fn fnIsVoid(comptime function: anytype) bool {
    return if (@typeInfo(@TypeOf(function)).@"fn".return_type) |T_| (if (T_ == void) true else false) else true; //TODO return is_void on null might not be correct
}

fn ExFnWrapType(comptime function: anytype) type {
    if (fnIsVoid(function)) {
        if (@TypeOf(function) != ExternalFunctionVoid) @compileError("Function does not match signature");
        return c.InkExternalFunctionVoid;
    } else {
        if (@TypeOf(function) != ExternalFunction) @compileError("Function does not match signature");
        return c.InkExternalFunction;
    }
}

const ExternalFunctionArgLimit = 1000;
/// External function to C
pub fn exFnWrap(comptime function: anytype) ExFnWrapType(function) {
    const is_void = comptime fnIsVoid(function);
    return &struct {
        fn callback(argc: c_int, argv: [*c]const c.InkValue) callconv(.c) if (is_void) void else c.InkValue {
            var buf: [ExternalFunctionArgLimit]Value = undefined;
            var len: usize = 0;
            if (argv) |argv_| {
                const cvals: []const c.InkValue = argv_[0..@intCast(argc)];
                len = cvals.len;
                std.debug.assert(len <= buf.len);
                for (0..len) |i| {
                    buf[i] = Value.fromC(cvals[i]);
                }
            }

            if (is_void) {
                function(buf[0..len]);
            } else {
                const v: Value = function(buf[0..len]);
                return v.toC();
            }
        }
    }.callback;
}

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
    /// runner_impl.cpp: inkAssert(_output.is_empty(), "Output should be empty after getline!");
    pub fn getLine(self: *Runner) ?[]const u8 {
        return ccso(c.ink_runner_get_line(@ptrCast(self)), 0);
    }
    pub fn numTags(self: *const Runner) u32 {
        return @intCast(c.ink_runner_num_tags(@ptrCast(self)));
    }
    pub fn tag(self: *const Runner, index: i32) ?[]const u8 {
        return ccso(c.ink_runner_tag(@ptrCast(self), @intCast(index)), 0);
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
    pub fn knotTag(self: *const Runner, index: i32) ?[]const u8 {
        return ccso(c.ink_runner_knot_tag(@ptrCast(self), @intCast(index)), 0);
    }
    pub fn numGlobalTags(self: *const Runner) u32 {
        return @intCast(c.ink_runner_num_global_tags(@ptrCast(self)));
    }
    pub fn globalTag(self: *const Runner, index: i32) ?[]const u8 {
        return ccso(c.ink_runner_global_tag(@ptrCast(self), @intCast(index)), 0);
    }
    pub fn numChoices(self: *const Runner) u32 {
        return @intCast(c.ink_runner_num_choices(@ptrCast(self)));
    }
    pub fn getChoice(self: *const Runner, index: i32) ?*const Choice {
        if (index >= self.numChoices()) return null; // out of bounds (runner_impl calls inkAssert)
        return cco(Choice, c.ink_runner_get_choice(@ptrCast(self), @intCast(index)));
    }
    pub fn choose(self: *Runner, index: i32) void {
        c.ink_runner_choose(@ptrCast(self), @intCast(index));
    }
    /// lookaheadsafe: if false stop glue lookahead if encounter this function this prevents double execution of external functions but can lead to missing glues
    pub fn bindVoid(self: *Runner, fn_name: [:0]const u8, comptime callback: ExternalFunctionVoid, lookaheadsafe: bool) void {
        c.ink_runner_bind_void(@ptrCast(self), fn_name.ptr, exFnWrap(callback), @intCast(@intFromBool(lookaheadsafe)));
    }
    /// lookaheadsafe: if false stop glue lookahead if encounter this function this prevents double execution of external functions but can lead to missing glues
    pub fn bind(self: *Runner, fn_name: [:0]const u8, comptime callback: ExternalFunction, lookaheadsafe: bool) void {
        c.ink_runner_bind(@ptrCast(self), fn_name.ptr, exFnWrap(callback), @intCast(@intFromBool(lookaheadsafe)));
    }
};

const Snapshot = opaque {
    pub fn numRunners(self: *const Snapshot) u32 {
        return @intCast(c.ink_snapshot_num_runners(@ptrCast(self)));
    }
    pub fn toFile(self: *const Snapshot, filename: [:0]const u8) void {
        c.ink_snapshot_write_to_file(@ptrCast(self), filename.ptr);
    }
    pub fn getBinary(self: *const Snapshot, comptime len: usize, data: [len][]const u8) void {
        var ptrs: [len][*c]const u8 = undefined;
        var lengths: [len]usize = undefined;
        for (0..len) |i| {
            const d = data[i];
            ptrs[i] = d.ptr;
            lengths[i] = d.len;
        }
        c.ink_snapshot_get_binary(@ptrCast(self), ptrs, lengths);
    }
    pub fn canBeMigrated(self: *const Snapshot) bool {
        return c.ink_snapshot_can_be_migrated(@ptrCast(self));
    }
};

pub const ValueType = enum(u3) {
    none = c.ValueTypeNone,
    bool = c.ValueTypeBool,
    uint = c.ValueTypeUint32,
    int = c.ValueTypeInt32,
    string = c.ValueTypeString,
    float = c.ValueTypeFloat,
    list = c.ValueTypeList,
};

pub const Value = union(ValueType) {
    none: void,
    bool: bool,
    uint: u32,
    int: i32,
    string: [:0]const u8,
    float: f32,
    list: ?*List,

    pub fn fromC(value: c.InkValue) Value {
        const tag: ValueType = @enumFromInt(value.type);
        switch (tag) {
            .none => {
                return Value{ .none = {} };
            },
            .bool => {
                return Value{ .bool = value.unnamed_0.bool_v == 0 };
            },
            .uint => {
                return Value{ .uint = value.unnamed_0.uint32_v };
            },
            .int => {
                return Value{ .int = value.unnamed_0.int32_v };
            },
            .string => {
                return Value{ .string = std.mem.sliceTo(value.unnamed_0.string_v, 0) };
            },
            .float => {
                return Value{ .float = value.unnamed_0.float_v };
            },
            .list => {
                return Value{ .list = if (value.unnamed_0.list_v) |v_| @as(*List, @ptrCast(v_)) else null };
            },
        }
    }

    pub fn toC(self: Value) c.InkValue {
        const t: c_uint = @intFromEnum(self);
        switch (self) {
            .none => {
                return c.InkValue{ .type = t }; // This is probably unexpected behavior. "none" is included as a value type but is not in the C union.
            },
            .bool => |v| {
                return c.InkValue{ .type = t, .unnamed_0 = .{ .bool_v = @intCast(@intFromBool(v)) } };
            },
            .uint => |v| {
                return c.InkValue{ .type = t, .unnamed_0 = .{ .uint32_v = v } };
            },
            .int => |v| {
                return c.InkValue{ .type = t, .unnamed_0 = .{ .int32_v = v } };
            },
            .string => |v| {
                return c.InkValue{ .type = t, .unnamed_0 = .{ .string_v = v.ptr } };
            },
            .float => |v| {
                return c.InkValue{ .type = t, .unnamed_0 = .{ .float_v = v } };
            },
            .list => |v| {
                return c.InkValue{ .type = t, .unnamed_0 = .{ .list_v = if (v) |v_| @as(*c.HInkList, @ptrCast(v_)) else null } };
            },
        }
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

// // Documentation/cmake_example/main.c
// fn ink_add(argc: c_int, argv: [*c]const c.InkValue) callconv(.c) c.InkValue {
//     std.debug.assert(argc == 2);
//     std.debug.assert(argv[0].type == c.ValueTypeInt32 and argv[1].type == c.ValueTypeInt32);
//     return .{ .type = c.ValueTypeInt32, .unnamed_0 = .{ .int32_v = argv[0].unnamed_0.int32_v + argv[1].unnamed_0.int32_v } };
// }

// // Note failed command is due to the debug print.
// test "hello world" {
//     const story = try Story.fromFile("test/test.ink.bin");
//     const runner = try story.runner(null);

//     runner.bind("my_ink_function", ink_add, true);

//     const limit = 5;
//     var run: usize = 0;
//     while (run < limit) : (run += 1) {
//         while (runner.canContinue()) {
//             std.debug.print("{s}\n", .{runner.getLine().?});
//         }
//         if (runner.numChoices() == 0)
//             break;
//         for (0..runner.numChoices()) |i| {
//             std.debug.print("{}. {s}\n", .{ i, runner.getChoice(@intCast(i)).?.text().? });
//         }

//         // int id;
//         // while (scanf("%i", &id) != 1) {
//         //     printf("Failed to parse input!, try again\n");
//         // }
//     }
// }
