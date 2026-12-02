const std = @import("std");

pub fn part1(allocator: std.mem.Allocator, input: []const u8) !u128 {
    var counts = try MapIt(allocator, input);
    defer counts.deinit();
    var top_keys: [3]u32 = @splat(0);
    var top_values: [3]u32 = @splat(0);

    var iter = counts.iterator();
    while (iter.next()) |entry| {
        var slot: usize = 0;
        for (top_values, 0..) |tval, i| {
            if (tval < top_values[slot]) slot = i;
        }

        if (entry.value_ptr.* > top_values[slot]) {
            top_values[slot] = entry.value_ptr.*;
            top_keys[slot] = entry.key_ptr.*;
        }
    }
    
    var prod: u128 = 1;
    for (top_keys) |key| prod *= @intCast(key);
    return prod;
}

pub fn part2(allocator: std.mem.Allocator, input: []const u8) !u128 {
    var counts = try MapIt(allocator, input);
    defer counts.deinit();
    var top_keys: [3]u32 = undefined;
    var top_values: [3]u32 = @splat(std.math.maxInt(u32));

    var iter = counts.iterator();
    while (iter.next()) |entry| {
        var slot: usize = 0;
        for (top_values, 0..) |tval, i| {
            if (tval > top_values[slot]) slot = i;
        }

        if (entry.value_ptr.* < top_values[slot]) {
            top_values[slot] = entry.value_ptr.*;
            top_keys[slot] = entry.key_ptr.*;
        }
    }
    
    var prod: u128 = 1;
    for (top_keys) |key| prod *= @intCast(key);
    return prod;
}

// Hash Map Jonah Tech would be proud
fn MapIt(allocator: std.mem.Allocator, input: []const u8) !std.AutoHashMap(u32, u32) {
    var counts = std.AutoHashMap(u32, u32).init(allocator);
    errdefer counts.deinit();
    var lines = std.mem.tokenizeAny(u8, input, "\n");
    while (lines.next()) |line| {
        const num: u32 = try std.fmt.parseInt(u32, line, 10);
        const entry = try counts.getOrPut(num);
        if (!entry.found_existing){
            entry.value_ptr.* = 0;
        }
        entry.value_ptr.* += 1;

    }

    return counts;
}
