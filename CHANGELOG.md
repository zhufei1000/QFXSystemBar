# QFXSystemBar

## 1.16.10 (2026-12-27)

- Choose from six icon styles in Micro Menu settings. Relic Emblems adds detailed fantasy artwork. Solar Duo uses two tones and a spiral hearthstone.
- Phosphor replaces Tabler. Players who selected Tabler will see Phosphor automatically. Other style selections and addon shortcuts are unchanged.
- Solar Duo and Relic Emblems each include 18 height-matched 256px icons with trilinear filtering in both the menu and settings preview.

## 1.16.9 (2026-12-23)
- Stop rewriting the registered Blizzard Settings category/panel name when the options entry refreshes (at login and on live language switches). Modifying the category after `Settings.RegisterAddOnCategory` tainted the settings list, which could surface as `ADDON_ACTION_FORBIDDEN: IsUserOAuthed()` while opening or searching the game Settings. The panel title, description, and button still refresh live; the sidebar category name now updates on the next UI reload.

## 1.16.8 (2026-12-17)
- Stop info-bar labels clipping inside equal-width cells when the text size is raised while other cells still have spare padding. Text cells now borrow unused padding from shorter labels using the measured string and trim the per-side gutter to 2 px. When the measured labels plus icon/crest shares exceed the configured width, each label keeps its full measured width and the row extends past the background without clipping or overlapping; raise the Info Bar Width slider (up to 900 px) to cover it. The layout also reflows after font or live-text width changes.
- Size each info-bar text button from the rendered `GetStringHeight()` metric (with the size-based formula as fallback) and turn off per-item child clipping for every InfoBar cell, so intermediate point sizes such as 12/13 or 13/14 cannot lose glyph edges to a slightly short cell rect. Font size remains independent of the bar background, and the per-bar height slider now supports 12–80 px so users can enlarge the background around their chosen text instead of shrinking the font.
- Reduce runtime event and hover CPU: bag-owning events no longer rescan every owned hearthstone candidate or rebuild the open configuration page's cached widgets; the cache is invalidated in O(1) and refreshed on the next random click. Bag-badge refreshes only when that button and badge are enabled, and unchanged badge values skip FontString/style writes. FPS tooltips cache each addon's loaded flag with the existing memory snapshot instead of re-querying every addon each second, and cache invalidation on `ADDON_LOADED` refreshes it once. Info-bar ticker updates reflow only the strip whose text width changed.
- Reduce settings-drag CPU: colour swatches use the same light write path as sliders instead of rebuilding every settings row per drag tick; badge font/colour changes restyle cached counter values; icon and clock colour changes recolour existing regions without rebuilding the secure micro menu. Top-center preview dragging no longer re-anchors the protected target every frame: coordinate feedback is throttled to 20 Hz and the final anchor is applied once on release.
- Remove redundant implementation and stale runtime assets: delete the duplicate Options.lua default-button-order getter in favour of `Defaults.lua`, drop the unused `pill-crisp.blp` runtime texture and its no-op QFXWidgets setting call while keeping the source PNG. Keep both ManagerSettings.lua files (main and hosted settings), compatibility branches, shared QFXWidgets code, backups, tests and release archives.

## 1.16.7 (2026-12-14)

- On Retail 12.1.7, route the micro-menu bag icon and the info bar's free-slot shortcut through Blizzard's bag buttons. Opening bags directly from addon Lua could taint item slots and block right-click use with `ADDON_ACTION_FORBIDDEN` for `UseContainerItem`.
- Outside combat, open missing bags or close the full set, including a separate reagent bag. During combat the micro-menu icon follows the native backpack button and the movable info bar's bag shortcut is unavailable. Forever keeps its existing behavior.

## 1.16.6 (2026-12-05)

- Give the Forever Legacy button its own shield icon in all four micro-menu styles. Legacy is enabled by default on Forever, and existing button preferences are respected.

## 1.16.5 (2026-12-04)

- Declare Retail 12.1.7 (interface 120107) in all five TOCs and keep WoW: Forever 1.60.1 (16001) in the same package. The 12.1.5 declaration made the whole package show as out of date on 12.1.7 clients.
- Checked against the 12.1.7.71263 generated API baseline: none of the 29 removed symbols, the 203 changed contracts, the renamed constant tables, the relocated Edit Mode enum values, or the tightened secret restrictions touch anything this addon calls. Two contract drifts do reach the addon and neither is breaking: `GetInstanceInfo` gained an eleventh return (`instanceServerID`, the addon reads argument 8) and `SetFrameStrata` now accepts secret arguments when untainted (the addon only passes literal strata names).
- Cross-checked the 12.1.7 UI source for the frames the addon depends on: `MicroMenu`, `MicroMenuContainer`, `BagsBar`, the bag slots, `QuickJoinToastButton` and all twelve native micro buttons still exist, and the rewritten `Blizzard_MicroMenu` only removed internals the addon never calls (`MicroMenuPositionEnum`, `MicroMenu:GetPosition()`, the queue-status anchors).
- No runtime, SavedVariables, settings or locale changes.

## 1.16.4 (2026-11-24)

- Stop writing `MicroMenu`'s own alpha in every native-menu mode. Hiding and mouseover fading now act on `MicroMenuContainer`, the ordinary Edit Mode container; `MicroMenu` itself is never given an addon-written alpha. The Forever `BackgroundArt` / `BorderArt` regions are still faded separately.
- Remove direct writes to native micro-button `Alert` regions; `MainMenuMicroButton_HideAlert` remains the only owner. The Forever art alpha is cached, so a visibility refresh no longer re-sends identical writes.
- Reclaim the native `MicroMenu` after pet battles and vehicles. If Blizzard leaves it docked under `PetBattleFrame` or `OverrideActionBar`, the addon restores its parent to `MicroMenuContainer`, runs the container layout, restores the cached home anchor, and re-applies the QFX visibility state. Combat-locked cases are deferred to `PLAYER_REGEN_ENABLED`.
- Cover the reclaim path in `NativeVisibility`: pet-battle dock restoration, cached anchor, no `MicroMenu` alpha write, and combat deferral.
- Restore the hover enlarge animation on every micro-menu icon, including during combat. The animation only resizes QFX's own Texture and never touches a secure button's click rect, attributes or shown state; the previous combat/`IsProtected` split made some icons animate and others not, with no action-bar safety benefit.
- Restore hover feedback on the MeetingStone button when LycheeGroup hosts its floating logo. Lychee replaces the QFX icon with its own logo texture; that hosted texture now scales with the same 1.2x factor and restores its original scale when the pointer leaves or the host changes.

## 1.16.3 (2026-11-22)

- **Intentional behavior:** to keep the action-bar taint fix safe, hover scaling is skipped for protected icon regions while in combat. Some micro-menu buttons therefore do not play the enlarge animation during combat. Unprotected icons and all out-of-combat hover still scale normally; this is a deliberate guard, not a bug.
- Stop hiding the protected `MicroMenu` frame when the native micro menu is set to hidden. The native visibility policy now hides the ordinary `MicroMenuContainer` instead (falling back to `MicroMenu` only on clients without that container). Hiding `MicroMenu` itself tainted Blizzard's shared `ActionBarController`; a later `UpdateShownButtons` pass could then report `ADDON_ACTION_BLOCKED` for an arbitrary bar button such as `MultiBar5Button1:SetShown()`.
- Never issue a redundant container `Hide()`/`Show()`: the protected calls now run only on a real shown-state edge instead of on every visibility refresh. The native menu is also kept at alpha 0 while hidden, so a `MicroMenu` that Blizzard docks into the vehicle/pet-battle UI stays invisible without touching its protected shown state.
- Keep the fix container-only: secure micro-menu/bag buttons, their scripts and their hook tables remain untouched. The `NativeVisibility` regression was updated to assert that `MicroMenu` itself is never hidden or re-hooked.
- Fade `MicroMenu.BackgroundArt` and `BorderArt` while the native micro menu is hidden. WoW Forever frames its micro menu with those regions, and they live outside the hidden Edit Mode container, so the ornate strip could remain behind the QFX clock. Alpha only: the regions are never hidden or re-hooked.
- Allow hover-icon scaling in combat when the icon region itself is not protected. The guard now asks the region through `IsProtected()` instead of blanket-disabling combat hover; protected regions still skip the resize, and the combat-end reset still restores any icon left enlarged.
- Stop issuing a redundant `Hide()` from the deferred native-menu re-hide path and preserve the original pre-hide shown state when Blizzard re-shows a suppressed container. Both were residual taint/restoration edge cases found in the post-fix audit.
- Harden two more post-fix edges: read a secret alpha without arithmetic before starting a fade, and fade a native micro-button alert with `SetAlpha(0)` instead of `Hide()` from delayed cleanup timers. Neither path can now hand a protected visibility/alpha operation to Blizzard's action-bar update loop.

## 1.16.2 (2026-11-16)

- Fix the combat taint that could flood the UI with `ADDON_ACTION_BLOCKED` for `MultiBarBottomLeftButton1:SetShown()` and stop action-bar cooldowns from updating. The native micro menu and bag bar are now hidden only through their ordinary `MicroMenu` and `BagsBar` containers instead of hiding each secure micro-menu and bag button individually. Directly hiding `MainMenuBarBackpackButton`, the bag slots or the micro buttons tainted Blizzard's secure frames; the buttons now keep their native scripts, shown state and hook tables.
- Stop adding a hide hook to every native micro-menu/bag button; the container `OnShow` hook now owns the re-hide policy and still defers protected hides until combat ends. Hover fades and alert cleanup continue to read the native buttons without changing their visibility.
- NativeVisibility regression updated to assert that no secure child button is hidden or re-hooked and that container-only restoration leaves originally hidden buttons hidden.

## 1.16.1 (2026-11-08)

- Fix the micro-menu clock colon occasionally rendering as two solid black dots. Pin the black outline backings below the coloured dots with explicit draw sublevels, and let the one-second blink fade only the colon anchor so region visibility has a single owner. Appearance, spacing and blink rate are unchanged.
- Match the manager's native takeover contract. Expose `QFXSystemBarAPI.OpenNativeOptions` with native window and page entries that bypass the managed route, and honour a false return from `OpenAddonSettings` at every launcher so a declined manager open (combat lockdown, unloaded config, blocked addon class) still falls back to the addon's own settings window instead of silently doing nothing.
- Fix a drag-reorder Lua error when only one icon button is enabled: dropping it left of the clock inserted at position 0 and aborted the whole move before the order was saved.
- Run the Forever settings migration before the defaults merge at login, so an upgrading player's old PlayerSpells toggle is inherited by the new SpellBook/Legacy entries instead of being overwritten by defaults.
- Keep hover icon scaling and badge anchoring out of combat lockdown, and restore base icon sizes once combat ends so an icon hovered before combat cannot stay enlarged.
- Keep the micro menu fully shown while drag-unlocked. The DIALOG-strata drag overlay never inherits the menu's fade alpha and blocked mouseover reveal, so a faded-out unlocked menu could not be hovered back into view.
- Resolve option defaults lazily for load-on-demand InfoBar keys, so reading or resetting a row built before InfoBar loaded uses the injected default instead of nil.
- Drop a duplicate MeetingStone broker before it takes an info-bar span: a second strip no longer reserves a blank cell and loses that much item budget. The owning strip keeps its broker across refreshes.
- Gate the warband-bank gold query with `issecretvalue`/`canaccessvalue` before any arithmetic instead of probing the restriction with pcall, and make the rich gold tooltip's left-click hint follow the current currency/bag-slot toggle.
- Align settings UI with runtime behavior: icon spacing slider minimum is 0 (the renderer clamps negatives), the info-bar preview line thickness clamp matches the slider maximum of 6, and the manager's info-item grid enforces the weighted budget through its setValue path instead of a raw count cap.
- Ellipsize overlong settings navigation labels (English group names) to the button box and show the full text on hover.
- Add the 8 missing keys to the deDE/esES/esMX/frFR/itIT/koKR/ptBR/ruRU locale packs; all ten packs now carry the same 564 keys.
- Validate 22 Lua regression suites, including new regressions for the drag crash, the Forever login migration order, load-on-demand defaults and the duplicate MeetingStone broker, each confirmed to fail against the pre-fix code. SavedVariables declarations and player data are unchanged.

## 1.16.0 (2026-11-05)

- Support only Retail 12.1.5 (120105) and WoW: Forever 1.60.1 (16001) in the same package. Remove older Retail interface declarations from all five modules.
- Hide both MDT entries and block its launcher on Forever. New Forever settings show the native micro menu and bag bar by default; preserve saved visibility modes and Retail defaults.
- Add WoW: Forever interface 16001 to all five addons and a shared compatibility layer.
- Forward the existing talents entry to Forever's TalentMicroButton; add separate spellbook and Legacy entries, preserving existing toggles and relative order during migration.
- Use C_SpecializationInfo for specialization text and loot/talent menus. Keep the native professional and group-finder button implementations.
- Respect Forever micro-menu game rules in runtime, standalone settings and manager-hosted settings. Hide Retail-only Vault, Mythic+ score and Midnight crest entries without clearing their saved selections or charging them against the info-bar item limit; omit the warband-bank query.
- Resolve Forever's random mount action from usable collected mounts instead of Retail favorites, with labels in all ten locale packs. Keep existing hearthstone ownership/usability filtering and optional third-party entry points.
- Update the automatic packager to 2.7.0 so Forever is tagged with its own game flavor. Validate the exact supported interfaces and version consistency before publishing.

## 1.15.0 (2026-10-23)

- Add Lychee LFG support to the MeetingStone micro-menu button and info-bar item, including localized names, window toggling and late addon loading. Preserve the existing provider priority.
- Host Lychee's native floating entry and application popup through its version-1 API while keeping the configured MeetingStone icon. Support host transfer, live status, standalone restoration, compatibility opt-out and foreign owners.
- Match Lychee's native window entry with a direct, synchronous ToggleWindow call. Combat opening was confirmed in-game with no new errors after reload; other group-finder providers keep their existing behavior.
- Fix session gold income, spending and net displaying zero, and correct copper-valued spending formatting. Refresh an owned gold tooltip when money changes; preserve existing records.
- Stop hidden info-bar/menu polling, share repeated text queries, reuse sorted system snapshots, merge combat-end refreshes and coalesce floating retries. Refresh Lychee layout/artwork only when it changes, and unsubscribe idle placement/combat-repair listeners.
- Remove two unused provider placeholders and omit 64 artwork-source/redundant-format files from runtime packages while retaining generator inputs. Keep existing release archives safe from development builds.
- Validate 19 Lua regression suites, installed Lychee Core/Host/API contracts, all runtime Lua/TOC references and two package tests. SavedVariables declarations and player data are unchanged.

## 1.14.11 (2026-10-19)

- Fix a Lua error raised from the shared settings factory: a disabled row, checkbox or colour swatch whose reason getter produced no text handed the getter function itself to the tooltip text setter, which reported `bad argument #2 to '?' (Usage: self:SetText(text [, color, alpha, wrap]))`. Disabled reasons now resolve to a string, and a predicate that reports "disabled" without a reason simply shows no tooltip.
- Resolve dropdown and icon-picker item getters the same way, so a getter that returns nil falls back to an empty list instead of the function (`ipairs`/`#` on a function).
- No settings, SavedVariables, TOC directives or runtime feature changes; the five modules share the 1.14.11 version. All 15 Lua regression suites and the release-package checks pass; the affected hover paths still need an in-game confirmation.

## 1.14.10 (2026-10-16)

- Use the same left-click macro-window toggle in and out of combat; remove the separate right-click close action. Follow native panel visibility even when opened or closed through Esc or another launcher, and retain Blizzard's close/save handling.
- Read visibility through an addon-owned protected child from the secure click wrapper, without acquiring a combat handle to the ordinary macro window. The shortcut works with the original macro UI and with its layout enlarged by QFXAddonManager.
- Preserve Blizzard OnShow handlers when hiding/restoring the native micro menu and bag bar, retain prior visibility, and defer queued protected changes when combat begins.
- Update the macro-button tooltip in all ten locale packs. All 15 Lua regression suites, runtime Lua syntax and release-package checks pass; actual in-game combat and taint behavior still require client verification.

## 1.14.9

- Declare WoW 12.1.5 compatibility in every bundled addon.
- Support QFXAddonManager hosted settings and include the current information-bar improvements and configuration assets.

### Additional changes included in 1.14.9

- Add five Midnight upgrade crest items to the info bars (Adventurer through Myth): currency icon with a live amount, a weekly-progress tooltip using `quantityEarnedThisWeek` against the weekly cap, and a 0.4-slot weighted span so a full row of crests shares two ordinary cells. Each crest is enabled per bar and disabled by default; verified against Live 12.1 currency IDs. Preserve all version numbers.

- Add account gold tracking to the gold tooltip: each character's gold is recorded at login and on money changes, listed newest first with character totals, the warband bank reading and the existing session profit/loss. Ctrl+Left Click clears the records after a 5-second confirming second press and immediately re-records the current character. Preserve all version numbers.

- Add the new crest and account-gold strings to all ten locale packs, keep the weighted item budget visible in the settings status row (one decimal), and cover crest registration plus the account gold record/summary/clear flow in regression tests.

- Respect the settings host's title ownership when rendering composite position controls; avoid repeating the page or section title while retaining descriptions and standalone headings. Preserve all version numbers.

- Route all settings entry points to QFXAddonManager when available, retaining independent operation otherwise. Expose the existing options/apply model through the shared extension host; keep lazy loading, individual page scroll state and factory controls. Use factory lists for embedded ordering and leave the provider theme intact. Preserve all version numbers.

- Correct shared border anchors so the visible outline covers the frame's full width and height; avoid double-painted corners. Keep checkbox backgrounds and selected fills on the same pixel geometry, restoring square outlines and equal insets.
- Use a rectangular settings switch with a square thumb and the existing 75ms slide and QFX colors. Round thumb insets to the nearest screen pixel with a 2px minimum on every side, preventing fractional scale from reducing them to a single pixel. Preserve version numbers.
- Replace the settings dropdown's V glyph with a white Lucide chevron texture and mipmapped BLP media; preserve hover tint and existing version numbers. Use 128px source art, individually rasterized vector mip levels and a slightly heavier stroke for clearer compact rendering.

## 1.14.8 (2026-10-10)

- Add optional Great Vault and MRT micro menu buttons, combat-compatible panel toggles, and MRT click-to-close behavior. Preserve existing visibility and order settings.
- Ship matching white transparent MDT, MRT and Great Vault icons with normalized visible sizes, 256px DXT5 textures, vector mip levels and trilinear filtering.
- Add Mycomancer's Hearthspore to owned hearthstone choices and the random cosmetic hearthstone pool; add clock middle-click to reload outside combat.
- Add live Great Vault progress to the micro menu tooltip, using the game's activity counts, seasonal thresholds and unlocked reward slots.
- Add optional text-only Vault, MRT and MDT entries to each info bar's content/order settings. Reuse the menu shortcuts' toggles and combat/loading behavior; Vault text shares the progress tooltip.
- Unify the micro menu and info bar's Great Vault tooltips through one core renderer, matching the native panel, colors, spacing and click hint without requiring the info-bar module to load.
- Stop hover refresh immediately when an info item or menu button hides, and stop polling when a menu fades out or another frame owns the tooltip. Keep disabled info items from retaining tickers and prevent time/vault updates from hiding or replacing another tooltip.
- Remove unreachable legacy ticker cleanup, unused Vault tooltip metadata and obsolete MRT opening hints. Exclude developer instructions and audit notes from release archives.
- Validate 13 Lua regression suites, 22 runtime Lua files, all ten locale packs and the five-module release package. Actual client rendering and combat interaction still require in-game verification.

## 1.14.7 (2026-10-10)

- Make MRT left-click toggle its options window. MRT's compartment and slash entry points only open the panel; close an already shown `MRTOptionsFrame` directly, otherwise keep using the original opening/loading entry points.
- Preserve combat open/close for loaded MRT and out-of-combat lazy loading. Follow actual frame visibility when MRT is opened or closed through another launcher.

## 1.14.6 (2026-10-10)

- Reduce jagged outlines on MDT, MRT and Great Vault by selecting trilinear mip filtering in the live menu and configuration/drag previews. The 256px icons were being displayed with the default linear filter after 1.14.5, causing undersampling at small menu sizes.
- Keep the client-displayed DXT5 assets, fresh paths, artwork and normalized size from 1.14.5 unchanged. Offline sampling comparison covers 24-48px and subpixel positions; client appearance still requires confirmation after reload.

## 1.14.5 (2026-10-10)

- Fix garbled MDT, MRT and Great Vault textures reported in the client after 1.14.4. Replace RAW3/BGRA with the existing menu icons' BLP2/DXT5 format, retaining 256x256 SVG rendering and nine mip levels.
- Use fresh `*-256.blp` paths to bypass cached old texture metadata, remove forced trilinear filtering, and keep the approved artwork, white transparency and normalized size. Remove the superseded BLP resources.
- Offline decoding validates texture data; actual client rendering still requires an in-game check.

## 1.14.4 (2026-10-10)

- Rebuild MDT, MRT and Great Vault from the existing SVG artwork at 256x256 with lossless BLP2/BGRA alpha instead of DXT5 edge quantization. Render each of nine mip levels directly from its vector source, preserving the approved artwork and normalized size.
- Use trilinear filtering for these three icons in the live menu and configuration preview, retaining the default filter for other icons. Keep pure white RGB in transparent pixels to avoid dark edge fringes.

## 1.14.3 (2026-10-10)

- Normalize Great Vault, MDT and MRT artwork padding with shared square texture crops. Match the visible scale of existing menu icons, preserve logo proportions and apply the same crops in all four themes and the settings preview.

## 1.14.2 (2026-10-10)

- Replace the MRT letter-circle artwork with a clean white vector tracing of MRT's original circular ring and slanted monogram. Remove the original dark disk and keep transparent negative space; retain the existing white icon behavior across themes.

## 1.14.1 (2026-10-10)

- Allow Great Vault clicks during combat by toggling the native frame directly. Load Blizzard_WeeklyRewards on the first click and avoid UIPanel dispatch that can close other panels.
- Allow an already loaded MRT to open during combat through its own entry point or slash handler, matching MDT. Keep missing-addon loading outside combat.
- Always use the bundled white MRT circular-outline icon in the live menu and settings preview, across all four themes and icon colors. Stop selecting MRT's native orange artwork.
- Verify combat open/close, first combat vault load, MRT public/slash combat calls, missing-core guards and white icon selection in regression tests. Client combat/taint behavior still requires in-game verification.

## 1.14.0 (2026-10-10)

- Add Mycomancer's Hearthspore (264367) to owned hearthstone choices and the cosmetic random pool. Use localized client item names, with translated fallbacks in all ten locale packs.
- Add optional, reorderable Great Vault and MRT buttons, disabled by default. Keep existing visibility/order settings; clicks are blocked in combat.
- Great Vault left-click toggles Blizzard's native weekly rewards panel, using its load-on-demand bootstrap. Ship an original white chest outline on a transparent background, shared by all icon themes.
- MRT left-click uses the addon's registered compartment entry point, with its /mrt handler as a fallback and optional loading on demand. Read MRT's own IconTexture metadata; use an original white MRT monogram if it is absent. Do not redistribute MRT artwork.
- Add clock middle-click to reload the interface outside combat, while keeping left-click calendar and right-click memory cleanup.
- Verify entry points against Retail Live 12.1.0.69933 and installed MRT 5330. Automated checks cover lazy loading, missing addons, combat, old settings, four icon themes, hearthspore ownership/usability/cooldown, and all ten locale packs; client interaction still needs an in-game check.

## 1.13.0 (2026-10-07)

- This release also includes the Macros button (left-click opens, right-click closes), independent extra-text font size, localized FPS/latency controls, and Discord/QQ/GitHub contact icons developed in the local 1.11.x and 1.12.x builds below.
- Fix mouseover fades so clock/blink and FPS tickers restart after the menu becomes visible and stop after it finishes fading out.
- Add an optional, reorderable MDT button. Left-click delegates opening/closing and lazy UI loading to Mythic Dungeon Tools' public ShowInterface API, with the registered /mdt handler as a compatibility fallback.
- Keep the button disabled by default, preserve saved visibility/order, and only attempt a missing core-addon load on a click outside combat. Installed MDT's own behavior controls calls once its API is available.
- Ship an MDT-inspired white shield/sword icon with a transparent background, shared across all menu themes and kept white under icon color settings. Include source attribution and the upstream license.
- Translate the button hint and missing-addon message in all ten locale packs. Verified integration against installed MDT 6.2.21 with its optional MythicDungeonTools_UI module; actual client interaction still requires in-game testing.

## 1.12.1 (2026-10-07)

- Add the skill's white GitHub contact icon beside Discord and QQ in settings. Clicking it opens the existing copy dialog with this addon's repository URL.
- Use the icon itself for hover highlighting across the contact row and translate the GitHub copy hint in all ten locale packs.

## 1.12.0 (2026-10-07)

- Add an independent 8–32 px extra-text font size in Micro Menu > Extra Text, shared by durability, friend/guild counts, bag slots, volume, FPS, and latency. Apply changes immediately without rebuilding secure buttons.
- Preserve the existing icon-derived extra-text size when migrating old settings. Clock and info-bar sizes remain independent.
- Translate the Game Menu FPS/latency toggle and tooltip, and the new size control, in all ten locale packs.

## 1.11.2 (2026-10-07)

- Fix Invalid frame handle errors when clicking Macros in combat: remove restricted references and the IsShown visibility query on the unprotected native MacroFrame.
- Use fixed SecureActionButtonTemplate actions: left-click opens via Blizzard's /macro command; right-click forwards to the native close button. These replace the previous left-click toggle in and out of combat.
- Update all ten locale packs with the separate open/close click hints. Keep saved button visibility and ordering unchanged.
- Regression checks forbid frame references, restricted wrappers, visibility queries, and addon click-handler replacements. Tests verify action configuration; the client's protected execution still requires in-game testing.

## 1.11.1 (2026-10-07)

- Allow the Macros button to open and close the native macro window during combat through SecureActionButtonTemplate and a secure click wrapper.
- Use Blizzard's /macro command to open and securely forward clicks to its native close button; preserve Blizzard's panel and macro-save behavior.
- Initialize Blizzard_MacroUI only when the optional button is enabled, before combat, and keep all frame-reference binding and wrapper setup out of combat.
- Verify against Retail Live 12.1.0.69933, UI source commit 09b9db7948abc9b9648dedaab51eb0cf3ee67b31. Automated tests emulate secure dispatch; actual client taint/combat behavior still requires an in-game check.

## 1.11.0 (2026-10-07)

- Add an optional Macros button to Button Order & Visibility, with drag ordering and matching GameIcons, Lucide, Tabler, and original-style fallback artwork.
- Left-click opens or closes the native macro window through Blizzard's load-on-demand ShowMacroFrame entry point. Combat clicks show the existing unavailable-in-combat message.
- Keep the new button disabled by default for both new and existing users; preserve current button visibility and order.
- Translate the new labels and messages for all ten locale packs and retain icon source attribution.

## [1.10.0](https://github.com/zhufei1000/QFXSystemBar/tree/1.10.0) (2026-10-05)
[Full Changelog](https://github.com/zhufei1000/QFXSystemBar/compare/1.9.1...1.10.0) [Previous Releases](https://github.com/zhufei1000/QFXSystemBar/releases)

- Performance: halve idle wakeups - info-bar coords ticker 1s to 2s and fps ticker 3s to 5s; drop the MeetingStone 10s poll (fully event-driven now); cache the 60-sample clock width scan per font
- Game Menu button: badge-style two-line FPS/latency readout (FPS on top, latency below) with the info bar's green/yellow/red thresholds and the same size as other extra texts; toggleable in Extra Text settings and on for fresh installs
- Game Menu hover: system tooltip (FPS, home/world latency, memory total) collapsed by default with Shift to expand the per-addon list, plus Left/Right click hints; hover-only refresh with zero idle cost
- Localization: add "Open Game Menu" and "Open AddOns" (translated for zhCN/zhTW, English fallback elsewhere)

## [1.9.1](https://github.com/zhufei1000/QFXSystemBar/tree/1.9.1) (2026-10-03)
[Full Changelog](https://github.com/zhufei1000/QFXSystemBar/compare/1.9.0...1.9.1) [Previous Releases](https://github.com/zhufei1000/QFXSystemBar/releases)

- Fix random hearthstone clicks by checking character usability and current cooldowns before the secure click, refreshing only the clicked random action, and updating cached ownership when toys or bags change. Keep a usable cooldown action when every eligible hearthstone is cooling down.

## [1.9.0](https://github.com/zhufei1000/QFXSystemBar/tree/1.9.0) (2026-09-23)
[Full Changelog](https://github.com/zhufei1000/QFXSystemBar/compare/1.8.22...1.9.0) [Previous Releases](https://github.com/zhufei1000/QFXSystemBar/releases)

- Add a skin-matching info-bar option (on by default) that follows the live UI theme - panel-colored bar bodies, accent-colored rails, the UI font and a themed volume panel; it updates live when the accent/theme changes and falls back to the QFX look when the skin provider is missing or its third-party skinning for this addon is off
- Tooltips: replace the "Left Click / Right Click / Middle Click" wording in micro-menu tooltips with the same inline mouse-button icons the info bars already use; works in all ten locales without touching any dictionary
- Info bars: size the text box from the font size (1.9x plus outline room) so tall UI fonts and CJK fallback glyphs are no longer clipped by SetClipsChildren
- MeetingStone: add a combat fix to the MeetingStone bridge that strips the protected UIPanel layout attributes from MeetingStone's main panel, so it can be opened in combat again without ADDON_ACTION_BLOCKED; it also silences the 12.1 LibShowUIPanel nil-delegate crash
- Performance: stop the clock and colon-blink tickers while the micro menu is faded out and restart them from every reveal path instead of polling a hidden bar forever
- Fixes: stop deleting keys while iterating the cached settings pages, fix the recursive IsAddOnLoaded fallbacks, keep the four shared info-bar defaults from being overwritten by the defaults table literal, add the missing clock-number Y-offset dependency, only watch for the optional skin provider before login, and skip disabled items when the skin looks change
- Cleanup: remove dead code (unused renderers, orphan option-map entries, unreferenced APIs, obsolete migration markers, unreachable branches) and unused locale keys; add the missing "Close" translation
- Localization: keep all ten locales aligned at 494 keys; every addon Lua file passes syntax checks and the unit tests pass

## [1.8.22](https://github.com/zhufei1000/QFXSystemBar/tree/1.8.22) (2026-09-17)
[Full Changelog](https://github.com/zhufei1000/QFXSystemBar/compare/1.8.21...1.8.22) [Previous Releases](https://github.com/zhufei1000/QFXSystemBar/releases)

- Mounts: hide collected mounts restricted to the opposing faction from the info-bar click-action selectors; keep neutral mounts, random favorite and no action available without background polling.
- Settings: sync the embedded QFXWidgets factory to VERSION 51, increase row/control text to 14px and section titles to 15px, and use the complete mipmapped v3 brand watermark with its source colours.
- Performance: cache the available random hearthstones at login and draw from shuffled decks instead of rescanning toys for every selection; avoid high-frequency item-info refreshes and throttle on-demand addon memory/CPU scans.
- Cleanup: remove unused info-bar tooltip implementations, obsolete brand image variants and an outdated bundled README; exclude development tools from release packages.
- Tests: cover both faction mount lists, random hearthstone deck behaviour, factory refresh ownership and deferred startup loads; all addon Lua files pass syntax checks.

## [1.8.21](https://github.com/zhufei1000/QFXSystemBar/tree/1.8.21) (2026-09-16)
[Full Changelog](https://github.com/zhufei1000/QFXSystemBar/compare/1.8.18...1.8.21) [Previous Releases](https://github.com/zhufei1000/QFXSystemBar/releases)

- Info bars: add a mount item with independently configurable left, middle and right-click actions; collected mounts are searchable and Blizzard's native random-favorite mount action is included automatically
- Info bars: display primary professions, secondary professions and configured mount actions as cropped 18px native icons with a fixed 3px gap; mount tooltips identify all three mouse-button assignments
- Talents: left-clicking the specialization item now opens the saved talent-loadout menu, while right-click continues to select the loot specialization
- Settings: add localized mount controls and refresh the embedded QFXWidgets presentation with branded chrome, sharper rounded controls, improved sliders, tabs and section layout
- Assets: move the Game Icons, Lucide and Tabler micro-menu sets to mipmapped BLP artwork and add the new settings/brand textures used by the refreshed interface
- Compatibility: support the current 12.0.5 talent-loadout API with legacy fallbacks; keep all ten translated locales aligned with the expanded 492-key base set

## [1.8.18](https://github.com/zhufei1000/QFXSystemBar/tree/1.8.18) (2026-09-15)
[Full Changelog](https://github.com/zhufei1000/QFXSystemBar/compare/1.8.17...1.8.18) [Previous Releases](https://github.com/zhufei1000/QFXSystemBar/releases)

- Settings: expand the embedded QFXWidgets factory with refreshable notes/status rows, delayed tab-page refresh ownership, standalone control disabled states and consistent per-row refresh hooks
- Dropdowns: keep only one menu open, close menus with their host, match scaled anchors, add deterministic outside-click handling to searchable lists, and show item tooltips reliably
- Fixes: include section headers in header-plus-note layout height, reverse scrollbar thumb drag math to match visual movement, and keep drag-reorder row frames synchronized with their data order
- Fixes: commit text and slider edits once on focus loss/release while preserving Escape cancellation; improve left-click key capture and boolean-or-function disabled flags
- Fixes: preserve color-picker alpha/cancel values, retry LibSharedMedia discovery when it loads late, report failed sound playback correctly, and expose accurate dynamic list counts

## [1.8.17](https://github.com/zhufei1000/QFXSystemBar/tree/1.8.17) (2026-09-15)
[Full Changelog](https://github.com/zhufei1000/QFXSystemBar/compare/1.8.16...1.8.17) [Previous Releases](https://github.com/zhufei1000/QFXSystemBar/releases)

- Localization: complete the Italian (itIT) and Korean (koKR) locales - translated all 83 missing keys and ~110 English placeholder strings each, including the appearance, clock, info-bar and button-badge settings (480-key set)
- Localization: complete German, Spanish (esES/esMX), French, Portuguese and Russian - added the 16 keys missing since 1.8.14 (profession icons, nudge position, clock number offset, confirm, unknown) plus the remaining placeholders (Quests, Score, Mythic+, Credits, Game Icons, Vol); every locale now passes the deDE parity check with zero missing or untranslated entries
- Fixes: settings pages no longer cancel each other's refresh callbacks when switching pages, so position coordinates, info-bar counters and check grids stay live on cached pages
- Fixes: tooltips no longer replace existing hover feedback (button, dropdown and reset-row highlights work again), and the slider's per-frame OnUpdate only runs while dragging (menus and scrollbars too)
- Fixes: sliders commit once on release instead of every drag tick, notes measure their wrapped height before layout, factory menus keep the host refresh hook, and the check-grid limit check is a single pass
- Fixes: a combat-blocked micro-menu re-position is applied on PLAYER_REGEN_ENABLED instead of leaving the bar visually stale, and the position status text uses the already-translated strings
- Tests: add a QFXWidgets refresh-registry regression test (owner scoping with a foreign global owner) and extend the locale parity whitelist

## [1.8.16](https://github.com/zhufei1000/QFXSystemBar/tree/1.8.16) (2026-09-15)
[Full Changelog](https://github.com/zhufei1000/QFXSystemBar/compare/1.8.15...1.8.16) [Previous Releases](https://github.com/zhufei1000/QFXSystemBar/releases)

- Settings: rebuild the popup settings window on the QFXWidgets factory, embedded in this addon so the package stays self-contained; every control is factory-drawn now (blue/navy skin, compact rows, switches with a short slide animation, segmented pills, colour swatches without outlines, checkbox grids with a max-5 limit, factory scroll page with a self-drawn bar, factory tab navigation)
- Settings: replace the native close button, backdrop, scroll frame and page tabs with factory chrome; the window no longer closes together with the Blizzard options panel on the same ESC press (opt in with `QFXSystemBarNS.closeOnEscape = true`); remove the legacy UI builders (~970 lines)
- Settings: the button list and info-bar content pages use factory check grids (the per-bar 5-item limit is enforced and shown live), position pages collapse into one row (description left, four half-width nudge buttons right) with a live coordinate row and a factory reset row
- Fixes: dragging a slider no longer fights the page refresh (the value is committed once on release, the fill is whole-pixel), dropdown menus close through a click catcher so items always select, borders are sized in physical pixels so they are no longer shaved at fractional UI scales, long labels ellipsize after layout, and long menus scroll
- Localization: add the `Nudge Position` and `Current Position` keys (zhCN/zhTW); other locales fall back to English

## [1.8.15](https://github.com/zhufei1000/QFXSystemBar/tree/1.8.15) (2026-09-10)
[Full Changelog](https://github.com/zhufei1000/QFXSystemBar/compare/1.8.14...1.8.15) [Previous Releases](https://github.com/zhufei1000/QFXSystemBar/releases)

- Localization: complete the Brazilian Portuguese (ptBR) locale - translated all placeholder strings, added the 85 keys missing vs deDE/ruRU, player-native short labels (iLvl, M+, Espec., FPS/ping, Dura, Zona, Coords, Fase, ACL, Som), official terms Moradia / ponto de rota (464-key set aligned)
- Fixes: guard the main-menu right-click action against combat so it no longer triggers a crash in MeetingStone's bundled LibShowUIPanel-1.0

## [1.8.14](https://github.com/zhufei1000/QFXSystemBar/tree/1.8.14) (2026-09-03)
[Full Changelog](https://github.com/zhufei1000/QFXSystemBar/compare/1.8.13...1.8.14) [Previous Releases](https://github.com/zhufei1000/QFXSystemBar/releases)

- Settings: add wide drag previews for top micro-menu and info-bar ordering; remove the old item-order arrows and place each info bar's content controls directly below its enable switch
- Professions: add auto-detected primary and secondary profession icons using native game art, with left/right/middle-click shortcuts and compact spacing
- Group finder: show `集合石` for MeetingStone and compact addon names for alternatives (`PGB` for PremadeGroupBoard); left-click opens the detected addon's UI
- Tooltips: automatically open away from the nearest screen edge for both info bars and the top micro menu without adding a background ticker
- Fixes: keep equal-width info-bar cells stable, localize durability slot names correctly, include reagent-bag space, throttle guild roster requests, and improve the outlined blinking clock colon
- Assets: refresh themed icons, include their licenses, and remove unused preview/legacy icon files

## [1.8.13](https://github.com/zhufei1000/QFXSystemBar/tree/1.8.13) (2026-08-31)
[Full Changelog](https://github.com/zhufei1000/QFXSystemBar/compare/1.8.12...1.8.13) [Previous Releases](https://github.com/zhufei1000/QFXSystemBar/releases)

- Publishing: automatically attach this English changelog to each CurseForge file (markdown release notes)
- Packaging: stop shipping dev-only files (localization notes, test scripts) inside the addon package; refresh the packager folder map for the merged locale module

## [1.8.12](https://github.com/zhufei1000/QFXSystemBar/tree/1.8.12) (2026-08-25)
[Full Changelog](https://github.com/zhufei1000/QFXSystemBar/compare/1.8.11...1.8.12) [Previous Releases](https://github.com/zhufei1000/QFXSystemBar/releases)

- Structure: merge the 10 `QFXSystemBar_Locale_*` sub-addons into a single load-on-demand `QFXSystemBar_Locale` module (14 addon folders -> 5); stale split installs keep working via a loader fallback
- Memory: free unused locale tables on registration - only the client locale (plus a forced language, if set) stays resident, cutting the locale footprint from ~560 KB to ~90 KB
- Language: switching to a language whose table was freed now asks for a UI reload (confirmation popup, blocked safely during combat)
- Localization: complete Spanish (esES/esMX) - translated all placeholder strings, added the 85 keys missing vs deDE/ruRU, player-native short labels (iLvl, M+, Espec., FPS/ping, Dura, Zona, Coords), official terms Vivienda / punto de ruta
- Localization: zhCN/zhTW complete the last missing key (volume tooltip); finished locales now carry a 464-key set

## [1.8.11](https://github.com/zhufei1000/QFXSystemBar/tree/1.8.11) (2026-08-25)
[Full Changelog](https://github.com/zhufei1000/QFXSystemBar/compare/1.8.10...1.8.11) [Previous Releases](https://github.com/zhufei1000/QFXSystemBar/releases)

- Localization: complete the French (frFR) locale - translated all placeholder strings and added the 85 keys missing vs deDE/ruRU (463-key set aligned)
- Localization: use player-native short labels on French info bars (iLvl, M+, Spé, FPS/ping, Dura, Zone, Coords, Phase, ACL, Son)
- Localization: adopt official French terms - Housing -> Logis, waypoint -> point de repère

## [1.8.10](https://github.com/zhufei1000/QFXSystemBar/tree/1.8.10) (2026-08-17)
[Full Changelog](https://github.com/zhufei1000/QFXSystemBar/compare/1.8.09...1.8.10) [Previous Releases](https://github.com/zhufei1000/QFXSystemBar/releases)

- Add compact English labels for 38 dropdown/row option keys to prevent UI overflow (Class Color modes, Hearthstone choices, native menu/bag bar rows, fade modes, line styles, counter rows)
- Localization notes document added: info bar short-label convention and English key length audit rules

## [1.8.09](https://github.com/zhufei1000/QFXSystemBar/tree/1.8.09) (2026-08-17)
[Full Changelog](https://github.com/zhufei1000/QFXSystemBar/compare/1.8.08...1.8.09) [Previous Releases](https://github.com/zhufei1000/QFXSystemBar/releases)

- Re-release of 1.8.08 with a bumped version after an accidental CurseForge upload
- Localization: complete the Russian (ruRU) locale - translated 217 missing strings and aligned the key set with deDE
- Localization: fix German (deDE) terms (Housing, Dalaran-Ruhestein, Allgemeine Einstellungen, Originalsymbole)
- Localization: use player-native short labels on info bars (iLvl, M+, Spec / Спека, Прочка, Скор) in deDE and ruRU

## [1.8.08](https://github.com/zhufei1000/QFXSystemBar/tree/1.8.08) (2026-08-15)
[Full Changelog](https://github.com/zhufei1000/QFXSystemBar/compare/1.8.07...1.8.08) [Previous Releases](https://github.com/zhufei1000/QFXSystemBar/releases)

- Performance: run locale application and SavedVariables migration once per database instance in the config UI
- Performance: only listen to GET_ITEM_INFO_RECEIVED / TOYS_UPDATED when a random hearthstone action is configured
- Performance: run InfoBar default migrations once per session
- Clean up dead code (unused button fields, no-op fade timer callback, unused options table, unreferenced bridge export)
- Share the equipped-durability scan between the micro menu and info bars
- Localization: complete the Russian (ruRU) locale - translated 217 missing strings and aligned the key set with deDE
- Localization: fix German (deDE) terms (Housing, Dalaran-Ruhestein, Allgemeine Einstellungen, Originalsymbole)
- Localization: use player-native short labels on info bars (iLvl, M+, Spec / Спека, Прочка, Скор) in deDE and ruRU

## [1.8.07](https://github.com/zhufei1000/QFXSystemBar/tree/1.8.07) (2026-08-13)
[Full Changelog](https://github.com/zhufei1000/QFXSystemBar/compare/1.8.06...1.8.07) [Previous Releases](https://github.com/zhufei1000/QFXSystemBar/releases)

- Coalesce InfoBar login refresh requests to reduce startup CPU spikes
- Avoid duplicate InfoBar initialization refreshes

## [1.8.06](https://github.com/zhufei1000/QFXSystemBar/tree/1.8.06) (2026-08-10)
[Full Changelog](https://github.com/zhufei1000/QFXSystemBar/commits/1.8.06) [Previous Releases](https://github.com/zhufei1000/QFXSystemBar/releases)

- Release 1.8.06 with WoW 12.1.0 support  
- Release 1.8.05: drag unlocked menu directly  
- Release 1.8.04: allow edge-aligned dragging  
- Release 1.8.03  
- Release 1.8.01: fix pinned-clock icon hover visibility  
    Merge PR #1 into main.  
- Bump version to 1.8.01  
- Fix pinned-clock icon hover visibility  
- Release version 1.8.00  
- Add top-center zone information positioning  
- Sync QFXSystemBar 1.7.99 source  
- Add contribution guidelines  
- Initial QFXSystemBar source release
