# El Tiempo (Synapse Metronome)

A low-CPU, hackable Godot 4 rhythm sandbox featuring a drift-free 420-PPQ clock, Bank A/B mixed-meter chaining, blackout bar windows, and a portrait green CRT synaptic hexagon UI.

## Phased Setup
1. **Phase 1A:** Repo folders, `project.godot` (720x1280 portrait), and smoke-test scene.
2. **Phase 1B:** Pure decoupled `core/` + `interpreter/` engine with keyboard audio test harness.
3. **Phase 1C:** Procedural synaptic hexagon UI (`HexButton`, `HexBloom`, `SequencerStrip`) + green CRT shader.