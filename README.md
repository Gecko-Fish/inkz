Zig wrapper for [inkcpp](https://github.com/JBenda/inkcpp.git)

### Compiling .ink files
`.ink` files cannot be read directly. [inklecate](https://github.com/inkle/ink/releases) converts `.ink` -> `.json`. Inkcpp compiler converts `.json` -> `.bin`.
You can find inklecate and the commandline compiler in [inkcpp releases](https://github.com/JBenda/inkcpp/releases) as "{os}-cl.zip".

`zig build inkcpp_cl -Dinkfile="<path to .json>"` compiles .json files to .bin without any other dependencies.

`zig build inkcpp_cl -Dinklecate="<path>" -Dinkfile="<path to .ink or .json>"` compiles either kind to .bin with inklecate.

`-Dinkout="<path.bin>"` optionally sets the ouput path.

`zig build inkcpp_cl -- --inklecate "<path>" "<path to .ink or .json>"` Here `--` is used to pass arguments directly to inkcpp_cl. The input file is always the last argument. This does not support file change detection as zig build arguments do.

Note: adding `-Dinklecate="<path>"` will set `@import("inkz").inklecate_exe` so that it remains accessible from the module. This is relevant for the compile utility function.

### Tests
- Tests closely follow `inkcpp/inkcpp_c/tests`.
- Tested with Zig 0.17.1

Compile and run tests:
```bash
zig build -Dinklecate="<path>\inklecate.exe" test
```

### Getting started
- See tests on this repo for more example usage.
- Refer to [inkcpp](https://github.com/JBenda/inkcpp.git) for usage and features.

build.zig:
```zig
pub fn build(b: *std.Build) void {
    const exe = b.addExecutable(.{ ... });

    const inkz_dep = b.dependency("inkz", .{});
    const inkz = inkz_dep.module("inkz");
    exe.root_module.addImport("inkz", inkz);
}
```

### Example
This example is based on `Documentation/cmake_example/main.c`

hello_world.ink:
```ink
EXTERNAL my_ink_function(a,b)

Hello world!
*	Hello back!
	Nice to hear from you!
* 	Bye
	BTW 3 + 5 = {my_ink_function(3,5)}
-> END
```

Compile file:
```
zig build inkcpp_cl -Dinklecate="<path to inklecate>" -Dinkfile="<path to hello_world.ink>"
```

zig:
```zig
const std = @import("std");
const ink = @import("inkz");

const EXAMPLE_PATH = "<path to hello_world.bin>";

/// https://zig.guide/standard-library/readers-and-writers/
/// Only meant to be called once for the example
fn scan(io: std.Io, id: *i32) !bool {
    var stdout_buf: [1024]u8 = undefined;
    var stdout_writer = std.Io.File.stdout().writer(io, &stdout_buf);
    const stdout: *std.Io.Writer = &stdout_writer.interface;

    var stdin_buf: [1024]u8 = undefined;
    var stdin_reader = std.Io.File.stdin().reader(io, &stdin_buf);
    const stdin: *std.Io.Reader = &stdin_reader.interface;

    try stdout.writeAll("Choose: ");
    try stdout.flush();

    const bare_line = try stdin.takeDelimiter('\n') orelse unreachable;
    const line = std.mem.trim(u8, bare_line, "\r");

    id.* = std.fmt.parseInt(i32, line, 0) catch return false;
    return true;
}

// // Overloaded callback
// fn ink_add(v1: ink.Value, v2: ink.Value) ink.Value {
//     std.debug.assert(std.meta.activeTag(v1) == .int and std.meta.activeTag(v2) == .int);
//     return .{ .int = v1.int + v2.int };
// }

// Unwrapped callback
fn ink_add(v1: i32, v2: i32) i32 {
    return v1 + v2;
}

fn example(io: std.Io) !void {
    const story = try ink.Story.fromFile(EXAMPLE_PATH);
    const runner = try story.runner(null);

    runner.bind("my_ink_function", ink_add, true);

    while (true) {
        while (runner.canContinue()) {
            std.debug.print("{s}\n", .{runner.getLine()});
        }
        if (runner.numChoices() == 0)
            break;
        for (0..runner.numChoices()) |i| {
            std.debug.print("{}. {s}\n", .{ i, runner.getChoice(@intCast(i)).?.text() });
        }

        var id: i32 = 0;
        while (!(try scan(io, &id))) {
            std.debug.print("Failed to parse input!, try again\n", .{});
        }
        runner.choose(id);
    }
}
```

Write 0 and press enter produces:
>Hello back!
>
>Nice to hear from you!

Write 1 and press enter produces:
>Bye
>
>BTW 3 + 5 = 8