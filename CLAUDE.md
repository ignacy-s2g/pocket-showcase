# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Workflow

Delegation follows Anthropic's guidance: do quick work inline, and delegate what would flood the main context.

- **Inline:** a one-file edit, a quick question, iterative back-and-forth.
- **Delegate:** searches across many files (`scout`), web or docs research (`researcher`), multi-file or well-specified
  implementation (`builder`), unknown-cause bugs and high-risk logic (`architect`), a fresh-context review of a diff
  (`reviewer`), build and test runs (`verifier`).

**Delegate on your own, without asking.** This file is Ignacy's standing permission to start these subagents, with
no need to name one. When a task fits a row below, start the agent, say in one line which agent and why, and
carry on. After any non-trivial code change, run `reviewer` on the diff and then one `verifier` before reporting
done, and fix what they find without checking in first. Only stop for Ignacy on product or wording decisions,
commits, pushes, and anything that can't be undone.

### Agents

The files in `.claude/agents/` override the user-level agents of the same name; `researcher` and `reviewer` come from
`~/.claude/agents/` as they are.

- `scout` (Haiku, low): read-only lookups and summaries
- `builder` (Sonnet, high), the default writer: well-specified edits, tests, docs, refactors, SwiftUI and localization
  changes, and bugs with a known cause
- `architect` (Opus, high): architecture, bugs with an unknown cause, and anything ambiguous or high-risk (money math,
  schema and store migrations, safe-to-spend logic)
- `verifier` (Haiku, low): runs `xcodebuild` build and test only, returns pass/fail and the failing lines
- If a `builder` result fails build or tests twice, rerun the task on `architect`.

### Delegation

- Brief each agent with the file paths and the decisions already made, and ask for 15 lines or fewer back. Read the
  report, not the files.
- Fan out read-only agents (scout, researcher, reviewer) in one message. Writers each own a disjoint set of files; use
  `isolation: "worktree"` only when overlap is unavoidable.
- Never run two agents that edit the same file, or two that run `xcodebuild` at once: they share the simulator and
  DerivedData, and that hangs. Builders edit in parallel, then ONE `verifier` builds and tests.

## Project

"Pocket" — a goals-first budgeting app for 18–26 year olds. Home leads with the goal the person is working toward (a
safety net of N months of spending, a net-worth target, getting out of debt, or saving for something) and keeps "how much
is free to spend per day until payday" as one of four tiles, beside what is saved, the last 7 days and what is left to
pay. Behind it: bills and reminders, a 50/30/20 plan with a smart split learned from real spending, net worth (typed items,
debts and holdings priced live), optional read-only broker and exchange connections (Trading 212, Binance, Kraken,
Coinbase), Apple Pay taps logged through a Shortcuts automation, and achievements with a logging streak. Everything is
computed on the phone, with no account and no Pocket server; bank sync (Steps 17–20 of `docs/plan-goals-first.md`) is
deferred to the end and not built. SwiftUI + SwiftData, no third-party
dependencies, with one exception: one SIL OFL font, Bricolage Grotesque (`Resources/Fonts/`, a variable font used for amounts and titles, with its
licence text beside it). It is registered in `PocketFonts.register()`, so there is no Info.plist entry in the app (the widget lists it in
`UIAppFonts` too). Everything else is the system font. Bricolage has no Cyrillic, so in ru and uk the titles use the system font while amounts keep
Bricolage. Text always takes a `Font.pocket` role (docs/architecture.md, "Typography"), never a system style.
Single Xcode project, one scheme (`Budget by S2G`): the app target, a test target, and the `Budget Widgets`
WidgetKit extension (embedded in the app).
The repo, targets, scheme, bundle IDs and App Group keep the old "Budget by S2G" name on purpose: renaming them would move the store and break the widget.

The app and widget targets are iPhone-only (iOS 26+), so the sources carry no platform guards (`#if os(...)`,
`canImport(UIKit)`); only `#if DEBUG` remains. The test target still lists macOS/visionOS.

## Build, test, run

Prefer the `xcode-tools` MCP commands over the command line: `BuildProject`, `RunAllTests`, `RunSomeTests`,
`RenderPreview`, and `XcodeRefreshCodeIssuesInFile` (fast per-file diagnostics, use this before a full build).

CLI equivalents — note the repo path contains a space, so quote it:

```bash
xcodebuild -scheme "Budget by S2G" -destination 'platform=iOS Simulator,name=iPhone 17' build
xcodebuild -scheme "Budget by S2G" -destination 'platform=iOS Simulator,name=iPhone 17' -parallel-testing-enabled NO test

# A single suite or test (Swift Testing names, target-qualified):
xcodebuild -scheme "Budget by S2G" -destination 'platform=iOS Simulator,name=iPhone 17' -parallel-testing-enabled NO test \
  -only-testing:"Budget by S2GTests/MoneyTests"
xcodebuild -scheme "Budget by S2G" -destination 'platform=iOS Simulator,name=iPhone 17' -parallel-testing-enabled NO test \
  -only-testing:"Budget by S2GTests/MoneyTests/roundTripsTwoFractionDigitCurrency()"
```

Always pass `-parallel-testing-enabled NO`. Parallel testing runs the tests on clones of the simulator, and those
runs have shut down or hung the device. A passing run ends with `Test run with N tests in M suites passed`.
If a run stalls before any test reports (the log stops at simulator noise for minutes), kill it, run
`xcrun simctl shutdown all` and start it again: that cleared both hangs seen so far.

A single Swift Testing function needs the trailing `()`. Without it the filter matches nothing and xcodebuild still
reports `TEST SUCCEEDED` with zero tests run.

Tests use **Swift Testing** (`@Suite` / `@Test` / `#expect`), not XCTest.

## Architecture

The full write-up, one section per area, is in [docs/architecture.md](docs/architecture.md). Read the section for the
area you're changing first, and update it in the same change when behaviour moves. The rules below are the ones that
cause bugs when missed.

### Must-follow rules

- **Money is integer minor units, never `Decimal` or `Double`.** Every money field is an `Int` (`amountMinorUnits`,
  `monthlyIncomeMinorUnits`, …) plus a sibling `currencyCode: String`, with a computed `Decimal` accessor through
  `Money` (Core Data's CloudKit bridge round-trips decimals through `Double`). `Money.fractionDigits(for:)` knows the
  non-2-decimal currencies. Display every amount with `Decimal.currencyText(_:fractionLength:locale:)`, never
  `.formatted(.currency(code:))`, and a field's symbol with `Money.displaySymbol(for:)` (PLN reads "zł" in every
  language). The store holds one currency, the plan's; a change goes through `StoreCurrency.adopt`.
- **The schema stays CloudKit-compatible** although sync is off (`cloudKitDatabase: .none`): every stored property has
  a default, relationships are optional (`var expenses: [Expense]? = []`), enums are stored as their raw `String` with
  a computed accessor.
- **Every `@Model` type is listed once in `Models/AppSchema.swift`**, and every container (app, widget, previews,
  tests) is built from `AppSchema.schema`. Keep `SavingsGoal` and the unused plan properties
  (`areSeasonalNudgesEnabled`, `seasonalNudgeLogRaw`): removing them changes the schema.
- **The widget compiles some app files directly** (the `PBXFileSystemSynchronizedBuildFileExceptionSet` in
  `project.pbxproj`). A new model, or a new dependency of a listed file, must join that list. `WidgetSummary.load`
  mirrors `DashboardView`'s queries: change both together.
- **Safe-to-spend comes only from `BudgetSnapshot.make`** (Home, the widget). File expenses and
  bills with `BudgetSnapshot.bucket(of:)` and take the pay period from `BudgetSnapshot.cycle`; never re-derive them.
  Date math lives in `Support/BudgetCycle.swift`.
- **A bill becomes spending only through `BillPayment.markPaid` / `pay`.** A bill without an amount is "Varies" and is
  never logged as 0.
- **No amounts on the lock screen** (R4, D10): notification titles and bodies carry none, every widget amount is
  `.privacySensitive()`, and the Apple Pay intent's dialog and errors repeat none. Reminders cover bills, payday and income days,
  as one-shot requests, grouped within 3 days (D5).
- **One `AllocationPlan` row**: views use `plans.first` and create one if absent; the split totals 100% through
  `AllocationPlan.rebalance`. Budget flags live on the plan; only Theme, Language, the unfinished onboarding step and currency (`OnboardingProgress`) and the record of sent reminders (`ReminderLedger`, bill ids and due days) use `UserDefaults`.
- **Unit prices and quantities are scaled, not minor units.** Only `NetWorthItem` stores them: prices as `…E6`
  (millionths of the major unit) and quantities as `…E8`, through `Money.scaledInt(_:decimals:)` and
  `Money.decimal(fromScaled:decimals:)` (6 and 8 decimals). Never `Double` or `Decimal` in the store.
- **No emoji anywhere in the app** (screens, notifications, widgets, catalog values, sample data): icons are SF Symbols
  or drawn assets. Ignacy's rule; plain symbols such as → inside text are fine.
- **Goal progress and a manual item's value are derived, not stored.** Saving to a goal, an extra debt payment and paying
  a loan bill are expenses tagged `goalID` / `netWorthItemID`; deleting or undoing one takes the progress back. Write them
  through `EntrySaver.saveContribution` or `BillPayment`, and never add a stored "saved so far".
- **No display names on the new goal, net-worth and connection types.** The widget compiles their files, so labels for
  their enums (`GoalKind`, `NetWorthKind`, `IncomeType`, …) go in app-only files.
- **Secrets live only in the Keychain.** Bank tokens and broker API keys (`BrokerCredentialStore`) are never in SwiftData
  or a CSV export. The only network code is `PriceHTTP` (`Support/Prices/`) and `BrokerHTTP` (`Support/Brokers/`): HTTPS
  only, an ephemeral cookie-less session, straight from the phone, never through a relay.
- **Seeded categories are looked up by key** (`SeedData.category(forKey:in:)`), never by name. Keyword rules are
  stored folded (`CategoryRule.fold`), so fold input before comparing.
- A `@Query` with a runtime predicate is built in the view's `init` from plain locals (`#Predicate` can't reference
  `self`). There are no view models and no Combine.
- A toast action captures the `ModelContext` and plain values, never a view. One-shot saves claim a `SaveLatch` before
  writing, with no `.disabled`.
- Styling comes from `Support/Theme.swift` (`cardSurface()`, `Color.pageBackground`, `PillButtonStyle`, `AmountText`,
  `RoundIcon`, …), not local styles; the widget uses `Color("AccentColor")`. Animations go through
  `motionAwareAnimation(_:value:)`, colour never carries meaning alone, and `docs/accessibility-nutrition-labels.md`
  stays true.
- A new required-reason API is declared in the `PrivacyInfo.xcprivacy` of every target that compiles it.

### Where things are (details in docs/architecture.md)

- **Navigation:** `RootView` is the system `TabView` (Liquid Glass, always visible, tinted with `pocketAccent`) with five tabs (Home, Plan, Add, Spending, Profile; Profile is `Features/Plan/PlanView`); screens need no tab bar clearance of their own; pushed screens (Settings and its sub-screens, Bills, Net worth, Income history, …) use the system navigation bar: `.navigationTitle`, `.navigationBarTitleDisplayMode(.inline)`, `ToolbarItem` actions and `.scrollEdgeEffectStyle(.soft, for: .top)`, with no custom header (`pocketHeader` and `PopGestureKeeper` are gone; only Home hides the bar, and `PocketAppearance` sets the bar's fonts); `AppRouter` (the Spending tab's
  `spendingPath`, `isShowingSettings` / `isShowingCategories` on Profile's stack), the Spending hub, the Add tab (`AddEntryView`, `AmountKeypad`, `QuickCategories`, `SaveGrid`, `EntrySaver`: type an
  amount, pick a category, income source or goal, then Record), edit-only editors.
- **Home and the Plan tab:** `DashboardView` (the Pocket mark and `StreakPill`, no greeting) → `GoalHeroCard` (the denim card: `.denimSurface`, `.stitchedEdge`, `.rivets`;
  a compact "Add money" capsule, or "Choose your goal" with no goal), `SetupChecklistCard` (one line with the next step at rest; `pendingSteps` skips the goal row), `HomeSummaryGrid` (one card, four numbers;
  `SummaryTile` is onboarding-only, drawn without a surface inside the scene's one card), `SmartSuggestionCard`, "Coming up" and "Recent". Headline amounts hide zero minor units (`AmountText(hidesZeroFraction:)`,
  `Money.headlineFractionLength`); row amounts always show them.
  `GoalReachedSheet` (denim, once per reach, from the hero's `onReached`). `PlanTabView` → `GoalSummaryCard` (a smaller denim card), `SmartSplitCard`, the net worth card and trend. Goals (`Features/Goals/`, `GoalProgress`,
  `GoalActions`, `GoalDestinations`); the math (`SmartSplit`, `SpendingEstimate`, `IncomeEstimate`, `NetWorthMath`) is pure.
- **Insights:** `Insights` / `Insight` (pure, `Support/Insights.swift`, app-only; pass the whole expense history) → `InsightText` / `InsightCard`
  (`Features/Insights/`), one card on Home, `InsightsSection` on the Plan tab. `InsightWording` may reword a card's line with the
  on-device model (`ModelInsightWording.appleIntelligence`); `InsightWordingGuard` keeps the numbers, and the template is the fallback.
- **Achievements and streaks:** `AchievementCatalog` / `AchievementEngine` (pure), `AchievementUnlocker` (the one store read),
  `Streak`, the gallery in `Features/Achievements/`.
- **Store and widget:** App Group store and legacy move, widget kinds, deep links (`budgetbys2g://…`), the intents.
- **Bills and reminders:** cadences, presets (`BillCatalog`), Varies, pay/undo, `ReminderPlanner` / `ReminderScheduler`.
- **Net worth:** the Plan tab's Net worth card → `NetWorthView`, `NetWorthItemEditor`, `HoldingEditor`, `TakeMoneyOutSheet`; the store rules are
  in `NetWorthActions` (delete, take money out, the bill that pays a debt) and the daily history in `NetWorthSnapshotWriter`.
  A loan bill with `linkedDebtID` makes `BillPayment.markPaid` tag the expense with `netWorthItemID`, which is what lowers the debt.
  Deleting an expense (a goal contribution included), a net worth item or a goal offers Undo through `Support/DeletedRecords.swift`, which snapshots every stored field:
  a new stored property on `Expense`, `NetWorthItem` or `SavingsGoal` must be added there.
- **Prices:** `Support/Prices/` (app-only): `QuoteFeed` / `RateFeed` feeds, `SymbolSearch`, and `PriceRefresher.refresh`, which writes
  `lastUnitPriceE6`, `lastPriceAt` and the value and keeps every stored price on any error. Metals are quoted per troy ounce.
- **Brokers:** `Support/Brokers/` (app-only): one `BrokerConnector` per broker with an injected `BrokerTransport`, `Permissions.requireReadOnly()`
  refuses any key that can trade or move money, and `BrokerSync.apply` turns holdings into ordinary priced `NetWorthItem`s
  (a fetch that fails throws, never returns an empty list). Screens: `ConnectedBrokersView`, `ConnectBrokerFlow`.
- **Apple Pay:** `LogCardPaymentIntent` (a background Shortcuts action, app-only) → `CardPaymentParser` → `CardPaymentLogger.log`;
  the guide is `ApplePayLoggingGuideView`, opened from Settings → Connections.
- **Toast and double taps:** `ToastCenter`, `ToastHost`, `SaveLatch`.
- **Motion:** `Support/Motion.swift` (app-only): `rollingNumber`, `pocketInsert`, `PressableRowStyle`, `selectionSquash` (a chip's background only, never its text), `zoomDestination` (the Plan tab's goal cards and the Spending hub's Bills card; the plain push under Reduce Motion), goal-reached coin pop, `validationShake`; each is still or a crossfade under Reduce Motion. `Animation.settle` (about 0.3 s, no overshoot) is `motionAwareAnimation`'s default for state changes; buttons press to 0.97 through `buttonPress` (Theme.swift: 90 ms in, a 200 ms spring out), and `.snappy` is kept for the 0.12 s press feedback of rows and chips and deliberate pill bounces. A toast flick is decided by `predictedEndTranslation`; onboarding scenes play once and rest on the answer. `SeenValue` replays on a tab switch through `isTabSelected`.
- **Categorization and Expenses:** keyword suggester, search, filter chips (`ExpenseFilter`).
- **Onboarding:** four screens (three problem scenes: spending, bills, saving; then the currency, the only question, with the region's currency preselected and the four privacy points under it); the income, goal, bills,
  debts and savings are collected by Home's setup checklist (`SetupChecklist`, `SetupChecklistCard`).
- **Polish pay** (`PolishPay`, update the rates each January), **seeding and backfill.**
- **Settings** (six groups): General (Theme, Language, Notifications), Budget (Currency, Budget method, Categories), Connections (Price updates,
  Connected brokers, Log Apple Pay automatically), Security (App Lock), Your data (CSV export and import, Delete all data), Help (privacy and support URLs).
- **Categories:** the 15th seed `other` ("Other", `sortIndex` 10 000, always last); Settings → Budget → Categories (`CategoriesView`,
  `CategoryEditorView`, pure store logic in `Support/CategoryActions.swift`, all app-only): a category the person makes is a `SpendingCategory` with an
  empty `seedKey`, built-in ones are hidden (`isArchived`), never deleted. The Add tab's More sheet ends with a "New category" row
  (`AppRouter.showCategories()`).

## Conventions

- **Previews** attach `.modelContainer(PreviewData.container)`; views with no model dependency omit it.
- **Tests hosted in the app.** The test target sets `TEST_HOST` to the app, so the app already owns a main
  context. Tests must build their own container and use `ModelContext(container)` — asking a second container
  for `mainContext` traps.
- **Localization.** `en` + `pl` + `ru` + `uk` String Catalogs (`Resources/Localizable.xcstrings`, source language
  `en`, `SWIFT_EMIT_LOC_STRINGS = YES`; `knownRegions` lists all four). Strings come from SwiftUI literals; the model
  layer uses `LocalizedStringResource` (e.g. `Bucket.displayName`, `SeedData.CategorySeed.name`) and wraps it in
  `String(localized:)` where a plain `String` is required. Every key has a `pl`, `ru` and `uk` entry, worded
  gender-neutrally: ru and uk have a gendered past tense and adjectives, so the text speaks to the user in the
  informal second person (ты / ти) in the present tense or the imperative and never says what "you did" in a gendered
  form ("I have student status" is «У меня студенческий статус», not «Я студент»). Bills are «платежи» / «платежі»,
  not «счета» / «рахунки», which read as bank accounts in a budgeting app. In pl, income is «dochód», never
  «przychód» (Ignacy's call, 2026-11-12), and the «ty» forms (twój, twoje, ciebie, …) are lowercase inside a sentence
  and capitalised only where the sentence starts (or as a screen name after "→", like "Ustawienia → Twoje dane"). The Polish tax and contract terms (PIT-0,
  PIT-2, ZUS, umowa zlecenie, umowa o dzieło) stay in Polish with a short gloss. Plurals use the catalog's plural
  variations with all four CLDR forms for pl, ru and uk (one/few/many/other), pinned by the `Polish plurals` and
  `Russian and Ukrainian plurals` suites; `CatalogTranslationTests` and `CompiledLocalizationTests` fail when a key
  lacks a pl, ru or uk entry, a state isn't `translated`, a plural form or placeholder is missing, or a language drops
  out of the build. A `Text` key with markdown (`**…**`) is the exception: a plural variation over
  the whole string leaves the asterisks on screen, so its plural is a substitution (`**%#@count@** …`) with the
  markers in the format around it. The widget has its own catalog, `Budget Widgets/Localizable.xcstrings`; the strings
  of the intents and the `AppEnum` that both targets compile (`AddIncomeIntent`, `QuickAddKind`) are in both catalogs,
  and so are the bill presets and categories the widget compiles (`Models/`). `Budget by S2G-InfoPlist.xcstrings`
  holds the Face ID reason; the display name stays "Pocket" in every language. Only an Xcode build syncs new keys into
  a catalog; `xcodebuild` doesn't, so edit the `.xcstrings` JSON directly (Python's `json.dumps` with `indent=2`,
  `separators=(",", " : ")` and `ensure_ascii=False` reproduces the file byte for byte) and give each new key all of
  pl, ru and uk. The seed keywords in `SeedData` (what a note is matched against) are English and Polish only; ru and
  uk notes get no starter suggestion until a native speaker supplies keywords.
- **Comments** explain *why* a non-obvious choice was made (see `Money`, `CurrencyAmountField`,
  `KeywordCategorySuggester`), not what the code does. Match that density.
- `CurrencyAmountField` intentionally edits a plain `String` rather than a currency-formatted binding: a
  formatted field starts out reading "0,00 PLN" and typing appends to it. It accepts `,` and `.` as separators.
  At rest a filled field shows `currencyText`; the plain digits and caret are for editing only.
  `focusOnAppear` focuses it on appear, which the amount sheets (net pay helper, bills) use. It raises the system number pad (`AmountKeypadInput`), with Done on a bar right above the keys; only the Add tab draws its own `AmountKeypad`.

## Known gaps

- Every Settings row works (see "Settings" above). The `-PocketOpenTab <tab>` launch argument (DEBUG only, a development aid)
  opens a tab for screenshot passes (`AppRouter.applyLaunchArgument(_:)`): `home`, `plan`, `add`, `spending` (aliases
  `expenses`, `history`) and `profile` select that tab, `bills` and `subscriptions` open those screens on Spending, and
  `settings`, `achievements` and `categories` select Profile and push that screen (`categories` opens Settings, then Categories). App Lock has only been tried with the simulator's Face ID.
- Distribution is a "Friends build" for now (Ignacy, 2026-11-13): a Release build signed with the free account of team `X99TA28NYJ` and
  installed from the Mac with `devicectl`, with no paid program, TestFlight or App Store. Such an install stops opening after 7 days and
  is installed again over the top (the data stays). The steps are in `docs/plan-goals-first.md`, "Friends build: installing with a free
  account"; the store-only work (Step 27b and most of Step 27.5) waits for a paid account. The Release build signs with the App Group and
  installs on an iPhone 15 Pro (2026-11-13), but the device checks are still open: haptics, VoiceOver, Increase Contrast and Differentiate
  Without Color have had no real check (`docs/accessibility-nutrition-labels.md`, "Left for C8").
- Apple Pay logging (Step 22) was checked only as the sheet and the unit tests: `LogCardPaymentIntent` has not run in a real background launch
  (`@AppDependency` traps outside the intent runtime, so `perform()` can't be unit-tested), and the Shortcuts and Wallet wording is untried on
  a phone. The guide is text only; the visual version (stills or clips per step) is not built.
- Brokers (Step 21) are tested against recorded answers only (`BrokerTests`); a real read-only key per broker is part of Step 28.
- Bank sync (Steps 17–20) is not built: `BankConnection` and `BankAccount` are in the schema and unused, Home's review slot is a comment, and
  the setup checklist has no bank item. `EntrySource.bank` and `.statement` are reserved.
