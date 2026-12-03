const std = @import("std");

pub fn part1(allocator: std.mem.Allocator, input: []const u8) !u32 {
    _ = allocator;
    std.debug.print("Part 1: Input is {s}\n", .{input});
    return 0;
}

pub fn part2(allocator: std.mem.Allocator, input: []const u8) !u32 {
    _ = allocator;
    std.debug.print("Part 1: Input is {s}\n", .{input});
    return 0;
}


test "Part 1" {
    const allocator = std.testing.allocator;
    try std.testing.expectEqual(@as(u32, 0), try part1(allocator, ""));
}

test "Part 2" {
    const allocator = std.testing.allocator;
    try std.testing.expectEqual(@as(u32, 0), try part1(allocator, ""));
}
