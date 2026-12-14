# Log links for external apps, landing as Quick add entries

External apps such as Cauldron and future shortcuts or recipe tools hand off eaten food to Macro Major via a `macromajor://log` **Log link**, opening a confirmation sheet that logs a **Quick add** **Log entry** rather than creating a Macro Major **Recipe** or **Custom food**.

## Considered Options

- **iOS Share Extension**: lets arbitrary third-party apps share via the system Share Sheet without knowing a URL scheme, but adds extra taps every time from Cauldron and requires maintaining an extension target. Can still be added later alongside `macromajor://log`.
- **Save as a Macro Major Recipe or Custom food**: Cauldron recipes carry only per-serving **Macros** and an optional serving count—no Macro Major ingredient **Foods** and no gram weights—so storing them as a **Recipe** or **Custom food** would require inventing synthetic gram weights and would clutter Macro Major's food search even though Cauldron remains a standalone app.
- **New serving/note column on `logEntry`**: unnecessary when pre-filling the editable entry name with the serving count (for example, `"Shakshuka (1.5 servings)"` when servings ≠ 1) gives clear log history with zero schema migration.

## Consequences

- Incoming **Log links** always pass through a confirmation sheet (editable servings, **Meal**, **Day**, and **Macros**) before writing to the log, matching **Text log** and **Quick add** conventions.
- Shared meals keep their scaled nutrition on the **Log entry** (ADR 0003), sync to Apple Health, and export to CSV like any other **Quick add**.
- Cauldron queries `macromajor` in `LSApplicationQueriesSchemes` on iOS so the action stays hidden on Mac and on iPhones without Macro Major installed.
