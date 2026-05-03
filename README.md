# Maillara

Maillara is a local-first Zig CLI for diagnosing home-cooking browning failures and generating a practical **Maillard browning control card**. It translates kitchen observations (wet surface, pan crowding, pale food, burning, raw center, soggy rest) into likely control states and next-attempt levers.

This tournament build adapts the original web-app concept into a command-line diagnostic/report generator.

## What it diagnoses

Maillara focuses on four core instruments:

1. **Moisture and crowding risk** — estimates whether evaporative cooling and pan load are blocking browning.
2. **Heat and sugar burn boundary** — flags when more heat will likely produce bitter/black burning instead of better crust.
3. **Browning failure classification** — classifies attempts as water-limited, heat-limited, dwell-time-limited, gradient-limited, pH/ingredient-limited, burn-boundary, or balanced.
4. **Next-attempt control card** — outputs concrete changes such as drying, spacing, staging heat, delaying sugary glaze, or preheating longer.

Safety note: Maillara manages browning quality only. It is not a food-safety thermometer, allergy guide, or spoilage judge.

## Requirements

- Zig 0.14.0 or newer
- No external runtime dependencies

## Build / install locally

```bash
cd ~/builds/maillara
zig build
```

The binary is installed at:

```bash
./zig-out/bin/maillara
```

Optionally copy that binary somewhere on your `PATH`.

## Usage

Show help:

```bash
./zig-out/bin/maillara --help
```

Run the built-in sample diagnosis:

```bash
./zig-out/bin/maillara sample
```

Analyze from flags:

```bash
./zig-out/bin/maillara analyze \
  --food vegetables \
  --method sheet-pan \
  --goal "crisp browned roast vegetables" \
  --mass-g 1000 \
  --pieces 35 \
  --area-cm2 900 \
  --wetness wet \
  --heat medium \
  --minutes 18 \
  --obs steam,pale,soggy
```

Analyze a black-outside/cold-center grilled cheese problem:

```bash
./zig-out/bin/maillara analyze \
  --food grilled-cheese \
  --method skillet \
  --heat high \
  --thickness-mm 40 \
  --minutes 4 \
  --sugar 2 \
  --obs burned,cold-center,bitter
```

Analyze from JSON:

```json
{
  "food": "mushrooms",
  "method": "skillet",
  "goal": "deep brown, not soggy",
  "mass_g": 450,
  "pieces": 22,
  "vessel_area_cm2": 520,
  "thickness_mm": 16,
  "wetness": "wet",
  "heat": "medium",
  "minutes": 9,
  "sugar_level": 1,
  "protein_level": 1,
  "observations": ["steam", "pale", "soggy-rest"]
}
```

```bash
./zig-out/bin/maillara analyze --json attempt.json
```

## Test

```bash
cd ~/builds/maillara
zig build test
```

The test suite covers rule classification, observation parsing, report generation, and integration-style smoke tests.

## Project layout

- `src/main.zig` — thin CLI argument parsing and command dispatch
- `src/lib.zig` — browning domain model, scoring rules, report writer, tests
- `tests/test_integration.zig` — integration-style tests using the library
- `build.zig` / `build.zig.zon` — Zig build configuration
- `.gitignore` — Zig build artifacts and job markers
