const std = @import("std");

// io.async(fn, args) returns Future(ReturnType), but may run inline. Use
// io.concurrent when the code requires guaranteed independent execution.
fn square(io: std.Io, n: u64) std.Io.Cancelable!u64 {
    try io.sleep(.fromMilliseconds(20), .awake);
    return n * n;
}

pub fn main(init: std.process.Init) !void {
    const io = init.io;

    // Treat a live Future as one owner: await or cancel it exactly once.
    var a = io.async(square, .{ io, 6 });
    errdefer _ = a.cancel(io) catch |err| switch (err) {
        error.Canceled => {},
    };
    var b = io.async(square, .{ io, 7 });
    errdefer _ = b.cancel(io) catch |err| switch (err) {
        error.Canceled => {},
    };

    const sum = (try a.await(io)) + (try b.await(io));
    std.debug.print("6*6 +7*7 = {d}\n", .{sum}); // 85
}
