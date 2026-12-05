const std = @import("std");

const Operation = enum {
    append,
    multiply,
    divide,
    replace,
    oct,
    bksp,
};

const Button = struct {
    type: Operation,
    operand1: ?u8 = null,
    operand2: ?u8 = null,
};

const ButtonError = error {
    InvalidOperation,
    OperandMissing,
};

fn mapButtons(allocator: std.mem.Allocator, input: []const u8) ![]Button {
    var ops = std.mem.tokenizeAny(u8, input, " \t\r\n");
    var buttons: std.ArrayList(Button) = .empty;
    errdefer buttons.deinit(allocator);

    while (ops.next()) |op| {
        const body = op[1 .. op.len - 1]; // strip brackets

        if (std.mem.eql(u8, body, "oct")) {
            try buttons.append(allocator, .{ .type = .oct });
        } else if (std.mem.eql(u8, body, "bksp")) {
            try buttons.append(allocator, .{ .type = .bksp });
        } else if (std.mem.indexOf(u8, body, "->")) |arrow| {
            try buttons.append(allocator, .{
                .type = .replace,
                .operand1 = try std.fmt.parseInt(u8, body[0..arrow], 10),
                .operand2 = try std.fmt.parseInt(u8, body[arrow + 2 ..], 10),
            });
        } else if (body[0] == '*') {
            try buttons.append(allocator, .{
                .type = .multiply,
                .operand1 = try std.fmt.parseInt(u8, body[1..], 10),
            });
        } else if (body[0] == '/') {
            try buttons.append(allocator, .{
                .type = .divide,
                .operand1 = try std.fmt.parseInt(u8, body[1..], 10),
            });
        } else if (std.fmt.parseInt(u8, body, 10)) |digits| {
            try buttons.append(allocator, .{
                .type = .append,
                .operand1 = digits,
            });
        } else |_| return ButtonError.InvalidOperation;
    }

    return buttons.toOwnedSlice(allocator);
}
fn applyButton(value: u32, button: Button) !u32 {
    switch (button.type) {
        .append => {
            if (button.operand1) |op1| {
                if (value != 0) {
                    return value * 10 + @as(u32,@intCast(op1));
                } else return @intCast(button.operand1.?);
            } else return ButtonError.OperandMissing;
        },
        .multiply => if (button.operand1) |_| return value * @as(u32, @intCast(button.operand1.?)) else return ButtonError.OperandMissing,
        .divide => if (button.operand1) |_| return value / @as(u32, @intCast(button.operand1.?)) else return ButtonError.OperandMissing,
        .replace => if (button.operand1 != null and button.operand2 != null) {
            var buf: [16]u8 = undefined;
            const digits = try std.mem.print(&buf, "{d}", .{value});

            var result: u32 = 0;
            for (digits) |c| {
                const digit: u8 = c - '0';
                result = result * 10 + (if (digit == button.operand1.?) button.operand2.? else @as(u32, @intCast(digit)));
            }
            return result;
        } else return ButtonError.OperandMissing,
        .oct => {
            var buf: [16]u8 = undefined;
            const digits = try std.mem.print(&buf, "{o}", .{value});
            return std.fmt.parseInt(u32, digits, 10);
        },
        .bksp => return value / 10,
    }
}

pub fn part1(allocator: std.mem.Allocator, input: []const u8) !u32 {
    const buttons = try mapButtons(allocator, input);
    defer allocator.free(buttons);
    // BFS Graph search
    var seen = std.AutoHashMap(u32, void).init(allocator); // sets in zig are hash map with void :)
    defer seen.deinit();
    try seen.put(0, {});

    var curr = std.AutoHashMap(u32, void).init(allocator);
    defer curr.deinit();
    try curr.put(0, {});

    var next = std.AutoHashMap(u32, void).init(allocator);
    defer next.deinit();

    for (0..3) |_| {
        next.clearRetainingCapacity();

        var it = curr.keyIterator();
        while (it.next()) |key| {
            for (buttons) |button| {
                const result = try applyButton(key.*, button);

                if (seen.contains(result)) continue;

                try seen.put(result, {});
                try next.put(result, {});
            }
        }

        std.mem.swap(std.AutoHashMap(u32, void), &curr, &next);
    }
    var total: u32 = 0;
    var keys = seen.keyIterator();
    while (keys.next()) |key| {
        total += key.*;
    }
    return total;
}

pub fn part2(allocator: std.mem.Allocator, input: []const u8) !u32 {
    const buttons = try mapButtons(allocator, input);
    defer allocator.free(buttons);
    // BFS Graph search
    var seen = std.AutoHashMap(u32, void).init(allocator); // sets in zig are hash map with void :)
    defer seen.deinit();
    try seen.put(0, {});

    var curr = std.AutoHashMap(u32, void).init(allocator);
    defer curr.deinit();
    try curr.put(0, {});

    var next = std.AutoHashMap(u32, void).init(allocator);
    defer next.deinit();

    var new_counts: u32 = 1; // If no new seen then finished.
    while (new_counts != 0) {
        next.clearRetainingCapacity();
        new_counts = 0;

        var it = curr.keyIterator();
        while (it.next()) |key| {
            for (buttons) |button| {
                const result = try applyButton(key.*, button);
                if (result > 9999) continue;

                if (seen.contains(result)) continue;

                try seen.put(result, {});
                try next.put(result, {});
                new_counts += 1;
            }
        }

        std.mem.swap(std.AutoHashMap(u32, void), &curr, &next);
    }
    var total: u32 = 0;
    var keys = seen.keyIterator();
    while (keys.next()) |key| {
        // std.debug.print("{d} ", .{key.*});
        total += key.*;
    }
    return total;
}


test "Part 1" {
    const allocator = std.testing.allocator;
    try std.testing.expectEqual(@as(u32, 4268), try part1(allocator, "[9] [*9] [/2] [1->9] [oct] [bksp]"));
}

test "Part 2" {
    const allocator = std.testing.allocator;
    try std.testing.expectEqual(@as(u32, 35332647), try part2(allocator, "[9] [*9] [/2] [1->9] [oct] [bksp]"));
}
