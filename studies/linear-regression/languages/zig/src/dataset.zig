//! Numeric CSV data, stored by column.

const std = @import("std");
const Allocator = std.mem.Allocator;

pub const ParseError = error{ TooFewColumns, NoDataRows, MalformedRow };

/// A table of features and one target. The caller owns the memory and releases
/// it with `deinit`.
pub const Dataset = struct {
    /// One slice per feature.
    columns: []const []const f64,
    target: []const f64,

    pub fn deinit(self: Dataset, allocator: Allocator) void {
        for (self.columns) |column| allocator.free(column);
        allocator.free(self.columns);
        allocator.free(self.target);
    }
};

/// Parse CSV text whose last column is the target.
pub fn parse(allocator: Allocator, text: []const u8) (ParseError || Allocator.Error)!Dataset {
    var lines = std.mem.tokenizeAny(u8, text, "\r\n");
    const header = lines.next() orelse return error.TooFewColumns;
    const features = std.mem.count(u8, header, ",");
    if (features == 0) return error.TooFewColumns;

    // The target is kept as the last column until parsing is done.
    const lists = try allocator.alloc(std.ArrayList(f64), features + 1);
    defer allocator.free(lists);
    for (lists) |*list| list.* = .empty;
    errdefer for (lists) |*list| list.deinit(allocator);

    while (lines.next()) |line| {
        var fields = std.mem.splitScalar(u8, line, ',');
        for (lists) |*list| {
            const field = fields.next() orelse return error.MalformedRow;
            const value = std.fmt.parseFloat(f64, field) catch return error.MalformedRow;
            try list.append(allocator, value);
        }
        if (fields.next() != null) return error.MalformedRow;
    }
    if (lists[0].items.len == 0) return error.NoDataRows;

    const columns = try allocator.alloc([]const f64, features);
    errdefer allocator.free(columns);
    // Shrinking cannot be undone, so every step that can fail comes first.
    for (lists) |*list| list.shrinkAndFree(allocator, list.items.len);
    for (columns, lists[0..features]) |*column, list| column.* = list.items;
    return .{ .columns = columns, .target = lists[features].items };
}

test "input errors are reported" {
    const cases = [_]struct { []const u8, ParseError }{
        .{ "", error.TooFewColumns },
        .{ "a\n1\n", error.TooFewColumns },
        .{ "a,y\n", error.NoDataRows },
        .{ "a,y\n1\n", error.MalformedRow },
        .{ "a,y\n1,2,3\n", error.MalformedRow },
        .{ "a,y\n1,x\n", error.MalformedRow },
        .{ "a,y\n,2\n", error.MalformedRow },
    };
    for (cases) |case| {
        try std.testing.expectError(case[1], parse(std.testing.allocator, case[0]));
    }
}

test "a table is split into features and target" {
    const data = try parse(std.testing.allocator, "a,b,y\n1,2,3\n4,5,6\n");
    defer data.deinit(std.testing.allocator);
    try std.testing.expectEqualSlices(f64, &.{ 2, 5 }, data.columns[1]);
    try std.testing.expectEqualSlices(f64, &.{ 3, 6 }, data.target);
}
