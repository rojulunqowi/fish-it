# Architecture 1.1.0

Bootstrap creates the runtime, state, configuration, services, module manager and UI. Each module owns a cleanup scope. The source tree is mapped into the Studio place and a cached factory loader is generated for the standalone bundle.

DataService accepts explicit local observations. State retains bounded histories, collection counts and per-fish size ranges. LibraryService manages favorites and filters. WaypointService owns saved coordinates. ShopMonitor tracks observed price and availability changes.

ActionService accepts an allowlisted set of game-owned local BindableFunctions. It serializes each action name, tracks provider generations and reports actual return values. FishingControl captures the original stop provider for cleanup. GameAutomation, AutoBuy and AutoSell are opt-in session modules. No action providers are bundled.

SalePlanner requires the game's observed rarity order, excludes favorites and unknown or duplicate item names, and protects the selected rarity and above. AutoBuy requires game currency, a budget and explicit selected names. Providers must enforce permissions and current state on the server.

The UI uses PageKit, reusable controls, a modal system, a live console and responsive navigation. Stop All stops modules and pauses observation. An in-flight game action may finish after Stop All.
