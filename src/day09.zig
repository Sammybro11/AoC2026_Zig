const std = @import("std");

const path = enum {
    blocked,
    full,
    open,
};

fn mapBoard(allocator: std.mem.Allocator, input: []const u8) ![][]u8 {
    var lines = std.mem.tokenizeScalar(u8, input, '\n');
    var board: std.ArrayList([]u8) = .empty;
    errdefer board.deinit(allocator);
    while (lines.next()) |line| {
        const row = try allocator.alloc(u8, line.len);
        @memcpy(row, line);
        try board.append(allocator, row);
    }
    return board.toOwnedSlice(allocator);
}

fn costBoard(board: [][]u8) u64 {
    var cost: u64 = 0;
    for (board, 0..) |row, row_index| {
        for (row, 0..) |cell, cell_index| {
            var base_cost: u64 = undefined;
            switch (cell) {
                '|' => base_cost = 2,
                '-' => base_cost = 3,
                'F' => base_cost = 5,
                '7' => base_cost = 7,
                'L' => base_cost = 11,
                'J' => base_cost = 13,
                '.', '#' => continue,
                else => {
                    std.debug.print("Unexpected cell: {c}\n", .{cell});
                    unreachable;
                },
            }
            cost += base_cost * (1 + row_index + cell_index * 1000);
        }
    }
    return cost;
}

fn fillBoard(board: [][]u8) void {
    var traces_added: u32 = 0;
    const width = board[0].len;
    const height = board.len;
    while (true) {
        traces_added = 0;
        for (board, 0..) |row, row_index| {
            for (row, 0..) |cell, cell_index| {
                switch (cell) {
                    '|', '-', 'F', '7', 'L', 'J', '#' => continue,
                    '.' => {
                        var left = path.open;
                        var up = path.open;
                        var right = path.open;
                        var down = path.open;
                        if (row_index == 0) {
                            up = path.blocked;
                        } else {
                            switch (board[row_index - 1][cell_index]) {
                                '|', 'F', '7' => up = path.full,
                                '#', '-', 'L', 'J' => up = path.blocked,
                                '.' => up = path.open,
                                else => {
                                    std.debug.print("Unexpected cell: {c}\n", .{cell});
                                    unreachable;
                                },
                            }
                        }
                        if (row_index == height - 1) {
                            down = path.blocked;
                        } else {
                            switch (board[row_index + 1][cell_index]) {
                                '|', 'L', 'J' => down = path.full,
                                '#', '-', 'F', '7' => down = path.blocked,
                                '.' => down = path.open,
                                else => {
                                    std.debug.print("Unexpected cell: {c}\n", .{cell});
                                    unreachable;
                                },
                            }
                        }
                        if (cell_index == 0) {
                            left = path.blocked;
                        } else {
                            switch (board[row_index][cell_index - 1]) {
                                '-', 'L', 'F' => left = path.full,
                                '#', '|', 'J', '7' => left = path.blocked,
                                '.' => left = path.open,
                                else => {
                                    std.debug.print("Unexpected cell: {c}\n", .{cell});
                                    unreachable;
                                },
                            }
                        }
                        if (cell_index == width - 1) {
                            right = path.blocked;
                        } else {
                            switch (board[row_index][cell_index + 1]) {
                                '-', 'J', '7' => right = path.full,
                                '.' => right = path.open,
                                '#', '|', 'L', 'F' => right = path.blocked,
                                else => {
                                    std.debug.print("Unexpected cell: {c}\n", .{cell});
                                    unreachable;
                                },
                            }
                        }
                        if (left == path.blocked and right == path.blocked or up == path.full and down == path.full) {
                            board[row_index][cell_index] = '|';
                        } else if (up == path.blocked and down == path.blocked or left == path.full and right == path.full) {
                            board[row_index][cell_index] = '-';
                        } else if (up == path.blocked and left == path.blocked or right == path.full and down == path.full) {
                            board[row_index][cell_index] = 'F';
                        } else if (up == path.blocked and right == path.blocked or left == path.full and down == path.full) {
                            board[row_index][cell_index] = '7';
                        } else if (down == path.blocked and left == path.blocked or up == path.full and right == path.full) {
                            board[row_index][cell_index] = 'L';
                        } else if (down == path.blocked and right == path.blocked or up == path.full and left == path.full) {
                            board[row_index][cell_index] = 'J';
                        } else continue;
                        traces_added += 1;
                    },
                    else => {
                        std.debug.print("Unexpected cell: {c}\n", .{cell});
                        unreachable;
                    },
                }
            }
        }
        if (traces_added == 0) {
            return;
        }
    }
}

pub fn part1(allocator: std.mem.Allocator, input: []const u8) !u64 {
    const board = try mapBoard(allocator, input);
    defer {
        for (board) |row| {
            allocator.free(row);
        }
        allocator.free(board);
    }
    fillBoard(board);
    return costBoard(board);
}

pub fn part2(allocator: std.mem.Allocator, input: []const u8) !u64 {
    const board = try mapBoard(allocator, input);
    defer {
        for (board) |row| {
            allocator.free(row);
        }
        allocator.free(board);
    }
    fillBoard(board);
    // Fill in wires on . based on single circuit.
    // TODO: Build DFS
    return costBoard(board);
}

test "Part 1" {
    const allocator = std.testing.allocator;
    const input =
        \\..........
        \\.|.F..|...
        \\..|....-..
        \\...L.F-..J
        \\L...#...-.
        \\.....-...|
        \\..7#L..|..
        \\|.........
        \\..||..-.-.
        \\..........
    ;
    try std.testing.expectEqual(@as(u64, 1853455), try part1(allocator, input));
}

test "Part 2" {
    const allocator = std.testing.allocator;
    const input =
        \\..........
        \\.|.F..|...
        \\..|....-..
        \\...L.F-..J
        \\L...#...-.
        \\.....-...|
        \\..7#L..|..
        \\|.........
        \\..||..-.-.
        \\..........
    ;
    try std.testing.expectEqual(@as(u64, 2663193), try part1(allocator, input));
}
