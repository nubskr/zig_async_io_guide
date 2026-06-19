const std = @import("std");

// Clock / Timestamp / Duration / Timeout are the unit-safe time types.
// io.sleep suspends the task and is a cancelation point.
pub fn main(init: std.process.Init) !void {
    const io = init.io;

    const start = std.Io.Timestamp.now(io, .awake);
    try io.sleep(std.Io.Duration.fromMilliseconds(25), .awake);

    // A Timeout can also be an absolute deadline rather than a relative duration:
    const deadline = std.Io.Clock.Timestamp.fromNow(io, .{
        .raw = std.Io.Duration.fromMilliseconds(15),
        .clock = .awake,
    });
    try (std.Io.Timeout{ .deadline = deadline }).sleep(io);
    const elapsed = start.durationTo(.now(io, .awake));
    std.debug.print("deadline reached, elapsed = {f}\n", .{elapsed});
}
