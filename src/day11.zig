const std = @import("std");

const Kind = enum { add, flip };
const Cmp = enum { lt, gt };
const Cond = struct { op: Cmp, limit: i64 };
const Instruction = struct { kind: Kind, value: i64, cond: ?Cond = null };

fn parseLine(line: []const u8) !Instruction {
    var it = std.mem.tokenizeScalar(u8, line, ' ');
    if (!std.mem.eql(u8, it.next() orelse return error.BadLine, "acc")) return error.BadLine;
    if (!std.mem.eql(u8, it.next() orelse return error.BadLine, "=")) return error.BadLine;

    const first = it.next() orelse return error.BadLine;
    const op = it.next() orelse return error.BadLine;
    const second = it.next() orelse return error.BadLine;

    var instr: Instruction = undefined;
    if (std.mem.eql(u8, first, "acc")) {
        // acc = acc + N  (also accept acc - N)
        const v = try std.fmt.parseInt(i64, second, 10);
        instr = .{ .kind = .add, .value = if (std.mem.eql(u8, op, "+")) v else if (std.mem.eql(u8, op, "-")) -v else return error.BadLine };
    } else {
        // acc = N - acc
        if (!std.mem.eql(u8, op, "-") or !std.mem.eql(u8, second, "acc")) return error.BadLine;
        instr = .{ .kind = .flip, .value = try std.fmt.parseInt(i64, first, 10) };
    }

    if (it.next()) |if_kw| {
        if (!std.mem.eql(u8, if_kw, "if")) return error.BadLine;
        if (!std.mem.eql(u8, it.next() orelse return error.BadLine, "acc")) return error.BadLine;
        const cmp = it.next() orelse return error.BadLine;
        instr.cond = .{
            .op = if (std.mem.eql(u8, cmp, "<")) .lt else if (std.mem.eql(u8, cmp, ">")) .gt else return error.BadLine,
            .limit = try std.fmt.parseInt(i64, it.next() orelse return error.BadLine, 10),
        };
    }
    if (it.next() != null) return error.BadLine;
    return instr;
}

pub fn part1(allocator: std.mem.Allocator, input: []const u8) !i64 {
    var instrs: std.ArrayList(Instruction) = .empty;
    defer instrs.deinit(allocator);
    var lines = std.mem.tokenizeAny(u8, input, "\n");
    while (lines.next()) |line| {
        try instrs.append(allocator, try parseLine(line));
    }
    var acc: i64 = 2026;
    for (instrs.items) |ins| {
        const run = if (ins.cond) |cond| switch (cond.op) {
            .lt => acc < cond.limit,
            .gt => acc > cond.limit,
        } else true;
        if (!run) continue;
        acc = switch (ins.kind) {
            .add => acc + ins.value,
            .flip => ins.value - acc,
        };
    }
    return acc;
}

const State = struct { len: usize, curr: i64 };

fn reverseInstrs(curr: i64, instrs: []const Instruction, loc_ids: *std.AutoHashMap(i64, void), seen: *std.AutoHashMap(State, void)) !void {
    if (instrs.len == 0) {
        try loc_ids.put(curr, {});
        return;
    }
    const visited = try seen.getOrPut(.{ .len = instrs.len, .curr = curr });
    if (visited.found_existing) return;

    const ins = instrs[0];
    if (ins.cond) |cond| {
        if (cond.op == .lt) {
            // operation on x => curr if x < cond.limit
            // operation can be add or flip
            // if add then x + <int> = 2026
            // two ways to get this,
            // What value lt cond.limit would give curr?
            // when acted by current instruction
            const prev = switch (ins.kind) {
                .add => curr - ins.value,
                .flip => ins.value - curr,
            };
            if (prev < cond.limit) {
                try reverseInstrs(prev, instrs[1..], loc_ids, seen);
            }
            if (curr >= cond.limit) {
                try reverseInstrs(curr, instrs[1..], loc_ids, seen);
            }
        } else if (cond.op == .gt) {
            // Same logic as .lt, but reversed
            const prev = switch (ins.kind) {
                .add => curr - ins.value,
                .flip => ins.value - curr,
            };
            if (prev > cond.limit) {
                try reverseInstrs(prev, instrs[1..], loc_ids, seen);
            }
            if (curr <= cond.limit) {
                try reverseInstrs(curr, instrs[1..], loc_ids, seen);
            }
        }
    } else {
        // Do reverse of current instruction
        const prev = switch (ins.kind) {
            .add => curr - ins.value,
            .flip => ins.value - curr,
        };
        try reverseInstrs(prev, instrs[1..], loc_ids, seen);
    }
}

pub fn part2(allocator: std.mem.Allocator, input: []const u8) !u32 {
    var instrs: std.ArrayList(Instruction) = .empty;
    defer instrs.deinit(allocator);
    var lines = std.mem.tokenizeAny(u8, input, "\n");
    while (lines.next()) |line| {
        try instrs.append(allocator, try parseLine(line));
    }
    std.mem.reverse(Instruction, instrs.items);
    // Set containing location IDs to 2026
    var loc_ids = std.AutoHashMap(i64, void).init(allocator);
    defer loc_ids.deinit();
    var seen = std.AutoHashMap(State, void).init(allocator);
    defer seen.deinit();

    const acc: i64 = 2026;
    try reverseInstrs(acc, instrs.items, &loc_ids, &seen);
    return loc_ids.count();
}

test "Example" {
    const allocator = std.testing.allocator;
    const input =
        \\acc = acc + 48 if acc < 460
        \\acc = 1538 - acc
        \\acc = 2109 - acc if acc > 1055
        \\acc = acc + 513
        \\acc = acc + -8 if acc > 1554
        \\acc = 3937 - acc
        \\acc = 4773 - acc if acc > 2385
        \\acc = acc + 1 if acc > 2380
        \\acc = 4765 - acc if acc < 2382
        \\acc = acc + -1 if acc < 2384
        \\acc = 4769 - acc if acc < 2385
        \\acc = acc + -359
    ;
    try std.testing.expectEqual(@as(i64, 3545), try part1(allocator, input));
    try std.testing.expectEqual(@as(u32, 40), try part2(allocator, input));
}
