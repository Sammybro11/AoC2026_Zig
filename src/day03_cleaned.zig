const std = @import("std");

const NotTree: u8 = '.';

pub fn part1(allocator: std.mem.Allocator, input: []const u8) !u32 {
    return countSquares(allocator, input, false);
}

pub fn part2(allocator: std.mem.Allocator, input: []const u8) !u32 {
    return countSquares(allocator, input, true);
}

fn countSquares(allocator: std.mem.Allocator, input: []const u8, 
    comptime include_tilted: bool,) !u32 {
    const grid = try createGrid(allocator, input);
    defer allocator.free(grid);
    const size = grid.len;

    var total: u32 = 0;
    for (0..size) |row| {
        for (0..size) |col| {
            if (grid[row][col] == NotTree) continue;
            const x_max = @min(size - 1 - row, size - 1 - col);

            var x: usize = 1;
            while (x <= x_max) : (x += 1) {
                // Corner C sits at (x-y, x+y) so y_max + x_loc->(col-x) = size-1
                const y_max = if (include_tilted) size - col - x - 1 else 0;
                var y: usize = 0;
                while (y <= y_max) : (y += 1) {
                    if (cornersMarked(grid, row, col, x, y)) total += 1;
                }
            }
        }
    }

    return total;
}

fn cornersMarked(
    grid: []const []const u8,
    row: usize,
    col: usize,
    x: usize,
    y: usize,
) bool {
    const da: isize = @intCast(x);
    const db: isize = @intCast(y);
    const r0: isize = @intCast(row);
    const c0: isize = @intCast(col);
    const size: isize = @intCast(grid.len);

    const offsets = [3][2]isize{
        .{ da, db },
        .{ da - db, da + db },
        .{ -db, da },
    };

    for (offsets) |o| {
        const r = r0 + o[0];
        const c = c0 + o[1];
        if (r < 0 or c < 0 or r >= size or c >= size) return false;
        if (grid[@intCast(r)][@intCast(c)] == NotTree) return false;
    }

    return true;
}

fn createGrid(allocator: std.mem.Allocator, input: []const u8) ![]const []const u8 {
    var rows: std.ArrayList([]const u8) = .empty;
    errdefer rows.deinit(allocator);

    var lines = std.mem.tokenizeAny(u8, input, "\n");
    while (lines.next()) |line| try rows.append(allocator, line);

    const grid = try rows.toOwnedSlice(allocator);
    errdefer allocator.free(grid);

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
    const input1 =
        \\#.###
        \\.##.#
        \\##.##
        \\.#.#.
        \\.##.#
    ;
    const input2 =
        \\#######
        \\#######
        \\#######
        \\#######
        \\#######
        \\#######
        \\#######
    ;
    try std.testing.expectEqual(@as(u32, 5), try part2(allocator, input1));
    try std.testing.expectEqual(@as(u32, 196), try part2(allocator, input2));
}
