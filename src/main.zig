const std = @import("std");
const maillara = @import("lib.zig");

const CliError = error{BadArgs};

fn usage(writer: anytype, argv0: []const u8) !void {
    try writer.print(
        \\Maillara — Maillard browning control CLI
        \\
        \\Usage:
        \\  {s} --help
        \\  {s} sample
        \\  {s} analyze [flags]
        \\  {s} analyze --json attempt.json
        \\
        \\Core flags:
        \\  --food NAME          meat, poultry-skin, fish, tofu, mushrooms, vegetables, onions, bread, cheese-sandwich, sauce-fond, other
        \\  --method NAME        skillet, sheet-pan, grill, air-fryer, toaster, broiler, oven, griddle, other
        \\  --goal TEXT          browning goal shown on the report
        \\  --mass-g N           food mass in grams (default 500)
        \\  --pieces N           number of pieces/items (default 8)
        \\  --area-cm2 N         pan/sheet usable surface area (default 650)
        \\  --thickness-mm N     approximate thickest point (default 20)
        \\  --wetness dry|damp|wet
        \\  --heat low|medium|high
        \\  --minutes N          attempted/available browning minutes
        \\  --sugar 0..3         reducing sugar/caramel burn contribution
        \\  --protein 0..3       protein/amino browning contribution
        \\  --acidic             acidic surface/marinade present
        \\  --alkaline           alkaline surface treatment present
        \\  --obs CSV            steam,pale,patchy,burned,bitter,raw-center,cold-center,dry-interior,stuck,soggy-rest
        \\
        \\JSON input example:
        \\  {{"food":"mushrooms","method":"skillet","mass_g":450,"pieces":22,"vessel_area_cm2":520,"wetness":"wet","observations":["steam","pale"]}}
        \\
    , .{ argv0, argv0, argv0, argv0 });
}

fn parseFloat(s: []const u8) !f64 {
    return std.fmt.parseFloat(f64, s) catch return CliError.BadArgs;
}

fn parseU32(s: []const u8) !u32 {
    return std.fmt.parseUnsigned(u32, s, 10) catch return CliError.BadArgs;
}

fn parseU8(s: []const u8) !u8 {
    const v = std.fmt.parseUnsigned(u8, s, 10) catch return CliError.BadArgs;
    if (v > 3) return CliError.BadArgs;
    return v;
}

fn stringField(obj: std.json.ObjectMap, name: []const u8) ?[]const u8 {
    if (obj.get(name)) |v| if (v == .string) return v.string;
    return null;
}

fn floatField(obj: std.json.ObjectMap, name: []const u8) ?f64 {
    if (obj.get(name)) |v| switch (v) {
        .integer => |i| return @floatFromInt(i),
        .float => |f| return f,
        else => {},
    };
    return null;
}

fn uintField(obj: std.json.ObjectMap, name: []const u8) ?u32 {
    if (obj.get(name)) |v| switch (v) {
        .integer => |i| if (i >= 0) return @intCast(i),
        else => {},
    };
    return null;
}

fn u8Field(obj: std.json.ObjectMap, name: []const u8) ?u8 {
    if (uintField(obj, name)) |v| if (v <= 3) return @intCast(v);
    return null;
}

fn boolField(obj: std.json.ObjectMap, name: []const u8) ?bool {
    if (obj.get(name)) |v| if (v == .bool) return v.bool;
    return null;
}

fn attemptFromJson(allocator: std.mem.Allocator, path: []const u8) !maillara.Attempt {
    const data = try std.fs.cwd().readFileAlloc(allocator, path, 1024 * 1024);
    var parsed = try std.json.parseFromSlice(std.json.Value, allocator, data, .{});
    defer parsed.deinit();
    if (parsed.value != .object) return CliError.BadArgs;
    const obj = parsed.value.object;
    var a = maillara.Attempt{};
    if (stringField(obj, "food")) |s| a.food = maillara.parseFood(s) orelse return CliError.BadArgs;
    if (stringField(obj, "method")) |s| a.method = maillara.parseMethod(s) orelse return CliError.BadArgs;
    if (stringField(obj, "goal")) |s| a.goal = s;
    if (floatField(obj, "mass_g")) |v| a.mass_g = v;
    if (uintField(obj, "pieces")) |v| a.pieces = v;
    if (floatField(obj, "vessel_area_cm2")) |v| a.vessel_area_cm2 = v;
    if (floatField(obj, "area_cm2")) |v| a.vessel_area_cm2 = v;
    if (floatField(obj, "thickness_mm")) |v| a.thickness_mm = v;
    if (stringField(obj, "wetness")) |s| a.wetness = maillara.parseWetness(s) orelse return CliError.BadArgs;
    if (stringField(obj, "heat")) |s| a.heat = maillara.parseHeat(s) orelse return CliError.BadArgs;
    if (floatField(obj, "minutes")) |v| a.minutes = v;
    if (u8Field(obj, "sugar")) |v| a.sugar_level = v;
    if (u8Field(obj, "sugar_level")) |v| a.sugar_level = v;
    if (u8Field(obj, "protein")) |v| a.protein_level = v;
    if (u8Field(obj, "protein_level")) |v| a.protein_level = v;
    if (boolField(obj, "acidic")) |v| a.acidic = v;
    if (boolField(obj, "alkaline")) |v| a.alkaline = v;
    if (obj.get("observations")) |v| switch (v) {
        .array => |arr| {
            for (arr.items) |item| {
                if (item == .string) _ = maillara.applyObservationToken(&a.observations, item.string);
            }
        },
        .string => |s| maillara.parseObservationsCsv(&a.observations, s),
        else => {},
    };
    return a;
}

fn analyzeArgs(args: []const []u8, allocator: std.mem.Allocator) !maillara.Attempt {
    var a = maillara.Attempt{};
    var i: usize = 2;
    while (i < args.len) : (i += 1) {
        const flag = args[i];
        if (std.mem.eql(u8, flag, "--json")) {
            i += 1; if (i >= args.len) return CliError.BadArgs;
            return attemptFromJson(allocator, args[i]);
        } else if (std.mem.eql(u8, flag, "--food")) {
            i += 1; if (i >= args.len) return CliError.BadArgs;
            a.food = maillara.parseFood(args[i]) orelse return CliError.BadArgs;
        } else if (std.mem.eql(u8, flag, "--method")) {
            i += 1; if (i >= args.len) return CliError.BadArgs;
            a.method = maillara.parseMethod(args[i]) orelse return CliError.BadArgs;
        } else if (std.mem.eql(u8, flag, "--goal")) {
            i += 1; if (i >= args.len) return CliError.BadArgs;
            a.goal = args[i];
        } else if (std.mem.eql(u8, flag, "--mass-g")) {
            i += 1; if (i >= args.len) return CliError.BadArgs;
            a.mass_g = try parseFloat(args[i]);
        } else if (std.mem.eql(u8, flag, "--pieces")) {
            i += 1; if (i >= args.len) return CliError.BadArgs;
            a.pieces = try parseU32(args[i]);
        } else if (std.mem.eql(u8, flag, "--area-cm2")) {
            i += 1; if (i >= args.len) return CliError.BadArgs;
            a.vessel_area_cm2 = try parseFloat(args[i]);
        } else if (std.mem.eql(u8, flag, "--thickness-mm")) {
            i += 1; if (i >= args.len) return CliError.BadArgs;
            a.thickness_mm = try parseFloat(args[i]);
        } else if (std.mem.eql(u8, flag, "--wetness")) {
            i += 1; if (i >= args.len) return CliError.BadArgs;
            a.wetness = maillara.parseWetness(args[i]) orelse return CliError.BadArgs;
        } else if (std.mem.eql(u8, flag, "--heat")) {
            i += 1; if (i >= args.len) return CliError.BadArgs;
            a.heat = maillara.parseHeat(args[i]) orelse return CliError.BadArgs;
        } else if (std.mem.eql(u8, flag, "--minutes")) {
            i += 1; if (i >= args.len) return CliError.BadArgs;
            a.minutes = try parseFloat(args[i]);
        } else if (std.mem.eql(u8, flag, "--sugar")) {
            i += 1; if (i >= args.len) return CliError.BadArgs;
            a.sugar_level = try parseU8(args[i]);
        } else if (std.mem.eql(u8, flag, "--protein")) {
            i += 1; if (i >= args.len) return CliError.BadArgs;
            a.protein_level = try parseU8(args[i]);
        } else if (std.mem.eql(u8, flag, "--acidic")) {
            a.acidic = true;
        } else if (std.mem.eql(u8, flag, "--alkaline")) {
            a.alkaline = true;
        } else if (std.mem.eql(u8, flag, "--obs")) {
            i += 1; if (i >= args.len) return CliError.BadArgs;
            maillara.parseObservationsCsv(&a.observations, args[i]);
        } else {
            return CliError.BadArgs;
        }
    }
    return a;
}

pub fn main() !void {
    var gpa = std.heap.GeneralPurposeAllocator(.{}){};
    defer _ = gpa.deinit();
    var arena = std.heap.ArenaAllocator.init(gpa.allocator());
    defer arena.deinit();
    const allocator = arena.allocator();

    const args = try std.process.argsAlloc(allocator);
    defer std.process.argsFree(allocator, args);

    const stdout = std.io.getStdOut().writer();
    const stderr = std.io.getStdErr().writer();
    const argv0 = if (args.len > 0) args[0] else "maillara";

    if (args.len == 1 or std.mem.eql(u8, args[1], "--help") or std.mem.eql(u8, args[1], "help")) {
        try usage(stdout, argv0);
        return;
    }

    var attempt: maillara.Attempt = undefined;
    if (std.mem.eql(u8, args[1], "sample") or std.mem.eql(u8, args[1], "demo")) {
        attempt = maillara.sampleAttempt();
    } else if (std.mem.eql(u8, args[1], "analyze")) {
        attempt = analyzeArgs(args, allocator) catch |err| {
            try stderr.print("error: bad arguments ({s})\n\n", .{@errorName(err)});
            try usage(stderr, argv0);
            std.process.exit(2);
        };
    } else {
        try stderr.print("error: unknown command '{s}'\n\n", .{args[1]});
        try usage(stderr, argv0);
        std.process.exit(2);
    }

    try maillara.writeReport(stdout, attempt, maillara.analyze(attempt));
}

test "CLI module imports library" {
    const r = maillara.analyze(maillara.sampleAttempt());
    try std.testing.expect(r.confidence > 50);
}
