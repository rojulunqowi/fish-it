# Testing report

## Passed

- Luau Web 1.5.1 compiled all source, test, entry and generated bundle chunks.
- Core, module, observation, validation and sale-planning tests passed.
- Configuration, storage, provider registration, action dispatch, stale callbacks, auto buy, auto sell and event automation passed with simulated APIs.
- Desktop and narrow client simulations exercised all pages, navigation, toggles, presets, camera cleanup, console and Stop All.
- Generated Studio files were checked as XML and the default configuration as JSON.
- The package lock passed a clean npm ci in a scratch directory.
- A local Git index check confirmed the generated release files remain unchanged after rebuilding.

## Limits

The simulated API uses fixture JSON and in-memory file storage. Pixel rendering, actual touch/keyboard behavior, real camera movement, game-owned action providers and network requests were not verified. Studio test places are provided for validation on the target installation.

Open AZVA-Fish-It-tests.rbxlx in Studio, press Play and inspect Output for AZVA_TEST results. Test each provider in a game you control before enabling any automation.
