const std = @import("std");

// A Group runs many tasks and awaits/cancels them as a unit. Tasks return
// Cancelable!void (no per task result), so each writes into its own slice slot.
fn worker(io: std.Io, out: []u64, i: usize) std.Io.Cancelable!void {
    try io.sleep(.fromMilliseconds(5), .awake);
    out[i] = @as(u64, i) * i;
}

pub fn main(init: std.process.Init) !void {
    const io = init.io;

    var results: [8]u64 = undefined;
    var g: std.Io.Group = .init;
    errdefer g.cancel(io); // on any error path, cancel + reap every task in the group
    for (0..8) |i| g.async(io, worker, .{ io, &results, i });
    try g.await(io); // block until all finish (g.cancel(io) would abort them all)

    std.debug.print("squares: {any}\n", .{results});
}
