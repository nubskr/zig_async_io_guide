const std = @import("std");

// Batch is for raw IO operations, not functions. Add operations, wait for at
// least one completion, then drain completed records with next().
pub fn main(init: std.process.Init) !void {
    const io = init.io;

    var storage: [2]std.Io.Operation.Storage = undefined; // one slot per active op
    var batch: std.Io.Batch = .init(&storage);
    defer batch.cancel(io);

    _ = batch.add(.{ .file_write_streaming = .{
        .file = .stdout(),
        .data = &.{"batch op 0\n"},
    } });
    _ = batch.add(.{ .file_write_streaming = .{
        .file = .stdout(),
        .data = &.{"batch op 1\n"},
    } });

    var done: usize = 0;
    while (done < 2) {
        try batch.awaitConcurrent(io, .none); // wait until at least one op completes
        while (batch.next()) |c| : (done += 1) {
            const n = try c.result.file_write_streaming;
            std.debug.print("op {d} wrote {d} bytes\n", .{ c.index, n });
        }
    }
}
