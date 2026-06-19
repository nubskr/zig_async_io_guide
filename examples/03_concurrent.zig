const std = @import("std");

// io.async may run the function inline before returning if the backend cannot
// or chooses not to schedule it independently. io.concurrent only succeeds if
// the backend can give the function an independent unit of concurrency;
// otherwise it returns error.ConcurrencyUnavailable.
fn snooze(io: std.Io, ms: i64) std.Io.Cancelable!void {
    try io.sleep(std.Io.Duration.fromMilliseconds(ms), .awake);
}

pub fn main(init: std.process.Init) !void {
    const io = init.io;

    const start = std.Io.Timestamp.now(io, .awake);
    var a = try io.concurrent(snooze, .{ io, @as(i64, 50) }); // must `try`
    errdefer a.cancel(io) catch |err| switch (err) {
        error.Canceled => {},
    };
    var b = try io.concurrent(snooze, .{ io, @as(i64, 50) });
    errdefer b.cancel(io) catch |err| switch (err) {
        error.Canceled => {},
    };
    try a.await(io);
    try b.await(io);
    const ms = start.durationTo(.now(io, .awake)).toMilliseconds();

    // About 50ms (the two sleeps overlapped), not about 100ms.
    std.debug.print("two 50ms tasks took {d}ms\n", .{ms});
}
