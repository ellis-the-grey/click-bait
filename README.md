# El Tiempo (Working Codename: Click Bait)

An offline-first, open-source Godot 4 rhythm utility and practice sandbox by **earreverent** (`earreverent.com`). Features a drift-free 420-PPQ clock, Bank A/B mixed-meter chaining, blackout bar training windows, and a procedural green CRT hexagonal interface designed to be intuitive for both musicians and non-musicians.

## Philosophy & Distribution
* **100% Offline:** Everything runs locally on your device. No internet connection, no accounts, no ads, and no tracking.
* **Open Source (MIT):** The complete source code is open on GitHub so anyone installing this app can inspect every line of code, modify it, or compile it themselves.
* **Convenience Model:** Pre-built binaries and APKs are not published in GitHub Releases. If you want a ready-to-install, signed Android build on Google Play (with an optional $0.99 one-time lifetime unlock), that convenience supports ongoing development.
* **External Resources:** Any links to outside guitar or theory tools are strictly external third-party websites unrelated to **earreverent**.

## Architecture
* `core/` -- Drift-free 420-PPQ `TickEngine`, `BankState`, and pre-baked PCM `ClickPlayer`.
* `interpreter/` -- `ChainRouter` for Bank A/B mixed-meter routing and audible/visual/blackout bar cycles.
* `ui/` -- Procedural hexagonal UI (`HexButton`, `HexBloom`, `SequencerStrip`).
* `shaders/` -- Green phosphor CRT post-processing shader.
* `modules/` -- Plug-in practice drills and fretboard syllabus hooks.

## Localization Roadmap
Localization is split into two explicit tiers so support expectations stay transparent:

### Fully Supported (Launch Target)
* English (`en`)
* Spanish (`es`)
* Latin American Spanish (`es-419`)
* Portuguese (`pt-BR`)
* German (`de`)
* French (`fr`)
* Japanese (`ja`)
* Korean (`ko`)
* Simplified Mandarin (`zh-Hans`)
* Latin (`la`)

### Experimental / Active Test Case (WIP)
* **Arabic (`ar`)** -- *Not yet fully supported.* Arabic is the first active testbed in a broader localization effort to dial in RTL layout, font shaping, and musical terminology before expanding to additional languages.

## License
Released under the [MIT License](LICENSE).
