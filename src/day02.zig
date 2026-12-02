const std = @import("std");

const Waypoint = enum {
    red,
    orange,
    yellow,
    green,
    blue,
    violet,
};

pub fn part1(allocator: std.mem.Allocator, input: []const u8) !u128 {
    _ = allocator;
    
    var curr: Waypoint = .red;
    var total: u128 = 0;
    for (input) |step| {
        const next: Waypoint = switch (step) {
            'r' => Waypoint.red,
            'o' => Waypoint.orange,
            'y' => Waypoint.yellow,
            'g' => Waypoint.green,
            'b' => Waypoint.blue,
            'v' => Waypoint.violet,
            else => unreachable,
        };

        const from: u16 = @intFromEnum(curr);
        const to: u16 = @intFromEnum(next);
        if (to == from) {
            total += 6;
        } else total += @intCast((to + 6 - from) % 6);

        curr = next;
    }

    return total;
}


pub fn part2(allocator: std.mem.Allocator, input: []const u8) !u128 {
    _ = allocator;
    var counts: [6]u32 = @splat(0);
    for (input) |step| {
        switch (step) {
            'r' => counts[0] += 1,
            'o' => counts[1] += 1,
            'y' => counts[2] += 1,
            'g' => counts[3] += 1,
            'b' => counts[4] += 1,
            'v' => counts[5] += 1,
            else => unreachable,
        }
    }
    std.debug.print("{any}", .{counts});
    var total: u128 = 6; // One extra since red starts on itself
    // All instances of color falling on itself
    for (counts) |freq| {
        if (freq > 0) {
            total += @intCast((freq-1) * 6);
        }
    }
    for (1..6) |idx| {
        if (counts[idx] > 0) {
            total += 5;
        } else total -= 1;
    }
    return total;
}
