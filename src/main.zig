const std = @import("std");
const clock = std.Io.Clock;
const dir = std.Io.Dir;

pub fn main(init: std.process.Init) !void {
    const allocator = init.arena.allocator();

    var args_it = try init.minimal.args.iterateAllocator(allocator);
    defer args_it.deinit();

    _ = args_it.next(); // Dump initial path of process
    var day: u16 = undefined;
    if (args_it.next()) |arg| {
        day = try std.fmt.parseInt(u16, arg, 10);
    } else {
        @panic("Implement Function for Today");
    }

    const input = try readInput(init.io, allocator, day);
    std.debug.print("Read input for file {d} {s}\n", .{day, input});
    switch (day) {
        1 => try runDay(@import("day01.zig"), init.io, allocator, input),
        else => return error.UnknownDay
    }

    // var i : u32 = 0;
    // while (args_it.next()) |arg| {
    //     std.debug.print("[{d}] {s}\n", .{i, arg});
    //     i += 1;
    // }
    // std.debug.print("argc={d}\n", .{i});
}

fn runDay(comptime Day: type, io: std.Io, allocator: std.mem.Allocator, input: []const u8) !void {

    const start1 = clock.Timestamp.now(io, .real);
    const p1 = try Day.part1(allocator, input);
    const t1 = clock.Timestamp.durationTo(start1, clock.Timestamp.now(io, .real));
    // -> Clock.Duration { raw: Io.Duration, clock: Clock }
    const start2 = clock.Timestamp.now(io, .real);
    const p2 = try Day.part2(allocator, input);
    const t2 = clock.Timestamp.durationTo(start2, clock.Timestamp.now(io, .real));

    std.debug.print("part1: {d}  {}\n", .{ p1, t1.raw });
    std.debug.print("part2: {d}  {}\n", .{ p2, t2.raw });
}

fn readInput(io: std.Io, allocator: std.mem.Allocator, day: u16) ![]const u8 {
    const path = try allocator.print("input/day{d:0>2}.txt", .{day});
    return dir.cwd().readFileAlloc(io, path, allocator, .limited(1<<20));
}
