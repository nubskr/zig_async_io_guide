const std = @import("std");

// std.Io.Queue(T): bounded, thread-safe, many-producer/many-consumer channel. MPMC
// Producers block when it's full, consumers block when it's empty (backpressure).
// close() lets consumers drain the rest, then getOne returns error.Closed.
const ProducerError = std.Io.QueueClosedError || std.Io.Cancelable;

fn producer(io: std.Io, q: *std.Io.Queue(u64), base: u64) ProducerError!void {
    for (0..10) |i| try q.putOne(io, base + i);
}

fn consumer(io: std.Io, q: *std.Io.Queue(u64), sum: *std.atomic.Value(u64)) std.Io.Cancelable!void {
    while (true) {
        const v = q.getOne(io) catch |err| switch (err) {
            error.Closed => return, // normal shutdown
            error.Canceled => return error.Canceled,
        };
        _ = sum.fetchAdd(v, .acq_rel);
    }
}

pub fn main(init: std.process.Init) !void {
    const io = init.io;

    var buf: [4]u64 = undefined; // capacity 4 → the buffer fills, forcing backpressure
    var q = std.Io.Queue(u64).init(&buf);
    var sum: std.atomic.Value(u64) = .init(0);

    var c0 = try io.concurrent(consumer, .{ io, &q, &sum });
    errdefer c0.cancel(io) catch |err| switch (err) {
        error.Canceled => {},
    };
    var c1 = try io.concurrent(consumer, .{ io, &q, &sum });
    errdefer c1.cancel(io) catch |err| switch (err) {
        error.Canceled => {},
    };
    var p0 = try io.concurrent(producer, .{ io, &q, @as(u64, 0) }); // items 0..9
    errdefer p0.cancel(io) catch |err| switch (err) {
        error.Closed, error.Canceled => {},
    };
    var p1 = try io.concurrent(producer, .{ io, &q, @as(u64, 100) }); // items 100..109
    errdefer p1.cancel(io) catch |err| switch (err) {
        error.Closed, error.Canceled => {},
    };
    try p0.await(io);
    try p1.await(io);
    q.close(io); // unblocks consumers once the queue is drained
    try c0.await(io);
    try c1.await(io);

    std.debug.print("consumed sum = {d}\n", .{sum.load(.acquire)}); // 45 + 1045 = 1090
}
