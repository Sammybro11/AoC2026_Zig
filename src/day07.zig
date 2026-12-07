const std = @import("std");

const Relative = struct {
    from: []const u8,
    offset: [2]i32,
};

const Dependence = union(enum) {
    absolute: [2]i32,
    relative: Relative,
    between: [2][]const u8,
};

const Node = struct {
    id: []const u8,
    dep: Dependence,
};

fn parseLoc(text: []const u8) ![2]i32 {
    const comma = std.mem.indexOfScalar(u8, text, ',') orelse
        return error.LocParse;
    return .{
        try std.fmt.parseInt(i32, text[0..comma], 10),
        try std.fmt.parseInt(i32, text[comma+1..], 10),
    };
}

fn MapNodes(allocator: std.mem.Allocator, input: []const u8) ![]Node {
    var nodes: std.ArrayList(Node) = .empty;
    errdefer nodes.deinit(allocator);

    var hints = std.mem.tokenizeAny(u8, input, "\n");
    while (hints.next()) |hint| {
        var words = std.mem.tokenizeAny(u8, hint, " ");
        const id = words.next() orelse return error.BadHint;
        _ = words.next() orelse return error.BadHint; // Dump "is"
        
        const keyword = words.next() orelse return error.BadHint;

        // switch (words.next()) { // Can't switch on strings.
        //     "at" => error, // Location is words.next();
        //     "between" => error, // Dependence between and "between ABC and XYZ" is string 
        //     // "+123,-456" case.
        // }
        if (std.mem.eql(u8, keyword, "at")) {
            const loc = try parseLoc(words.next() orelse return error.BadHint);
            try nodes.append(allocator, .{
                .id = id,
                .dep = .{ .absolute = loc},  
            });
        } else if (std.mem.eql(u8, keyword, "between")) {
            const a = words.next() orelse return error.BadHint;
            _ = words.next() orelse return error.BadHint; // Dump and
            const b = words.next() orelse return error.BadHint;

            try nodes.append(allocator, .{
                .id = id,
                .dep = .{ .between = .{a, b}},
            });
        } else {
            const loc_offset = try parseLoc(keyword);
            _ = words.next() orelse return error.BadHint; // Dump from
            const from = words.next() orelse return error.BadHint;

            try nodes.append(allocator, .{
                .id = id,
                .dep = .{ .relative = .{.from = from, .offset = loc_offset}},
            });
        }
    }
    return nodes.toOwnedSlice(allocator);
}

fn findNode(nodes: []const Node, id: []const u8) !*const Node {
    for (nodes) |*node| {
        if (std.mem.eql(u8, node.id, id)) return node;
    }
    std.debug.print("Node {s} not found\n", .{id});
    return error.NodeNotFound;
}

fn findLocation(nodes: []const Node, node: *const Node) ![2]i32 {
    switch (node.dep) {
        .absolute => |loc| return loc,
        .relative => |rel| {
            const base = try findLocation(nodes, try findNode(nodes, rel.from));
            return .{
                base[0] + rel.offset[0],
                base[1] + rel.offset[1],
            };
        },
        .between => |btw| {
            const a = try findLocation(nodes, try findNode(nodes, btw[0]));
            const b = try findLocation(nodes, try findNode(nodes, btw[1]));
            return .{
                @divExact(a[0] + b[0], 2),
                @divExact(a[1] + b[1], 2),
            };
        }
    }
}

pub fn part1(allocator: std.mem.Allocator, input: []const u8) ![2]i32 {
    const nodes = try MapNodes(allocator, input);
    defer allocator.free(nodes);
    return findLocation(nodes, try findNode(nodes, "SHOVEL"));
}

pub fn part2(allocator: std.mem.Allocator, input: []const u8) ![2]i32 {
    const nodes = try MapNodes(allocator, input);
    defer allocator.free(nodes);
    // Gives error because node X depends on nodes which are defined twice and inversely
    // Such that,
    // X is +29,-104 from BJHC
    // DHM is +29,-104 from BJHC
        // So, BJHC is -29,-104 from DHM
        // So, X is at DHM.
    // PT is btw PTTCSG and DHM
    // PTTCSG is +58,-20 from VP
    // VN is +58,-20 from VP
        // VN is not defined anywhere else. and is same as PTTCSG
    // PT is -77,-97 from VK
    // NMJRFS is (also) -77,-97 from VK
        // NMJRFS is PT which is between PTTCSG or VN and X or DHM
    // FVRRKH is between RVR and NMJRFS
        // No other match for RVR 
    // BHCB is between NKBRN and FVRRKH
    // KJT is between FVRRKH and NKBRN
        // BHCB and KJT are same.
    // BPM is between DG and BHCB
    // DG is +25,-87 from KNFWNV
        // No other mention of KNFWNV
    // DG is -114,-227 from FDVQD
    // JKT is between BHCB and WFPT
    // It loops between doubles where X is dependent on some X and Y
    // and they are dependies of some X and Z. it's weird 
    // AAAAA I AM GONNA LOSE MY MIND
    // GAY GAY GAY GAY GAY GAY
    // ???? YOU WANT ME TO BUILD A GAUSSIAN SOLVER
    // YOUR MOM WILL BUILD THAT.

    return findLocation(nodes, try findNode(nodes, "X"));
}


test "Part 1" {
    const allocator = std.testing.allocator;
    const example =
\\A is at 10606,13707
\\B is +17,-161 from A
\\C is -91,+60 from D
\\E is at 10379,13888
\\G is +0,-0 from H
\\SHOVEL is between F and C
\\F is at 9960,13817
\\D is between E and B
;
    const eg_soln: [2]i32 = .{10185,13797};
    try std.testing.expectEqual(eg_soln, try part1(allocator, example));
}
