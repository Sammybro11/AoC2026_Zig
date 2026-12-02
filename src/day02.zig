const std = @import("std");

const Waypoint = enum {
    red,
    orange,
    yellow,
    green,
    blue,
    violet,
};

fn stepColor(step: u8) Waypoint {
    return switch (step) {
        'r' => .red,
        'o' => .orange,
        'y' => .yellow,
        'g' => .green,
        'b' => .blue,
        'v' => .violet,
        else => unreachable,
    };
}

pub fn part1(allocator: std.mem.Allocator, input: []const u8) !u128 {
    _ = allocator;
    
    var curr: Waypoint = .red;
    var total: u128 = 0;
    for (input) |step| {
        const next: Waypoint = stepColor(step);
        // Cool Feature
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
        counts[@intFromEnum(stepColor(step))] += 1;
    }
    // std.debug.print("{any}", .{counts});
    var total: u128 = 6; // One extra since red starts on itself
    // All instances of color falling on itself
    for (counts) |freq| {
        if (freq > 0) {
            total += @intCast((freq-1) * 6);
        }
    }
    // Track motion between colours
    for (1..6) |idx| {
        if (counts[idx] > 0) {
            total += 5;
        } else total -= 1; // Os reduce
    }
    return total;
}
