const std = @import("std");

pub const ArgError = error{
    InvalidArgument,
    InvalidValue,
};

pub fn argParser(ArgStruct: type, allocator: std.mem.Allocator) !ArgStruct {
    const field_list: []const std.builtin.Type.StructField = std.meta.fields(ArgStruct);

    var le_struct = std.mem.zeroes(ArgStruct);

    var arg_iter = try std.process.argsWithAllocator(allocator);
    defer arg_iter.deinit();
    const exec = arg_iter.next().?;
    var getting: ?usize = null;

    it: while (arg_iter.next()) |arg| {
        if (getting) |field_idx| {
            getting = null;
            inline for (field_list, 0..) |field, ix| {
                if (field_idx == ix) {
                    switch (@typeInfo(field.type)) {
                        .int => |int| {
                            @field(le_struct, field.name) = try std.fmt.parseInt(std.meta.Int(int.signedness, int.bits), arg, 10);
                        },
                        .float => |float| {
                            @field(le_struct, field.name) = try std.fmt.parseFloat(std.meta.Float(float.bits), arg);
                        },
                        .bool => {
                            @field(le_struct, field.name) = try std.mem.eql(u8, arg, "true");
                        },
                        else => {
                            if (field.type == []u8 or field.type == []const u8) {
                                @field(le_struct, field.name) = try allocator.dupe(u8, arg);
                            } else {
                                @compileError("unsupported type: " ++ @typeName(field.type));
                            }
                        },
                    }
                }
            }
        } else {
            if (std.mem.startsWith(u8, arg, "-")) {
                if (std.mem.endsWith(u8, arg, "help")) {
                    std.debug.print("Usage: {s} [--help] [--version]", .{std.fs.path.basename(exec)});
                    inline for (field_list) |field| {
                        std.debug.print(" [--{s} <{s}>]", .{ field.name, field.name });
                    }
                    std.debug.print("\n", .{});
                    if (@hasDecl(ArgStruct, "description")) {
                        std.debug.print("Description: {s}\n", .{ArgStruct.description});
                    } else {
                        @compileError("public description declaration is required");
                    }
                    if (@hasDecl(ArgStruct, "version")) {
                        const version: std.SemanticVersion = ArgStruct.version;
                        std.debug.print("{f}\n", .{version});
                    } else {
                        @compileError("public version declaration is required");
                    }
                    std.process.exit(0);
                } else if (std.mem.endsWith(u8, arg, "version")) {
                    if (@hasDecl(ArgStruct, "version")) {
                        const version: std.SemanticVersion = ArgStruct.version;
                        std.debug.print("Version: {f}\n", .{version});
                    } else {
                        @compileError("public version declaration is required");
                    }
                    std.process.exit(0);
                }
                inline for (field_list, 0..) |field, indx| {
                    if (std.mem.endsWith(u8, arg, field.name)) {
                        getting = indx;
                        continue :it;
                    }
                }
                std.debug.print("unexpected arg: {s}\n", .{arg});
                return error.InvalidArgument;
            } else {
                std.debug.print("unexpected value: {s}\n", .{arg});
                return error.InvalidValue;
            }
        }
    }
    return le_struct;
}

pub fn deinit_args(arg_struct: anytype, allocator: std.mem.Allocator) void {
    inline for (std.meta.fields(@TypeOf(arg_struct))) |field| {
        if (field.type == []u8 or field.type == []const u8) {
            allocator.free(@field(arg_struct, field.name));
        }
    }
}
