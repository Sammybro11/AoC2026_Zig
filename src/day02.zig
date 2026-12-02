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
    // var total: u128 = 6; // One extra since red starts on itself
    // // All instances of color falling on itself
    // for (counts) |freq| {
    //     if (freq > 0) {
    //         total += @intCast((freq-1) * 6);
    //     }
    // }
    // // Track motion between colours
    // for (1..6) |idx| {
    //     if (counts[idx] > 0) {
    //         total += 5;
    //     } else total -= 1; // Os reduce
    // }
    
    // Optimized
    var q: u32 = 0;
    var cq: u32 = 0;
    for (counts[1..], 1..6) |present, i| {
        if (present == 0) continue;
        if (q == 0) cq = @intCast(i); // Lowest active
        q += 1;        
    }

    if (q==0) return 6 * input.len;
    return 6*input.len - 6 + cq;
}

test "Part 1" {
    const allocator = std.testing.allocator;
    try std.testing.expectEqual(@as(u128, 11), try part1(allocator, "roygbv"));
    try std.testing.expectEqual(@as(u128, 30), try part1(allocator, "vbgyor"));
    try std.testing.expectEqual(@as(u128, 35), try part1(allocator, "vvvvvv"));
}


test "Part 2" {
    const allocator = std.testing.allocator;
    try std.testing.expectEqual(@as(u128, 33), try part2(allocator, "vrvbvg"));
    try std.testing.expectEqual(@as(u128, 55), try part2(allocator, "groovyyoyo"));
    try std.testing.expectEqual(@as(u128, 103), try part2(allocator, "roygbvroygbvroygbv"));
}
