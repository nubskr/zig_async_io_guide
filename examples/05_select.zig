const std = @import("std");

// Select races several tasks and returns the FIRST to finish, tagged by which
// union field it filled. Each task's return type must match its field's payload.
const Race = union(enum) {
    fast: std.Io.Cancelable!u64,
    slow: std.Io.Cancelable!u64,
};

fn work(io: std.Io, ms: i64, v: u64) std.Io.Cancelable!u64 {
    try io.sleep(std.Io.Duration.fromMilliseconds(ms), .awake);

    return v;
}

pub fn main(init: std.process.Init) !void {
    const io = init.io;

    var buf: [2]Race = undefined; // must be big enough for all outstanding tasks
    var sel = std.Io.Select(Race).init(io, &buf);
    defer sel.cancelDiscard(); // cancel/reap any branch that is still outstanding

    sel.async(.fast, work, .{ io, @as(i64, 50), @as(u64, 111) });
    sel.async(.slow, work, .{ io, @as(i64, 500), @as(u64, 999) });

    switch (try sel.await()) { // await takes no io (it was captured at init)
        .fast => |v| std.debug.print("fast won: {d}\n", .{try v}),
        .slow => |v| std.debug.print("slow won: {d}\n", .{try v}),
    }
}
