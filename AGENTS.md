# Project rules (Bedrock)

Chris's rules for coding agents (Claude Code, Codex, OpenCode) on every project. Part A applies to all projects; Part B is Bedrock's design system for anything with a UI.

This copy leaves out Bedrock's web, Expo and watchOS sections (A3 to A5, A7, B4, B5, watchOS). The full file is in [Bedrock](https://github.com/xchrisbailey/bedrock). Project-specific rules go in `## Project` at the end and win where they conflict.

# Part A: General

## A1. Dependencies

- Install with SwiftPM (look at `Package.resolved`). Don't switch package managers or loosen install policies.
- Use the docs that ship with the installed version over memory.

## A2. Workflow: Matt Pocock's skills

Matt Pocock's skills (`https://github.com/mattpocock/skills`) are the default path from idea to shipped code.

**The flow** for any feature or non-trivial change:

1. `grill-with-docs`: stress-test the idea and update the domain docs (`GLOSSARY.md`, `docs/adr/`).
2. `to-spec`: turn the conversation into a spec on the tracker.
3. `to-tickets`: break the spec into tracer-bullet tickets with blocking edges.
4. `implement-spec`: build the spec ticket by ticket, ending with its code review.
5. `retro`: suggest improvements to the environment after the session.

- Don't skip ahead: without a spec and tickets from this flow, don't start implementing a feature. Small, self-contained fixes such as a typo or a one-file bug can go straight to code; say that you did.
- Move to the next step only when Chris says to, unless he asked for the whole flow end to end.
- Read `GLOSSARY.md` and `docs/adr/` before planning, and use their terms in code, specs and tickets.
- `implement-spec`'s review doesn't replace the gate: A8 still applies before you report done.

## A6. Swift / SwiftUI: SwiftUI Pro skill

- Uses Paul Hudson's **SwiftUI Pro** skill (`swiftui-pro`, installed at project scope).
- Load and follow the skill for any SwiftUI work: views, navigation, state, layout, animation, accessibility.
- Before finishing a SwiftUI change, run a SwiftUI Pro review of the touched files and fix what it finds.
- **Precedence:** SwiftUI Pro decides *how* to write SwiftUI (modern APIs, state, navigation, performance). Bedrock's design rules (Part B) decide *what it looks like* (colours, type, spacing, radius, component choices). Mention any conflict in your summary.

## A8. Before you finish

- Run `python3 -B scripts/lint.py`, `swift test --package-path MacroMajorKit`, and the app `xcodebuild` build; confirm the SwiftUI Pro review is done.
- Report only checks you actually ran and what passed or stayed unverified.

# Part B: Design

## B1. Tokens only

- Every colour comes from Bedrock's `Colors.*` semantic tokens (`bg`, `bgSurface`, `bgSubtle`, `bgMuted`, `border`, `borderStrong`, `text`, `textMuted`, `textSubtle`, `primary`, `primaryHover`, `onPrimary`, `primarySubtle`, `primaryText`, `accent*`, `reward*`, `info*`, `success*`, `warning*`, `danger*`, `onDanger`).
- Raw ramps (`Palette.*`) are for charts, tags, avatars and illustration only—never standard UI text, backgrounds or borders.
- **Spacing is a 4px grid:** `Space.s1`…`Space.s16`. No arbitrary padding or offset literals.
- **Radius:** `xs` 4 · `sm` 6 · `md` 10 · `lg` 14 · `xl` 20 · `full`. Buttons and cards use `md`, sheets use `lg`, pills and avatars use `full`.
- **Type styles only:** `.bedrockType(...)` with `hero`, `display`, `title1`, `title2`, `title3`, `body`, `callout`, `caption`, `code` (no literal `.font(.system(size:))`). `hero` is for one glanceable number per screen at most.
- **Aligned numbers** (timers, weights, counts, macros, tables) use `.numeric` (`.bedrockType(.title2.numeric)`).
- **Contrast pairings:** `onPrimary` on `primary`, `onDanger` on `danger`, `onAccent` on `accent`, `onReward` on `reward`, `text` on `warning`; tinted fills use `*-text` on `*-subtle`. `textSubtle` is for placeholders and disabled states only.
- **Missing token?** Name the needed role in your summary rather than editing Bedrock's generated files or adding a raw colour.

## B2. Fonts: Katagami

- **Font: katagami.** Bundled in `MacroMajor/Resources/Fonts/`, listed under `UIAppFonts` in `MacroMajor/Info.plist`, and applied via `.bedrockFontSet(.katagami)` at the app root. Never add other font families.

## B3. Look and feel

- Canvas is `Colors.bg` (warm paper); cards sit on `Colors.bgSurface` with a `Colors.border` hairline. No pure white backgrounds.
- **Borders over shadows.** Shadows belong only on floating layers (menus, popovers, dialogs, toasts).
- **One primary action per view** (`Colors.primary`); secondary actions stay neutral (`Colors.bgSubtle` or `Colors.borderStrong` with `Colors.text`).
- Signal colours (`danger`, `warning`, `success`, `info`) mean state; `warning`/`accent`/`reward` text uses `*-text`. `accent` is for highlights and empty states, never body text; `reward` is for achievements only.
- No gradients, no emoji as icons, no coloured left-border cards. Use SF Symbols (`Colors.textMuted` by default, signal token for state).
- Motion defaults to 150–200ms ease-out and honours `accessibilityReduceMotion`.

## B6. SwiftUI UI

- Add `import Bedrock` and use `Colors.*`, `Palette.*` (charts only), `Space.*`, `Radius.*` and `.bedrockType(_:)`.
- **Native controls first:** `Button`, `Toggle`, `Picker`, `Menu`, `List`, `Form`, `NavigationStack`, `.sheet`, `.searchable`, `.toolbar`, `.contextMenu`. Set `.tint(Colors.primary)` once at the app root; use `Colors.bg` and `Colors.bgSurface` with `.scrollContentBackground(.hidden)` where needed.
- Content buttons use `.borderedProminent` for the single primary action, `.bordered` or `.plain` for the rest, and `role: .destructive` for destructive actions.
- Custom components only when no native control fits, supporting Dynamic Type, VoiceOver, Reduce Motion, and light/dark `#Preview`s.

### Liquid Glass

- iOS 26+ uses Liquid Glass for floating control layers (tab bars, toolbars, navigation bars, floating buttons, toolbar search, partial-height sheets). Content stays on `Colors.bg` / `Colors.bgSurface` and scrolls underneath.
- Standard `TabView`, `NavigationStack`, `.toolbar`, `.searchable` and `.sheet` provide glass automatically; leave system bars uncovered (no opaque `.toolbarBackground` or `.presentationBackground`).
- Custom floating controls use `.glassEffect()` inside a `GlassEffectContainer`, with `.buttonStyle(.glass)` / `.buttonStyle(.glassProminent)`. Never fake glass with blur, materials or translucent colours, and never place glass on glass.

# Never

- Never start implementing a feature without going through A2 unless it is a small, self-contained fix.
- Never report a check as passing without running it.
- Never edit Bedrock's generated files inside this project.

## Project

Macro Major: a pay-once iPhone macro tracker. No server, no account. Spec: Notion "Spec: Macro Major (v1)" and GitHub issue #1. Read `GLOSSARY.md` and `docs/adr/` before planning, and use their terms. `docs/research-notes.md` holds verified API behaviour, simulator recipes (Duo widths, headless permission prompts, local asset-pack testing) and data-source quirks.

- **Font:** katagami (`UIAppFonts` + `.bedrockFontSet(.katagami)` at app root).
- **Pricing:** free while Chris tests. StoreKit is allowed only for the asset-pack download extension (ADR 0001).
- **Platform:** iPhone only. Minimum iOS 26, built with the iOS 27 SDK.
- **Layout:** follows window width, never fold state or device model (narrow → one-column Today view; wide → dashboard). Verify UI changes on iPhone Duo simulator (folded, unfolded, Split View half) and a regular iPhone simulator using `app-resizability`.
- **Structure:** thin Xcode app target (`MacroMajor/`, file-system-synchronized groups) plus local Swift package `MacroMajorKit` for domain, storage, food data, and pure presentation/lifecycle state machines so they build and test with `swift test`.
- **Storage:** SQLite via GRDB (ADR 0002), UUID keys so iCloud sync stays possible later.
- **Food data:** bundled generic foods (read-only FTS5), branded foods index as an Apple-hosted asset pack (ADR 0001), Open Food Facts live for barcodes and "Search more" (`User-Agent: MacroMajor/<version> (<support email>)`, back off on 429/503, send only barcode or search text).
- **Tests:** Swift Testing. Focus on adaptive **Expenditure**, **Check-in** rules, search ranking, Health write/edit/delete, and state machines extracted to `MacroMajorKit`.
- **Dependencies:** ask before adding anything beyond GRDB and Bedrock.

### Commands

Run from the repo root:

- Lint & checks: `python3 -B scripts/lint.py` (and `scripts/install-hooks.sh` once per clone for local git hooks)
- Kit tests: `swift test --package-path MacroMajorKit`
- App build: `xcodebuild -project MacroMajor.xcodeproj -scheme MacroMajor -destination 'generic/platform=iOS Simulator' -derivedDataPath .build/DerivedData -scmProvider system build`

`-scmProvider system` lets Xcode fetch the private Bedrock repo through the git credential helper. Keep `MacroMajorKit` out of the project navigator as a folder reference so Xcode doesn't write `Package.resolved` into `MacroMajorKit/`. Run bounded `swift test` and `xcodebuild` calls directly without `sleep`/`ps` polling loops.

## Agent skills

- **Issue tracker:** GitHub Issues on `xchrisbailey/macro-major`, via `gh`. See `docs/agents/issue-tracker.md`.
- **Triage labels:** `needs-triage`, `needs-info`, `ready-for-agent`, `ready-for-human`, `wontfix`. See `docs/agents/triage-labels.md`.
- **Domain docs:** Single-context `GLOSSARY.md` and `docs/adr/`. See `docs/agents/domain.md`.
