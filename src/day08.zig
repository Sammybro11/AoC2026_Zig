const std = @import("std");

pub fn part1(allocator: std.mem.Allocator, input: []const u8) ![]u8 {
    var lines = std.mem.tokenizeAny(u8, input, " \n");
    _ = lines.next() orelse return error.BadInput; // Dump "Seed:"
    const seed = lines.next() orelse return error.BadInput; // Set up seed
    _ = lines.next() orelse return error.BadInput; // Dump "Password Start:"
    _ = lines.next() orelse return error.BadInput;
    const start: usize = try std.fmt.parseInt(usize, lines.next() orelse return error.BadInput, 10);
    _ = lines.next() orelse return error.BadInput; // Dump "Password Length:"
    _ = lines.next() orelse return error.BadInput;
    const length: usize = try std.fmt.parseInt(usize, lines.next() orelse return error.BadInput, 10);

    var password: std.ArrayList(u8) = .empty;
    defer password.deinit(allocator);

    try password.appendSlice(allocator, seed);
    var curr: usize = 1;
    while (password.items.len <= start + length) {
        // std.debug.print("{s}\n", .{password.items});
        const append: []u8 = try allocator.dupe(u8, password.items[curr - 1 .. 2 * curr - 1]);
        std.mem.reverse(u8, append);
        try password.appendSlice(allocator, append);
        allocator.free(append);
        curr += 1;
    }

    const pass = try allocator.dupe(u8, password.items[start - 1 .. start + length - 1]);
    std.debug.print("Part1: {s}\n", .{pass });
    return pass;
}

// Find password length at kth append
fn findPassLen(seed_len: usize, append_iter: usize) usize {
    return seed_len + append_iter * (append_iter + 1) / 2;
}

// repeat:
//     if k == 0: answer = seed[i]; done
//
//     if i < L(k-1):        # this index predates the block
//         k -= 1            # i unchanged
//     else:                 # this index IS inside the block
//         j  = i - L(k-1)   # position in the block
//         i  = 2k-2-j       # where the block copied it from
//         k -= 1
fn findChar(seed: []const u8, target: usize, append_iter: usize) u8 {
    var idx = target;
    var appends = append_iter;
    while (appends > 0) : (appends -= 1) {
        const prev_block: usize = findPassLen(seed.len, appends - 1);
        if (idx < prev_block) continue;
        const inblock_idx = idx - prev_block;
        idx = 2 * appends - 2 - inblock_idx; // Flipped inblock_idx copied from idx now
    }
    return seed[idx];
}

pub fn part2(allocator: std.mem.Allocator, input: []const u8) ![]u8 {
    var lines = std.mem.tokenizeAny(u8, input, " \n");
    _ = lines.next() orelse return error.BadInput; // Dump "Seed:"
    const seed = lines.next() orelse return error.BadInput; // Set up seed
    _ = lines.next() orelse return error.BadInput; // Dump "Password Start:"
    _ = lines.next() orelse return error.BadInput;
    const start: usize = try std.fmt.parseInt(usize, lines.next() orelse return error.BadInput, 10);
    _ = lines.next() orelse return error.BadInput; // Dump "Password Length:"
    _ = lines.next() orelse return error.BadInput;
    const length: usize = try std.fmt.parseInt(usize, lines.next() orelse return error.BadInput, 10);
    const true_start = start + 100000000000000;


    var append_iter: usize = 0;
    var password_len: usize = 5;
    while (password_len < true_start + length) : (append_iter += 1) {
        password_len += append_iter;
    }
    // Find max block appends to cover whole seed.

    var pass: std.ArrayList(u8) = .empty;
    defer pass.deinit(allocator);
    for (true_start - 1..true_start + length - 1) |idx| {
        try pass.append(allocator, findChar(seed, idx, append_iter));
    }
    std.debug.print("Part2: {s}\n", .{pass.items});
    return pass.toOwnedSlice(allocator);
}

test "Part 1" {
    const allocator = std.testing.allocator;
    const input =
        \\Seed: abcde
        \\Password start: 60
        \\Password length: 8
    ;
    const output = try part1(allocator, input);
    defer allocator.free(output);
    try std.testing.expectEqualStrings("dceacbed", output);
}

test "Part 2" {
    const allocator = std.testing.allocator;
    const input =
        \\Seed: abcde
        \\Password start: 60
        \\Password length: 8
    ;
    const output = try part2(allocator, input);
    defer allocator.free(output);
    try std.testing.expectEqualStrings("edebcaac", output);
}
