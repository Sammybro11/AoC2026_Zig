const std = @import("std");

fn minRepeator(barcode: []const u8) !u32 {
    if (barcode.len == 0) return 0;
    var rep_len: usize = 1;

    repeater: while (rep_len <= barcode.len) : (rep_len += 1) {
        // Create full ??...? repeater that molds to fit until breakage.
        var phase_idx: usize = 0;
        while (phase_idx < rep_len) : (phase_idx += 1) {
            var rep: u8 = '?';
            var jump_idx: usize = phase_idx;
            while (jump_idx < barcode.len) : (jump_idx += rep_len) {
                if (barcode[jump_idx] == '?') continue;
                if (rep == '?') rep = barcode[jump_idx] else if (rep != barcode[jump_idx]) continue :repeater;
            }
        }
        return @intCast(rep_len);
    }
    unreachable;
}

pub fn part1(allocator: std.mem.Allocator, input: []const u8) !u32 {
    _ = allocator;
    var total: u32 = 0;
    var lines = std.mem.tokenizeAny(u8, input, "\n");
    while (lines.next()) |line| {
        total += try minRepeator(line);
    }
    return total;
}

pub fn part2(allocator: std.mem.Allocator, input: []const u8) !u32 {
    const bigBar = try std.mem.replaceOwned(u8, allocator, input, "\n", "");
    defer allocator.free(bigBar);
    return try minRepeator(bigBar);
}

test "Part 1" {
    const allocator = std.testing.allocator;
    const example1 =
        \\rgbrgbrgbr
        \\?rv
        \\o??v???y
        \\??bg?v??
        \\??b?????
        \\???
    ;
    try std.testing.expectEqual(@as(u32, 16), try part1(allocator, example1));
}

test "minRepeater" {
    try std.testing.expectEqual(@as(usize, 0), try minRepeator(""));
    try std.testing.expectEqual(@as(usize, 5), try minRepeator("o??v???y"));
    try std.testing.expectEqual(@as(usize, 1), try minRepeator("??b?????"));
    try std.testing.expectEqual(@as(usize, 2), try minRepeator("?rv"));
    try std.testing.expectEqual(@as(usize, 3), try minRepeator("rgbrgbrgbr"));
    try std.testing.expectEqual(@as(usize, 4), try minRepeator("??bg?v??"));
    try std.testing.expectEqual(@as(usize, 16), try minRepeator("rro???g?g?????r???????g???yy?v?o???vb?g???y??v?or????r?o????????r??v?r"));
}
