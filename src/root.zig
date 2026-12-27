const std = @import("std");
pub const c = @import("clib");
const _options = @import("options");
pub const inklecate_exe = _options.inklecate_exe;
pub const inkcpp_cl_exe = _options.inkcpp_cl_exe;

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
    return std.mem.span(ptr orelse return NullError, end);
}
/// Cast to const slice and error on null
fn ccsen(ptr: anytype, comptime end: std.meta.Elem(@TypeOf(ptr))) ![]const std.meta.Elem(@TypeOf(ptr)) {
    return std.mem.span(ptr orelse return NullError, end);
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
fn cso(ptr: anytype) ?[]std.meta.Elem(@TypeOf(ptr)) {
    return if (ptr) |ptr_| std.mem.span(ptr_) else null;
}
/// Cast to const slice optional
fn ccso(ptr: anytype) ?[]const std.meta.Elem(@TypeOf(ptr)) {
    return if (ptr) |ptr_| std.mem.span(ptr_) else null;
}

/// Compiles .ink or .json files to .bin
/// An inklecate path is required for .ink file conversion
pub fn compile(allocator: std.mem.Allocator, io: std.Io, options: struct {
    path: []const u8,
    out: ?[]const u8 = null,
    inklecate: ?[]const u8 = null,
}) !void {
    var argv: std.ArrayList([]const u8) = .empty;
    defer argv.deinit(allocator);

    try argv.append(allocator, inkcpp_cl_exe);
    if (options.inklecate) |inklecate_| try argv.appendSlice(allocator, &.{ "--inklecate", inklecate_ });
    if (options.out) |out_| try argv.appendSlice(allocator, &.{ "-o", out_ });
    try argv.append(allocator, options.path); // input comes last

    var child = try std.process.spawn(io, .{ .argv = argv.items, .stdout = .ignore });
    errdefer child.kill(io);
}

pub const ListIter = struct {
    _iter: c.InkListIter = .{},

    fn toC(self: *ListIter) *c.InkListIter {
        return &self._iter;
    }
    pub fn getFlagName(self: ListIter) []const u8 {
        return ccso(self._iter.flag_name) orelse "";
    }
    pub fn getListName(self: ListIter) []const u8 {
        return ccso(self._iter.list_name) orelse "";
    }
    pub fn next(self: *ListIter) bool {
        return self.toC().next() == 1;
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
    pub fn hasFlags(self: *const List, iter: *ListIter) bool {
        return c.ink_list_flags(@ptrCast(self), iter.toC()) == 1;
    }
    pub fn hasFlagsFrom(self: *const List, list_name: [:0]const u8, iter: *ListIter) bool {
        return c.ink_list_flags_from(@ptrCast(self), list_name.ptr, iter.toC()) == 1;
    }
};

fn fnWrapInputs(fn_t: type, values: []const c.InkValue) std.meta.ArgsTuple(fn_t) {
    const params = @typeInfo(fn_t).@"fn".param_types;
    if (params.len != values.len) std.debug.panic("Function parameter count mismatch: Outer: {}, Inner: {}", .{ params.len, values.len });

    const inputs_t = std.meta.ArgsTuple(fn_t);
    var inputs: inputs_t = undefined;
    inline for (0..params.len) |i| {
        const value = Value.fromC(values[i]);
        const field_t = params[i] orelse @compileError("Function has unknown paramater type");
        if (field_t == Value) {
            inputs[i] = value;
        } else {
            // Unwrap union
            switch (@typeInfo(field_t)) {
                // Optional requires runtime value to unwrap
                .optional => |info| {
                    if (std.meta.activeTag(value) != .none) {
                        const field_value = comptime Value.init(@as(info.child, undefined));
                        if (std.meta.activeTag(field_value) != std.meta.activeTag(value)) @panic("Attempted to access inactive union value");
                        switch (field_value) {
                            .none => inputs[i] = null, // Function param type can literally be null
                            .bool => inputs[i] = value.bool,
                            .uint => inputs[i] = value.uint,
                            .int => inputs[i] = value.int,
                            .string => inputs[i] = value.string,
                            .float => inputs[i] = value.float,
                            .list => inputs[i] = value.list,
                        }
                    } else {
                        inputs[i] = null;
                    }
                },
                else => {
                    const field_value = comptime Value.init(@as(field_t, undefined));
                    if (std.meta.activeTag(field_value) != std.meta.activeTag(value)) @panic("Attempted to access inactive union value");
                    switch (field_value) {
                        .none => inputs[i] = null, // Function param type can literally be null
                        .bool => inputs[i] = value.bool,
                        .uint => inputs[i] = value.uint,
                        .int => inputs[i] = value.int,
                        .string => inputs[i] = value.string,
                        .float => inputs[i] = value.float,
                        .list => inputs[i] = value.list,
                    }
                },
            }
        }
    }
    return inputs;
}

inline fn ObserverFnWrap(comptime function: anytype) c.InkObserver {
    const fn_t = @TypeOf(function);
    switch (@typeInfo(fn_t)) {
        .@"fn" => {},
        else => @compileError("Function type was expected"),
    }
    const fn_info = @typeInfo(fn_t).@"fn";
    if (fn_info.param_types.len != 2) @compileError("Observer should have have two parameters: fn (new, old) void");

    return &struct {
        fn callback(new_value: c.InkValue, old_value: c.InkValue) callconv(.c) void {
            const inputs = fnWrapInputs(fn_t, &[_]c.InkValue{ new_value, old_value });
            @call(.auto, function, inputs);
        }
    }.callback;
}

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
    /// observer: `fn (new: Value, old: Value) void`. The old value will initially be of none type. The Value union can be unwrapped using the function signature (must be coercible), ex: `fn observer(new: i32, old: ?i32) void`.
    pub fn observe(self: *Globals, variable_name: [:0]const u8, comptime observer: anytype) void {
        c.ink_globals_observe(@ptrCast(self), variable_name.ptr, ObserverFnWrap(observer));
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
    /// Collapse a run of spaces and tabs inside a line to a single space. The default, and what the reference ink runtime does for lines.
    collapse = c.INK_WHITESPACE_COLLAPSE,
    /// Keep runs of spaces and tabs inside a line, for text laid out for a fixed width display.
    keep_runs = c.INK_WHITESPACE_KEEP_RUNS,
};

pub const Choice = opaque {
    pub fn text(self: *const Choice) []const u8 {
        return ccso(c.ink_choice_text(@ptrCast(self))) orelse "";
    }
    pub fn numTags(self: *const Choice) u32 {
        return @intCast(c.ink_choice_num_tags(@ptrCast(self)));
    }
    pub fn tag(self: *const Choice, index: i32) ?[]const u8 {
        return ccso(c.ink_choice_get_tag(@ptrCast(self), @intCast(index)));
    }
};

inline fn isFnVoid(comptime fn_t: type) bool {
    if (@typeInfo(fn_t).@"fn".return_type) |T_| {
        return switch (@typeInfo(T_)) {
            // note: including literal null return type as void
            .void, .noreturn, .null => true,
            .error_union => |info| if (info.payload == void or info.payload == noreturn or info.payload == @TypeOf(null)) true else false,
            else => false,
        };
    } else {
        @compileError("Function has unknown return type");
    }
}

fn ExFnWrapType(comptime function: anytype) type {
    const fn_t = @TypeOf(function);
    switch (@typeInfo(fn_t)) {
        .@"fn" => {},
        else => @compileError("Function type was expected"),
    }

    if (isFnVoid(fn_t)) {
        return c.InkExternalFunctionVoid;
    } else {
        return c.InkExternalFunction;
    }
}

fn exFnWrapOuput(v: anytype) Value {
    const return_t = @TypeOf(v);
    if (return_t == Value) return v;
    return switch (@typeInfo(return_t)) {
        .optional => if (v) |v_| Value.init(v_) else Value.init(null),
        else => Value.init(v),
    };
}

/// External function to C
fn ExFnWrap(comptime function: anytype) ExFnWrapType(function) {
    const fn_t = @TypeOf(function);
    const is_void = isFnVoid(fn_t);
    return &struct {
        fn callback(argc: c_int, argv: [*c]const c.InkValue) callconv(.c) if (is_void) void else c.InkValue {
            const inputs = fnWrapInputs(fn_t, argv[0..@intCast(argc)]);
            if (is_void) {
                @call(.auto, function, inputs);
            } else {
                switch (@typeInfo(@typeInfo(fn_t).@"fn".return_type.?)) {
                    .error_union => {
                        // Error unions are converted to null. This means that functions that error can set ink values to none.
                        const v = @call(.auto, function, inputs) catch null;
                        return exFnWrapOuput(v).toC();
                    },
                    else => {
                        const v = @call(.auto, function, inputs);
                        return exFnWrapOuput(v).toC();
                    },
                }
            }
        }
    }.callback;
}

pub const hash_t = c.ink_hash_t;
pub fn hashString(str: [:0]const u8) hash_t {
    return c.ink_hash_string(str.ptr);
}

pub const Runner = opaque {
    pub fn delete(self: *Runner) void {
        c.ink_runner_delete(@ptrCast(self));
    }
    pub fn setSeed(self: *Runner, seed: u32) void {
        c.ink_runner_set_rng_seed(@ptrCast(self), seed);
    }
    pub fn whitespaceMode(self: *Runner, mode: WhitespaceMode) void {
        c.ink_runner_set_whitespace_mode(@ptrCast(self), @backingInt(mode));
    }
    pub fn snapshot(self: *const Runner) !*Snapshot {
        return try cen(Snapshot, c.ink_runner_create_snapshot(@ptrCast(self)));
    }
    pub fn canContinue(self: *const Runner) bool {
        return c.ink_runner_can_continue(@ptrCast(self)) == 1;
    }
    pub fn getLine(self: *Runner) []const u8 {
        return ccso(c.ink_runner_get_line(@ptrCast(self))) orelse "";
    }
    pub fn numTags(self: *const Runner) u32 {
        return @intCast(c.ink_runner_num_tags(@ptrCast(self)));
    }
    pub fn tag(self: *const Runner, index: i32) ?[]const u8 {
        return ccso(c.ink_runner_tag(@ptrCast(self), @intCast(index)));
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
        return ccso(c.ink_runner_knot_tag(@ptrCast(self), @intCast(index)));
    }
    pub fn numGlobalTags(self: *const Runner) u32 {
        return @intCast(c.ink_runner_num_global_tags(@ptrCast(self)));
    }
    pub fn globalTag(self: *const Runner, index: i32) ?[]const u8 {
        return ccso(c.ink_runner_global_tag(@ptrCast(self), @intCast(index)));
    }
    pub fn numChoices(self: *const Runner) u32 {
        return @intCast(c.ink_runner_num_choices(@ptrCast(self)));
    }
    pub fn getChoice(self: *const Runner, index: i32) ?*const Choice {
        return cco(Choice, c.ink_runner_get_choice(@ptrCast(self), @intCast(index)));
    }
    pub fn choose(self: *Runner, index: i32) void {
        c.ink_runner_choose(@ptrCast(self), @intCast(index));
    }
    /// callback: `fn (arg1: Value, arg2: Value, ...) Value`. The Value union can be unwrapped using the function signature (must be coercible), ex: `fn intToStr(int: i32) []const u8`.
    ///
    /// lookaheadsafe: if false stop glue lookahead if encounter this function this prevents double execution of external functions but can lead to missing glues
    pub fn bind(self: *Runner, fn_name: [:0]const u8, comptime callback: anytype, lookaheadsafe: bool) void {
        if (isFnVoid(@TypeOf(callback))) {
            c.ink_runner_bind_void(@ptrCast(self), fn_name.ptr, ExFnWrap(callback), @intFromBool(lookaheadsafe));
        } else {
            c.ink_runner_bind(@ptrCast(self), fn_name.ptr, ExFnWrap(callback), @intFromBool(lookaheadsafe));
        }
    }
};

pub const Snapshot = opaque {
    pub fn fromFile(filename: [:0]const u8) !*Snapshot {
        return try cen(Snapshot, c.ink_snapshot_from_file(@ptrCast(filename)));
    }
    /// It may be required to call `free` once the memory is no longer needed, to avoid a resource leak.
    /// Note that this is not handled by `Snapshot.delete` when reading from binary data.
    pub fn fromBinary(data: [:0]const u8) !*Snapshot {
        const freeOnDestroy = false; // Zig is passing this memory in so zig must free it
        return try cen(Snapshot, c.ink_snapshot_from_binary(@ptrCast(data.ptr), data.len, freeOnDestroy));
    }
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

/// Use for runtime function overloading
pub const Value = union(ValueType) {
    none: void,
    bool: bool,
    uint: u32,
    int: i32,
    string: []const u8,
    float: f32,
    list: *List,

    /// Casts input to the Value union.
    /// `comptime_int` defaults to signed unless specified using `as(u32, ...)`.
    /// An optional will be evaluated and assigned to its inner value or none.
    pub fn init(value: anytype) Value {
        const T = @TypeOf(value);
        return switch (@typeInfo(T)) {
            .@"struct" => switch (T) {
                List => @panic("List should be a pointer"),
                else => @panic("Unexpected struct"),
            },
            .null, .void, .noreturn => Value{ .none = {} },
            .optional => if (value) |value_| Value.init(value_) else Value.init(null), // Cannot be unwrapped at comptime with runtime value
            .bool => Value{ .bool = value },
            .int => |info| switch (info.signedness) {
                .unsigned => Value{ .uint = @intCast(value) },
                .signed => Value{ .int = @intCast(value) },
            },
            .comptime_int => Value{ .int = @intCast(value) }, // Assumes signed when comptime
            .float, .comptime_float => Value{ .float = @floatCast(value) },
            .pointer => |info| switch (info.size) {
                .one => switch (@typeInfo(info.child)) {
                    .@"struct" => switch (info.child) {
                        List => Value{ .list = value },
                        else => @panic("Unexpected pointer to struct"),
                    },
                    .array => switch (@typeInfo(info.child).array.child) { // info.child is the parrent array so look at its child type
                        u8 => Value{ .string = value }, // coercion to slice
                        else => @panic("Unexpected array"),
                    },
                    else => @panic("Unexpected pointer to one"),
                },
                .slice => switch (info.child) {
                    u8 => Value{ .string = value },
                    else => @panic("Unexpected slice type"),
                },
                .many, .c => if (info.sentinel()) |end| {
                    Value{ .string = std.mem.sliceTo(value, end) };
                } else {
                    @panic("Pointer to many must have a sentinel to cast");
                },
            },
            else => @panic("Unexpected type"),
        };
    }

    fn types() []const type {
        const fields = @typeInfo(Value).@"union".fields;
        var _types: [fields.len]type = undefined;
        for (fields, 0..) |field, i| {
            _types[i] = field.type;
        }
        return _types[0..fields.len];
    }

    /// Depreciated in favor of comptime conversion check: _ = comptime Value.init(@as(return_t, undefined));
    fn intFromType(T: type) ?usize {
        return if (std.mem.find(type, Value.types(), &.{T})) |idx| idx else null;
    }

    fn fromC(value: c.InkValue) Value {
        const tag: ValueType = @fromBackingInt(@intCast(value.type));
        return switch (tag) {
            .none => Value{ .none = {} },
            .bool => Value{ .bool = value.unnamed_0.bool_v == 0 },
            .uint => Value{ .uint = value.unnamed_0.uint32_v },
            .int => Value{ .int = value.unnamed_0.int32_v },
            .string => Value{ .string = std.mem.span(value.unnamed_0.string_v) },
            .float => Value{ .float = value.unnamed_0.float_v },
            .list => Value{ .list = if (value.unnamed_0.list_v) |v_| @as(*List, @ptrCast(v_)) else unreachable },
        };
    }

    fn toC(self: Value) c.InkValue {
        const t: c_uint = @backingInt(self);
        return switch (self) {
            .none => c.InkValue{ .type = t },
            .bool => |v| c.InkValue{ .type = t, .unnamed_0 = .{ .bool_v = @intFromBool(v) } },
            .uint => |v| c.InkValue{ .type = t, .unnamed_0 = .{ .uint32_v = v } },
            .int => |v| c.InkValue{ .type = t, .unnamed_0 = .{ .int32_v = v } },
            .string => |v| c.InkValue{ .type = t, .unnamed_0 = .{ .string_v = v.ptr } },
            .float => |v| c.InkValue{ .type = t, .unnamed_0 = .{ .float_v = v } },
            .list => |v| c.InkValue{ .type = t, .unnamed_0 = .{ .list_v = @as(*c.HInkList, @ptrCast(v)) } },
        };
    }
};

pub const Story = opaque {
    pub fn fromFile(filename: [:0]const u8) !*Story {
        return try cen(Story, c.ink_story_from_file(@ptrCast(filename)));
    }
    /// It may be required to call `free` once the memory is no longer needed, to avoid a resource leak.
    /// Note that this is not handled by `Story.delete` when reading from binary data.
    pub fn fromBinary(data: [:0]const u8) !*Story {
        const freeOnDestroy = false; // Zig is passing this memory in so zig must free it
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
    pub fn globalsFromSnapshot(self: *Story, snapshot: *const Snapshot) !*Globals {
        return try cen(Globals, c.ink_story_new_globals_from_snapshot(@ptrCast(self), @ptrCast(snapshot)));
    }
    pub fn runnerFromSnapshot(self: *Story, snapshot: *const Snapshot, store: ?*Globals, runner_id: i32) !*Runner {
        return try cen(Runner, c.ink_story_new_runner_from_snapshot(@ptrCast(self), @ptrCast(snapshot), @ptrCast(store), @intCast(runner_id)));
    }
};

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
