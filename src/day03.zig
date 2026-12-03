const std = @import("std");

pub fn part1(allocator: std.mem.Allocator, input: []const u8) !u32 {
    var total: u32 = 0;
    const grid: []const []const u8 = try createGrid(allocator, input);
    defer allocator.free(grid);
    const length = grid[0].len;
    for (0..length-1) |i| {
        for (0..length-1) |j| {
            if (grid[i][j] == '.') continue;
            const depth = if (i > j) i else j;
            for (1..length-depth) |len| {
                if (grid[i+len][j] == '.' or grid[i+len][j+len] == '.' or grid[i][j+len] == '.') continue;
                total += 1;
            }
        }
    }

    return total;
}

pub fn part2(allocator: std.mem.Allocator, input: []const u8) !u32 {
    var total: u32 = 0;
    const grid: []const []const u8 = try createGrid(allocator, input);
    defer allocator.free(grid);
    const length = grid[0].len;
    for (0..length-1) |i| {
        for (0..length-1) |j| {
            if (grid[i][j] == '.') continue;
            const depth = if (i > j) i else j;
            for (1..length-depth) |len| {
                if (grid[i+len][j] == '.' or grid[i+len][j+len] == '.' or grid[i][j+len] == '.') continue;
                total += 1;
            }
            // Construct Knight moves since each rotated vertice is knight motion
            for (1..length-depth) |x| {
                for (1..length-x) |y| {
                    // std.debug.print("{}, {}: {}, {}\n", .{i, j, x, y});
                    if (i + x < y or i < y) continue;
                    if (j + x + y >= length) continue;
                    if (grid[i+x][j+y] == '.' or grid[i+x-y][j+x+y] == '.' or grid[i-y][j+x] == '.') continue;
                    total += 1;
                    // std.debug.print("Hit\n", .{});
                }
            }
        }
    }

    return total;
}

fn createGrid(allocator: std.mem.Allocator, input: []const u8) ![]const [] const u8 {
    var grid = try allocator.alloc([]const u8, std.math.sqrt(input.len));
    errdefer grid.deinit();
    var lines = std.mem.tokenizeAny(u8, input, "\n");
    var index: usize = 0;
    while (lines.next()) |line| {
        grid[index] = line;
        index += 1;
    }
    // for (grid) |row| {
    //     std.debug.print("{s}\n", .{row});
    // }
    return grid;
}


test "Part 1" {
    const allocator = std.testing.allocator;
    const input1 = 
            \\#####
            \\#####
            \\#####
            \\#####
            \\#####
            ;
    const input2 = 
            \\#.#.#
            \\.....
            \\#.#.#
            \\.....
            \\#.#.#
            ;
    try std.testing.expectEqual(@as(u32, 30), try part1(allocator, input1));
    try std.testing.expectEqual(@as(u32, 5), try part1(allocator, input2));
}

test "Part 2" {
    const allocator = std.testing.allocator;
    try std.testing.expectEqual(@as(u32, 0), try part2(allocator, ""));
}
