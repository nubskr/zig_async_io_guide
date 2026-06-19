const std = @import("std");

const examples = [_][]const u8{
    "02_async_future",
    "03_concurrent",
    "04_group",
    "05_select",
    "06_cancel",
    "07_queue",
    "08_time",
    "09_batch",
};

pub fn build(b: *std.Build) void {
    const target = b.standardTargetOptions(.{});
    const optimize = b.standardOptimizeOption(.{});

    const run_all = b.step("run-examples", "Build and run every example in order");
    const compile_all = b.step("test", "Compile every example");
    const list_examples = b.step("list-examples", "List per-example run steps");
    const list_cmd = b.addSystemCommand(&.{ "printf", "%s\n" });
    list_examples.dependOn(&list_cmd.step);

    var previous_run: ?*std.Build.Step = null;

    for (examples) |name| {
        const exe = b.addExecutable(.{
            .name = name,
            .root_module = b.createModule(.{
                .root_source_file = b.path(b.fmt("examples/{s}.zig", .{name})),
                .target = target,
                .optimize = optimize,
            }),
        });
        b.installArtifact(exe);
        compile_all.dependOn(&exe.step);

        const run = b.addRunArtifact(exe);
        if (previous_run) |prev| run.step.dependOn(prev);
        previous_run = &run.step;

        const run_step = b.step(
            b.fmt("run-{s}", .{name}),
            b.fmt("Run examples/{s}.zig", .{name}),
        );
        run_step.dependOn(&run.step);
        run_all.dependOn(&run.step);

        list_cmd.addArg(b.fmt("run-{s}", .{name}));
    }
}
