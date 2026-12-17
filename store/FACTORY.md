# Store-art factory (islamicquiz)

Machine-readable description: `store/factory.json` (package
`com.roidnet.islamicquiz`, version 1.0.0+4, languages ar/en).

## Contract

Per language: Play 8 phone (1080x1920) + 1 feature graphic (1024x500);
Apple 10 phone (1320x2868) + header 3840x1646 + search 3840x2560.
Extra per language: 10 at 1179x2556 + 10 iPad 2048x2732.
Totals: 42 basic + 40 extra = 82 files.

Scene order (both languages): real question, checked explanation/source,
duel, categories, daily, home, guide, settings, reminder, progress/count.
Each scene uses its own screen; the home screen is not repeated behind
different headlines.

## Flow

1. Capture (needs separate approval to run in CI):
   - Android: `tool/emulator_shots.sh` / `tool/emulator_smoke.py` on an
     Android emulator -> `build/emulator-shots/`.
   - Flutter test engine: `test/store_shots_test.dart` -> `build/store_shots/`.
   - Apple: true iOS captures need an iOS simulator/device environment.
     Android or test-engine captures are never labelled as iOS captures;
     `provenance.json` records the real source of every file.
2. `python3 tool/prepare_final_shots.py` maps captures by language + scene
   into `build/final-shots/<lang>-<scene>.png`, verifies visible UI markers
   from the local UI dump when one is declared, fails loudly on any missing
   scene, and writes `build/final-shots/provenance.json` (scene, language,
   source, original path, SHA-256, time). UI dumps and device logs are
   checked locally only and are never copied or uploaded.
3. `python3 store/make_final_store_art.py` composes the 82 files into the
   isolated `build/store-art-preview/` by default and refuses to run when a
   required shot is missing. It writes into the `fastlane/` tree only with
   the explicit `--write-fastlane` flag.

Latin digits only; no phone number text in any headline.
Tests: `python3 -m unittest tool.test_factory -v` (from repo root).
