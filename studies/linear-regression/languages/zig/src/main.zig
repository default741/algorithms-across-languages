//! Command line program; see shared/SPEC.md.

const std = @import("std");
const Io = std.Io;
const dataset = @import("dataset.zig");
const Model = @import("regression.zig").Model;

/// The largest input file the program accepts, in bytes.
const max_file_size = 1 << 30;

const Options = struct {
    path: []const u8,
    epochs: u32 = 500,
    learning_rate: f64 = 0.1,
    warmup: u32 = 0,
    repeats: u32 = 1,

    fn parse(args: []const [:0]const u8) !Options {
        if (args.len < 2 or args.len > 6) return error.WrongArgumentCount;
        var options: Options = .{ .path = args[1] };
        if (args.len > 2) options.epochs = try std.fmt.parseInt(u32, args[2], 10);
        if (args.len > 3) options.learning_rate = try std.fmt.parseFloat(f64, args[3]);
        if (args.len > 4) options.warmup = try std.fmt.parseInt(u32, args[4], 10);
        if (args.len > 5) options.repeats = try std.fmt.parseInt(u32, args[5], 10);
        if (!(options.learning_rate > 0) or options.repeats == 0) return error.InvalidOption;
        return options;
    }
};

pub fn main(init: std.process.Init) !void {
    const arena = init.arena.allocator();
    const args = try init.minimal.args.toSlice(arena);
    const options = Options.parse(args) catch {
        std.debug.print("usage: {s} DATA.csv [EPOCHS] [LEARNING_RATE] [WARMUP] [REPEATS]\n", .{args[0]});
        std.process.exit(1);
    };
    run(init.gpa, init.io, options) catch |err| {
        std.debug.print("{s}: {s}\n", .{ options.path, @errorName(err) });
        std.process.exit(1);
    };
}

fn run(allocator: std.mem.Allocator, io: Io, options: Options) !void {
    const text = try Io.Dir.cwd().readFileAlloc(io, options.path, allocator, .limited(max_file_size));
    defer allocator.free(text);
    const data = try dataset.parse(allocator, text);
    defer data.deinit(allocator);

    const times = try allocator.alloc(i96, options.repeats);
    defer allocator.free(times);
    var model: ?Model = null;
    defer if (model) |fitted| fitted.deinit(allocator);
    for (0..options.warmup + options.repeats) |i| {
        if (model) |previous| previous.deinit(allocator);
        model = null;
        const start = Io.Timestamp.now(io, .awake);
        model = try Model.fit(allocator, data, options.epochs, options.learning_rate);
        const elapsed = start.durationTo(Io.Timestamp.now(io, .awake));
        if (i >= options.warmup) times[i - options.warmup] = elapsed.nanoseconds;
    }

    const fitted = model.?;
    const metrics = fitted.evaluate(data);
    var buffer: [4096]u8 = undefined;
    var stdout: Io.File.Writer = .init(.stdout(), io, &buffer);
    try std.json.Stringify.value(.{
        .rows = data.target.len,
        .features = data.columns.len,
        .weights = fitted.weights,
        .bias = fitted.bias,
        .rmse = metrics.rmse,
        .r2 = metrics.r2,
        .train_ns = times,
    }, .{}, &stdout.interface);
    try stdout.interface.writeByte('\n');
    try stdout.interface.flush();
}

test {
    _ = dataset;
    _ = @import("regression.zig");
}

test "the shared data gives the expected results" {
    const allocator = std.testing.allocator;
    // Tests run from the languages/zig folder.
    const text = try Io.Dir.cwd().readFileAlloc(std.testing.io, "../../shared/housing.csv", allocator, .limited(max_file_size));
    defer allocator.free(text);
    const data = try dataset.parse(allocator, text);
    defer data.deinit(allocator);
    try std.testing.expectEqual(98, data.target.len);
    try std.testing.expectEqual(3, data.columns.len);
    try std.testing.expectEqual(7420, data.columns[0][0]);
    try std.testing.expectEqual(78653, data.target[97]);

    const model = try Model.fit(allocator, data, 500, 0.1);
    defer model.deinit(allocator);
    const expected = [_]f64{ 9.924387664833544, -228.53901115066864, 179.89452579813727 };
    for (expected, model.weights) |want, got| try std.testing.expectApproxEqRel(want, got, 1e-9);
    try std.testing.expectApproxEqRel(13645.318609406651, model.bias, 1e-9);
    try std.testing.expectApproxEqRel(0.995940, model.evaluate(data).r2, 1e-6);
}

test "a missing file is an error" {
    const missing = Io.Dir.cwd().readFileAlloc(std.testing.io, "no_such_file.csv", std.testing.allocator, .limited(1));
    try std.testing.expectError(error.FileNotFound, missing);
}
