const std = @import("std");

fn MinRepeator(allocator: std.mem.Allocator, barcode: []const u8) !u32 {
    var rep_len: usize = 1;
    repeater: while (rep_len <= barcode.len) : (rep_len += 1) {
        // Create full ??...? repeater that molds to fit until breakage.
        var rep = try allocator.alloc(u8, rep_len);
        defer allocator.free(rep);
        @memset(rep, '?');
        // std.debug.print("Curr Len: {any}\n", .{rep_len});

        var start_idx: usize = 0;
        while (start_idx + rep_len <= barcode.len) : (start_idx += rep_len) {
            for (barcode[start_idx..start_idx+rep_len], 0..) |code, idx| {
                if (code == '?') continue;
                if (rep[idx] == '?') {
                    rep[idx] = code;
                    continue;
                }
                if (rep[idx] != code) continue :repeater; 
            }
            // std.debug.print("Curr Repeater: {any}\n", .{rep});
        }
        for (start_idx..barcode.len, 0..) |idx, ridx| {
            if (barcode[idx] == '?') continue;
            if (rep[ridx] == '?') {
                rep[ridx] = barcode[idx];
                continue;
            }
            if (rep[ridx] != barcode[idx]) continue :repeater; 
        } 
        return @intCast(rep_len);
    }
    return 0;
}

pub fn part1(allocator: std.mem.Allocator, input: []const u8) !u32 {
    var total: u32 = 0;
    var lines = std.mem.tokenizeAny(u8, input, "\n");
    while (lines.next()) |line| {
        total += try MinRepeator(allocator, line);
    }
    return total;
}

pub fn part2(allocator: std.mem.Allocator, input: []const u8) !u32 {
    const bigBar = try std.mem.replaceOwned(u8, allocator, input, "\n", "");
    return try MinRepeator(allocator, bigBar);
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

test "Part 2" {
    const allocator = std.testing.allocator;
    try std.testing.expectEqual(@as(u32, 0), try part1(allocator, ""));
}
