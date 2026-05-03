const std = @import("std");
const maillara = @import("maillara");

test "sample report is water limited and actionable" {
    const a = maillara.sampleAttempt();
    const r = maillara.analyze(a);
    try std.testing.expectEqual(maillara.State.water_limited, r.state);
    try std.testing.expect(r.crowding_score > 50);
}

test "sheet pan smoke test produces control card text" {
    const a = maillara.Attempt{
        .food = .vegetables,
        .method = .sheet_pan,
        .goal = "crisp roast vegetables",
        .mass_g = 1000,
        .pieces = 35,
        .vessel_area_cm2 = 900,
        .wetness = .wet,
        .heat = .medium,
        .observations = .{ .steam = true, .pale = true },
    };
    var buf: [8192]u8 = undefined;
    var stream = std.io.fixedBufferStream(&buf);
    try maillara.writeReport(stream.writer(), a, maillara.analyze(a));
    const out = stream.getWritten();
    try std.testing.expect(std.mem.indexOf(u8, out, "Reduce batch size") != null);
    try std.testing.expect(std.mem.indexOf(u8, out, "water-limited") != null);
}

test "burn and gradient scores expose black outside cold inside" {
    const a = maillara.Attempt{ .food = .cheese_sandwich, .heat = .high, .thickness_mm = 42, .observations = .{ .burned = true, .cold_center = true } };
    const r = maillara.analyze(a);
    try std.testing.expect(r.gradient_score >= r.burn_score);
    try std.testing.expectEqual(maillara.State.gradient_limited, r.state);
}
