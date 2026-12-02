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
        2 => try runDay(@import("day02.zig"), init.io, allocator, input),
        3 => try runDay(@import("day03.zig"), init.io, allocator, input),
        4 => try runDay(@import("day04.zig"), init.io, allocator, input),
        5 => try runDay(@import("day05.zig"), init.io, allocator, input),
        6 => try runDay(@import("day06.zig"), init.io, allocator, input),
        7 => try runDay(@import("day07.zig"), init.io, allocator, input),
        8 => try runDay(@import("day08.zig"), init.io, allocator, input),
        9 => try runDay(@import("day09.zig"), init.io, allocator, input),
        10 => try runDay(@import("day10.zig"), init.io, allocator, input),
        11 => try runDay(@import("day11.zig"), init.io, allocator, input),
        12 => try runDay(@import("day12.zig"), init.io, allocator, input),
        13 => try runDay(@import("day13.zig"), init.io, allocator, input),
        14 => try runDay(@import("day14.zig"), init.io, allocator, input),
        15 => try runDay(@import("day15.zig"), init.io, allocator, input),
        16 => try runDay(@import("day16.zig"), init.io, allocator, input),
        17 => try runDay(@import("day17.zig"), init.io, allocator, input),
        18 => try runDay(@import("day18.zig"), init.io, allocator, input),
        19 => try runDay(@import("day19.zig"), init.io, allocator, input),
        20 => try runDay(@import("day20.zig"), init.io, allocator, input),
        21 => try runDay(@import("day21.zig"), init.io, allocator, input),
        22 => try runDay(@import("day22.zig"), init.io, allocator, input),
        23 => try runDay(@import("day23.zig"), init.io, allocator, input),
        24 => try runDay(@import("day24.zig"), init.io, allocator, input),
        25 => try runDay(@import("day25.zig"), init.io, allocator, input),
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
