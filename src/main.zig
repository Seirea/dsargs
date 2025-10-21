const std = @import("std");

const parser = @import("dsargs");

const ExampleArgs = struct {
    pub const version = std.SemanticVersion.parse("0.1.0") catch unreachable;
    pub const description = "Example application";

    name: []const u8,
    age: u32,
};

pub fn main() !void {
    const args = try parser.argParser(ExampleArgs, std.heap.page_allocator);
    defer parser.deinit_args(args, std.heap.page_allocator);

    std.debug.print("age = {d}, name = {s}\n", .{ args.age, args.name });
}
