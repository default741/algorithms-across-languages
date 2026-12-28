//! Linear regression trained by batch gradient descent; see shared/SPEC.md.

const std = @import("std");
const Allocator = std.mem.Allocator;
const Dataset = @import("dataset.zig").Dataset;

pub const Metrics = struct { rmse: f64, r2: f64 };

/// A fitted model in the units of the original data.
pub const Model = struct {
    weights: []f64,
    bias: f64,

    /// Fit a model. The caller releases it with `deinit`.
    pub fn fit(allocator: Allocator, data: Dataset, epochs: u32, learning_rate: f64) Allocator.Error!Model {
        // All temporary buffers live in one arena and are released together.
        var arena_state: std.heap.ArenaAllocator = .init(allocator);
        defer arena_state.deinit();
        const arena = arena_state.allocator();

        const scaled = try Scaled.init(arena, data);
        const predictions = try arena.alloc(f64, data.target.len);
        const residuals = try arena.alloc(f64, data.target.len);

        var model: Model = .{ .weights = try allocator.alloc(f64, data.columns.len), .bias = 0 };
        model.initialize(scaled.columns, data.target);
        for (0..epochs) |_| {
            model.trainEpoch(scaled.columns, data.target, learning_rate, predictions, residuals);
        }

        // Convert the coefficients back to the units of the original features.
        for (model.weights, scaled.means, scaled.deviations) |*weight, m, deviation| {
            weight.* /= deviation;
            model.bias -= weight.* * m;
        }
        return model;
    }

    pub fn deinit(self: Model, allocator: Allocator) void {
        allocator.free(self.weights);
    }

    /// Start from each feature's own least-squares slope.
    fn initialize(self: *Model, columns: []const []f64, target: []const f64) void {
        const mean_y = mean(target);
        self.bias = mean_y;
        for (self.weights, columns) |*weight, z| {
            const m = mean(z);
            const variance = covariance(z, m, z, m);
            weight.* = if (variance > 0) covariance(z, m, target, mean_y) / variance else 0;
            self.bias -= weight.* * m;
        }
    }

    fn trainEpoch(
        self: *Model,
        columns: []const []f64,
        target: []const f64,
        rate: f64,
        noalias predictions: []f64,
        noalias residuals: []f64,
    ) void {
        const n: f64 = @floatFromInt(target.len);
        @memset(predictions, self.bias);
        for (self.weights, columns) |weight, column| {
            for (predictions, column) |*prediction, z| prediction.* += z * weight;
        }
        for (residuals, target, predictions) |*residual, y, prediction| residual.* = y - prediction;
        for (self.weights, columns) |*weight, column| {
            var total: f64 = 0;
            for (column, residuals) |z, residual| total += z * residual;
            weight.* -= rate * (-2 * total / n);
        }
        var total: f64 = 0;
        for (residuals) |residual| total += residual;
        self.bias -= rate * (-2 * total / n);
    }

    /// Compute RMSE and R² on a dataset.
    pub fn evaluate(self: Model, data: Dataset) Metrics {
        const mean_y = mean(data.target);
        var residual_sum: f64 = 0;
        var total_sum: f64 = 0;
        for (data.target, 0..) |y, i| {
            var prediction = self.bias;
            for (self.weights, data.columns) |weight, column| prediction += column[i] * weight;
            residual_sum += (y - prediction) * (y - prediction);
            total_sum += (y - mean_y) * (y - mean_y);
        }
        const n: f64 = @floatFromInt(data.target.len);
        return .{
            .rmse = @sqrt(residual_sum / n),
            .r2 = if (total_sum == 0) 0 else 1 - residual_sum / total_sum,
        };
    }
};

/// Features with mean 0 and deviation 1, and what is needed to undo the scaling.
const Scaled = struct {
    columns: [][]f64,
    means: []f64,
    deviations: []f64,

    fn init(arena: Allocator, data: Dataset) Allocator.Error!Scaled {
        const k = data.columns.len;
        const self: Scaled = .{
            .columns = try arena.alloc([]f64, k),
            .means = try arena.alloc(f64, k),
            .deviations = try arena.alloc(f64, k),
        };
        for (data.columns, 0..) |x, j| {
            const m = mean(x);
            const measured = @sqrt(covariance(x, m, x, m));
            // A constant feature would otherwise divide by zero.
            const deviation = if (measured == 0) 1 else measured;
            const column = try arena.alloc(f64, x.len);
            for (column, x) |*z, value| z.* = (value - m) / deviation;
            self.columns[j] = column;
            self.means[j] = m;
            self.deviations[j] = deviation;
        }
        return self;
    }
};

fn mean(values: []const f64) f64 {
    var total: f64 = 0;
    for (values) |value| total += value;
    return total / @as(f64, @floatFromInt(values.len));
}

/// Population covariance. With `x` equal to `y` it is the variance.
fn covariance(x: []const f64, mean_x: f64, y: []const f64, mean_y: f64) f64 {
    var total: f64 = 0;
    for (x, y) |a, b| total += (a - mean_x) * (b - mean_y);
    return total / @as(f64, @floatFromInt(x.len));
}

test "exact coefficients are recovered" {
    const allocator = std.testing.allocator;
    const a = [_]f64{ 100, 200, 300, 400, 500, 600 };
    const b = [_]f64{ 1, 3, 2, 5, 4, 6 };
    var y: [6]f64 = undefined;
    for (&y, a, b) |*target, u, v| target.* = 2 * u - 3 * v + 5;
    const model = try Model.fit(allocator, .{ .columns = &.{ &a, &b }, .target = &y }, 5000, 0.1);
    defer model.deinit(allocator);
    try std.testing.expectApproxEqRel(2, model.weights[0], 1e-6);
    try std.testing.expectApproxEqRel(-3, model.weights[1], 1e-4);
    try std.testing.expectApproxEqRel(5, model.bias, 1e-4);
}

test "a constant feature gets no weight" {
    const allocator = std.testing.allocator;
    const model = try Model.fit(allocator, .{ .columns = &.{&.{ 5, 5, 5 }}, .target = &.{ 1, 2, 3 } }, 10, 0.1);
    defer model.deinit(allocator);
    try std.testing.expectEqual(0, model.weights[0]);
    try std.testing.expectEqual(2, model.bias);
}
