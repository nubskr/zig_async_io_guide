const std = @import("std");

// A "cancelation point" is any io.* call that can return error.Canceled.
// future.cancel(io) requests cancelation and awaits; the task's NEXT cancelation
// point returns error.Canceled.
fn sleepingWorker(io: std.Io) std.Io.Cancelable!void {
    while (true) try io.sleep(.fromSeconds(10), .awake); // natural cancelation point
}

// Pure CPU work has no natural cancelation point, so add one between chunks.
fn cpuWorker(io: std.Io) std.Io.Cancelable!void {
    var n: u64 = 0;
    while (true) {
        for (0..50_000) |_| {
            n +%= 1;
            n *%= 1664525;
        }
        try io.checkCancel();
    }
}

pub fn main(init: std.process.Init) !void {
    const io = init.io;

    var sleeping = try io.concurrent(sleepingWorker, .{io});
    errdefer sleeping.cancel(io) catch |err| switch (err) {
        error.Canceled => {},
    };
    try io.sleep(.fromMilliseconds(45), .awake); // let it run a few ticks
    if (sleeping.cancel(io)) |_| {} else |err| {
        std.debug.print("sleeping worker stopped with error.{s}\n", .{@errorName(err)});
    }

    var cpu = try io.concurrent(cpuWorker, .{io});
    errdefer cpu.cancel(io) catch |err| switch (err) {
        error.Canceled => {},
    };
    try io.sleep(.fromMilliseconds(5), .awake); // let it burn CPU briefly
    if (cpu.cancel(io)) |_| {} else |err| {
        std.debug.print("cpu worker stopped with error.{s}\n", .{@errorName(err)});
    }
}
