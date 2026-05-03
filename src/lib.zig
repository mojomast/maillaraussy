const std = @import("std");

pub const Food = enum {
    meat,
    poultry_skin,
    fish,
    tofu,
    mushrooms,
    vegetables,
    onions,
    bread,
    cheese_sandwich,
    sauce_fond,
    other,
};

pub const Method = enum {
    skillet,
    sheet_pan,
    grill,
    air_fryer,
    toaster,
    broiler,
    oven,
    griddle,
    other,
};

pub const Wetness = enum { dry, damp, wet };
pub const Heat = enum { low, medium, high };
pub const State = enum { water_limited, heat_limited, dwell_time_limited, gradient_limited, ph_ingredient_limited, burn_boundary, balanced, uncertain };

pub const Observations = struct {
    steam: bool = false,
    pale: bool = false,
    patchy: bool = false,
    burned: bool = false,
    bitter: bool = false,
    raw_center: bool = false,
    cold_center: bool = false,
    dry_interior: bool = false,
    stuck: bool = false,
    soggy_rest: bool = false,
};

pub const Attempt = struct {
    food: Food = .vegetables,
    method: Method = .skillet,
    goal: []const u8 = "golden crust",
    mass_g: f64 = 500,
    pieces: u32 = 8,
    vessel_area_cm2: f64 = 650,
    thickness_mm: f64 = 20,
    wetness: Wetness = .damp,
    heat: Heat = .medium,
    minutes: f64 = 10,
    sugar_level: u8 = 1, // 0..3
    protein_level: u8 = 2, // 0..3
    acidic: bool = false,
    alkaline: bool = false,
    observations: Observations = .{},
};

pub const Analysis = struct {
    state: State,
    confidence: u8,
    crowding_score: u8,
    burn_score: u8,
    gradient_score: u8,
    heat_score: u8,
    ingredient_score: u8,
    moisture_score: u8,
};

fn clampScore(x: f64) u8 {
    if (x <= 0) return 0;
    if (x >= 100) return 100;
    return @intFromFloat(x + 0.5);
}

pub fn foodName(food: Food) []const u8 {
    return switch (food) {
        .meat => "meat",
        .poultry_skin => "poultry-skin",
        .fish => "fish",
        .tofu => "tofu",
        .mushrooms => "mushrooms",
        .vegetables => "vegetables",
        .onions => "onions",
        .bread => "bread",
        .cheese_sandwich => "cheese-sandwich",
        .sauce_fond => "sauce-fond",
        .other => "other",
    };
}

pub fn methodName(method: Method) []const u8 {
    return switch (method) {
        .skillet => "skillet",
        .sheet_pan => "sheet-pan",
        .grill => "grill",
        .air_fryer => "air-fryer",
        .toaster => "toaster",
        .broiler => "broiler",
        .oven => "oven",
        .griddle => "griddle",
        .other => "other",
    };
}

pub fn wetnessName(w: Wetness) []const u8 {
    return switch (w) { .dry => "dry", .damp => "damp", .wet => "wet" };
}

pub fn heatName(h: Heat) []const u8 {
    return switch (h) { .low => "low", .medium => "medium", .high => "high" };
}

pub fn stateName(state: State) []const u8 {
    return switch (state) {
        .water_limited => "water-limited",
        .heat_limited => "heat-limited",
        .dwell_time_limited => "dwell-time-limited",
        .gradient_limited => "gradient-limited",
        .ph_ingredient_limited => "pH/ingredient-limited",
        .burn_boundary => "burn-boundary",
        .balanced => "balanced",
        .uncertain => "uncertain",
    };
}

fn normalizeEq(s: []const u8, comptime lit: []const u8) bool {
    if (s.len != lit.len) return false;
    for (s, 0..) |c, i| {
        const a: u8 = if (c == '_') '-' else std.ascii.toLower(c);
        const b: u8 = if (lit[i] == '_') '-' else std.ascii.toLower(lit[i]);
        if (a != b) return false;
    }
    return true;
}

pub fn parseFood(s: []const u8) ?Food {
    if (normalizeEq(s, "meat")) return .meat;
    if (normalizeEq(s, "poultry-skin") or normalizeEq(s, "chicken-skin")) return .poultry_skin;
    if (normalizeEq(s, "fish")) return .fish;
    if (normalizeEq(s, "tofu") or normalizeEq(s, "tempeh")) return .tofu;
    if (normalizeEq(s, "mushrooms")) return .mushrooms;
    if (normalizeEq(s, "vegetables") or normalizeEq(s, "veg")) return .vegetables;
    if (normalizeEq(s, "onions")) return .onions;
    if (normalizeEq(s, "bread") or normalizeEq(s, "toast")) return .bread;
    if (normalizeEq(s, "cheese-sandwich") or normalizeEq(s, "grilled-cheese")) return .cheese_sandwich;
    if (normalizeEq(s, "sauce-fond") or normalizeEq(s, "fond")) return .sauce_fond;
    if (normalizeEq(s, "other")) return .other;
    return null;
}

pub fn parseMethod(s: []const u8) ?Method {
    if (normalizeEq(s, "skillet") or normalizeEq(s, "pan")) return .skillet;
    if (normalizeEq(s, "sheet-pan") or normalizeEq(s, "sheet")) return .sheet_pan;
    if (normalizeEq(s, "grill")) return .grill;
    if (normalizeEq(s, "air-fryer")) return .air_fryer;
    if (normalizeEq(s, "toaster")) return .toaster;
    if (normalizeEq(s, "broiler")) return .broiler;
    if (normalizeEq(s, "oven")) return .oven;
    if (normalizeEq(s, "griddle")) return .griddle;
    if (normalizeEq(s, "other")) return .other;
    return null;
}

pub fn parseWetness(s: []const u8) ?Wetness {
    if (normalizeEq(s, "dry")) return .dry;
    if (normalizeEq(s, "damp") or normalizeEq(s, "moist")) return .damp;
    if (normalizeEq(s, "wet")) return .wet;
    return null;
}

pub fn parseHeat(s: []const u8) ?Heat {
    if (normalizeEq(s, "low")) return .low;
    if (normalizeEq(s, "medium") or normalizeEq(s, "med")) return .medium;
    if (normalizeEq(s, "high")) return .high;
    return null;
}

fn moistureFactor(food: Food) f64 {
    return switch (food) {
        .mushrooms => 1.35,
        .vegetables => 1.15,
        .onions => 1.2,
        .tofu => 1.1,
        .fish => 0.95,
        .poultry_skin => 0.9,
        .meat => 0.85,
        .cheese_sandwich => 0.55,
        .bread => 0.25,
        .sauce_fond => 0.4,
        .other => 0.8,
    };
}

fn burnSensitivity(food: Food) f64 {
    return switch (food) {
        .bread, .cheese_sandwich => 1.35,
        .onions => 1.25,
        .sauce_fond => 1.15,
        .fish => 1.05,
        .tofu => 0.85,
        .vegetables, .mushrooms => 0.75,
        .meat, .poultry_skin => 0.7,
        .other => 0.85,
    };
}

pub fn analyze(a: Attempt) Analysis {
    const area_per_piece = if (a.pieces == 0) a.vessel_area_cm2 else a.vessel_area_cm2 / @as(f64, @floatFromInt(a.pieces));
    const mass_per_area = if (a.vessel_area_cm2 <= 0) 999.0 else a.mass_g / a.vessel_area_cm2;
    const wet_bonus: f64 = switch (a.wetness) { .dry => 0, .damp => 18, .wet => 36 };
    const heat_penalty: f64 = switch (a.heat) { .low => 12, .medium => 0, .high => -8 };
    var moisture = mass_per_area * 34 * moistureFactor(a.food) + wet_bonus + heat_penalty;
    if (area_per_piece < 35) moisture += 15;
    if (a.observations.steam) moisture += 22;
    if (a.observations.soggy_rest) moisture += 10;
    const moisture_score = clampScore(moisture);

    const crowding_score = clampScore(mass_per_area * 42 + (if (area_per_piece < 45) @as(f64, 25.0) else @as(f64, 0.0)) + (if (a.observations.steam) @as(f64, 20.0) else @as(f64, 0.0)));

    var heat_score_f: f64 = switch (a.heat) { .low => 52, .medium => 24, .high => 5 };
    if (a.observations.pale) heat_score_f += 24;
    if (a.minutes < 6) heat_score_f += 10;
    if (moisture_score > 65) heat_score_f -= 16; // water, not burner output, is likely the first block.
    const heat_score = clampScore(heat_score_f);

    var gradient_f = a.thickness_mm * 1.8;
    if (a.observations.raw_center or a.observations.cold_center) gradient_f += 32;
    if (a.observations.burned and (a.observations.raw_center or a.observations.cold_center)) gradient_f += 24;
    if (a.method == .broiler or a.method == .toaster) gradient_f += 8;
    const gradient_score = clampScore(gradient_f);

    var burn_f: f64 = burnSensitivity(a.food) * 18 + (if (a.heat == .high) @as(f64, 22.0) else @as(f64, 0.0)) + @as(f64, @floatFromInt(a.sugar_level)) * 9.0;
    if (a.observations.burned) burn_f += 30;
    if (a.observations.bitter) burn_f += 28;
    if (a.observations.patchy) burn_f += 8;
    if (a.minutes < 6 and a.observations.burned) burn_f += 8;
    const burn_score = clampScore(burn_f);

    var ingredient_f: f64 = 0;
    if (a.sugar_level == 0 or a.protein_level == 0) ingredient_f += 35;
    if (a.acidic) ingredient_f += 18;
    if (a.alkaline) ingredient_f -= 8;
    if (a.observations.pale and heat_score < 50 and moisture_score < 50) ingredient_f += 18;
    const ingredient_score = clampScore(ingredient_f);

    var state: State = .balanced;
    var max_score = moisture_score;
    state = .water_limited;
    if (burn_score > max_score) { max_score = burn_score; state = .burn_boundary; }
    if (gradient_score > max_score) { max_score = gradient_score; state = .gradient_limited; }
    if (heat_score > max_score) { max_score = heat_score; state = .heat_limited; }
    if (ingredient_score > max_score) { max_score = ingredient_score; state = .ph_ingredient_limited; }
    if (max_score < 35 and a.minutes < 8) state = .dwell_time_limited;
    if (max_score < 25) state = .balanced;

    const confidence = clampScore(45 + @as(f64, @floatFromInt(max_score)) * 0.45 + (if (a.observations.steam or a.observations.burned or a.observations.pale) @as(f64, 10.0) else @as(f64, 0.0)));
    return .{
        .state = state,
        .confidence = confidence,
        .crowding_score = crowding_score,
        .burn_score = burn_score,
        .gradient_score = gradient_score,
        .heat_score = heat_score,
        .ingredient_score = ingredient_score,
        .moisture_score = moisture_score,
    };
}

pub fn sampleAttempt() Attempt {
    return .{
        .food = .mushrooms,
        .method = .skillet,
        .goal = "deep brown, not soggy",
        .mass_g = 450,
        .pieces = 22,
        .vessel_area_cm2 = 520,
        .thickness_mm = 16,
        .wetness = .wet,
        .heat = .medium,
        .minutes = 9,
        .sugar_level = 1,
        .protein_level = 1,
        .observations = .{ .steam = true, .pale = true, .soggy_rest = true },
    };
}

fn writeLever(writer: anytype, n: u8, text: []const u8) !void {
    try writer.print("{d}. {s}\n", .{ n, text });
}

pub fn writeReport(writer: anytype, a: Attempt, r: Analysis) !void {
    try writer.print("Maillara Browning Control Card\n", .{});
    try writer.print("===============================\n", .{});
    try writer.print("Food: {s} | Method: {s} | Goal: {s}\n", .{ foodName(a.food), methodName(a.method), a.goal });
    try writer.print("Inputs: {d:.0} g, {d} pieces, {d:.0} cm^2 vessel, {d:.0} mm thick, {s} surface, {s} heat, {d:.1} min\n\n", .{ a.mass_g, a.pieces, a.vessel_area_cm2, a.thickness_mm, wetnessName(a.wetness), heatName(a.heat), a.minutes });
    try writer.print("Primary state: {s} ({d}% confidence)\n", .{ stateName(r.state), r.confidence });
    try writer.print("Scores: moisture {d}/100, crowding {d}/100, heat {d}/100, gradient {d}/100, burn {d}/100, pH/ingredient {d}/100\n\n", .{ r.moisture_score, r.crowding_score, r.heat_score, r.gradient_score, r.burn_score, r.ingredient_score });

    try writer.print("Diagnosis:\n", .{});
    switch (r.state) {
        .water_limited => try writer.print("Wet surface load and/or crowding is probably holding the surface near boiling, so Maillard browning cannot run strongly yet.\n\n", .{}),
        .heat_limited => try writer.print("The surface is likely dry enough, but heat flux or preheat time is too low for useful browning in the available dwell time.\n\n", .{}),
        .dwell_time_limited => try writer.print("Nothing looks severely blocked; the cook likely needs a longer controlled dwell at browning temperature.\n\n", .{}),
        .gradient_limited => try writer.print("Surface color and interior doneness are racing each other. Separate cook-through from surface finishing.\n\n", .{}),
        .ph_ingredient_limited => try writer.print("The food or marinade may have limited Maillard chemistry: low reducing sugar/protein availability or acidity slowing surface reactions.\n\n", .{}),
        .burn_boundary => try writer.print("You are crossing from tasty browning into pyrolysis/bitter burning before the target interior or crust develops.\n\n", .{}),
        .balanced => try writer.print("The attempt appears mostly balanced; small timing and spacing changes should refine the result.\n\n", .{}),
        .uncertain => try writer.print("Signals conflict; treat the control card as a cautious experiment.\n\n", .{}),
    }

    try writer.print("Next-attempt levers:\n", .{});
    var n: u8 = 1;
    if (r.moisture_score >= 50) { try writeLever(writer, n, "Dry first: pat surfaces, salt/rest uncovered when appropriate, and wait for visible steam to drop before chasing color."); n += 1; }
    if (r.crowding_score >= 50) { try writeLever(writer, n, "Reduce batch size or use a larger vessel/rack; leave gaps so evaporated water can escape instead of condensing."); n += 1; }
    if (r.heat_score >= 45) { try writeLever(writer, n, "Preheat longer and use enough fat for contact; raise heat one step only after surface moisture is controlled."); n += 1; }
    if (r.gradient_score >= 55) { try writeLever(writer, n, "Stage the cook: gentle heat to warm the center, then brief high-heat sear/broil; or sear first then finish lower."); n += 1; }
    if (r.burn_score >= 55) { try writeLever(writer, n, "Back away from the burn boundary: lower heat after first color, flip/move earlier, and add sugary glaze only near the end."); n += 1; }
    if (r.ingredient_score >= 40) { try writeLever(writer, n, "Tune chemistry cautiously: avoid acidic marinade on the searing surface; add a tiny sugar/protein source only if it fits the dish."); n += 1; }
    if (n <= 4) { try writeLever(writer, n, "Give the surface uninterrupted contact time; too-frequent stirring resets browning unless burning is starting."); n += 1; }
    if (n <= 4) { try writeLever(writer, n, "Record the one changed variable so the next attempt calibrates your pan, burner, and batch size."); }

    try writer.print("\nSafety boundary: Maillara manages browning quality only. Still follow food-safety temperatures, allergy constraints, and spoilage judgment.\n", .{});
}

pub fn applyObservationToken(obs: *Observations, token: []const u8) bool {
    if (normalizeEq(token, "steam") or normalizeEq(token, "steaming")) { obs.steam = true; return true; }
    if (normalizeEq(token, "pale")) { obs.pale = true; return true; }
    if (normalizeEq(token, "patchy")) { obs.patchy = true; return true; }
    if (normalizeEq(token, "burned") or normalizeEq(token, "black")) { obs.burned = true; return true; }
    if (normalizeEq(token, "bitter")) { obs.bitter = true; return true; }
    if (normalizeEq(token, "raw-center") or normalizeEq(token, "raw")) { obs.raw_center = true; return true; }
    if (normalizeEq(token, "cold-center") or normalizeEq(token, "cold")) { obs.cold_center = true; return true; }
    if (normalizeEq(token, "dry-interior") or normalizeEq(token, "dry")) { obs.dry_interior = true; return true; }
    if (normalizeEq(token, "stuck") or normalizeEq(token, "sticking")) { obs.stuck = true; return true; }
    if (normalizeEq(token, "soggy-rest") or normalizeEq(token, "soggy")) { obs.soggy_rest = true; return true; }
    return false;
}

pub fn parseObservationsCsv(obs: *Observations, csv: []const u8) void {
    var it = std.mem.splitScalar(u8, csv, ',');
    while (it.next()) |raw| {
        const token = std.mem.trim(u8, raw, " \t\r\n");
        _ = applyObservationToken(obs, token);
    }
}

test "water limited crowded wet vegetables" {
    const a = Attempt{ .food = .vegetables, .method = .sheet_pan, .mass_g = 900, .vessel_area_cm2 = 700, .pieces = 30, .wetness = .wet, .observations = .{ .steam = true, .pale = true } };
    const r = analyze(a);
    try std.testing.expectEqual(State.water_limited, r.state);
    try std.testing.expect(r.moisture_score >= 75);
}

test "burn boundary catches bitter high heat bread" {
    const a = Attempt{ .food = .bread, .method = .toaster, .heat = .high, .minutes = 3, .sugar_level = 2, .observations = .{ .burned = true, .bitter = true } };
    const r = analyze(a);
    try std.testing.expectEqual(State.burn_boundary, r.state);
}

test "gradient limited black outside raw center" {
    const a = Attempt{ .food = .cheese_sandwich, .method = .skillet, .heat = .high, .thickness_mm = 38, .observations = .{ .burned = true, .cold_center = true } };
    const r = analyze(a);
    try std.testing.expectEqual(State.gradient_limited, r.state);
}

test "heat limited pale dry low burner" {
    const a = Attempt{ .food = .tofu, .wetness = .dry, .heat = .low, .minutes = 8, .observations = .{ .pale = true } };
    const r = analyze(a);
    try std.testing.expectEqual(State.heat_limited, r.state);
}

test "ingredient limited acidic low chemistry" {
    const a = Attempt{ .food = .other, .wetness = .dry, .heat = .high, .sugar_level = 0, .protein_level = 0, .acidic = true, .observations = .{ .pale = true } };
    const r = analyze(a);
    try std.testing.expectEqual(State.ph_ingredient_limited, r.state);
}

test "csv observations parser" {
    var obs = Observations{};
    parseObservationsCsv(&obs, "steam,pale, raw-center, soggy");
    try std.testing.expect(obs.steam and obs.pale and obs.raw_center and obs.soggy_rest);
}

test "enum parsers accept aliases" {
    try std.testing.expectEqual(Food.cheese_sandwich, parseFood("grilled-cheese").?);
    try std.testing.expectEqual(Method.sheet_pan, parseMethod("sheet").?);
    try std.testing.expectEqual(Wetness.damp, parseWetness("moist").?);
    try std.testing.expectEqual(Heat.medium, parseHeat("med").?);
}

test "report includes state and safety" {
    var buf: [4096]u8 = undefined;
    var stream = std.io.fixedBufferStream(&buf);
    const a = sampleAttempt();
    try writeReport(stream.writer(), a, analyze(a));
    const out = stream.getWritten();
    try std.testing.expect(std.mem.indexOf(u8, out, "Primary state") != null);
    try std.testing.expect(std.mem.indexOf(u8, out, "Safety boundary") != null);
}
