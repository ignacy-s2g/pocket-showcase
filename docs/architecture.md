# Architecture

The detailed write-up behind the rules in `CLAUDE.md`, one section per area. Keep it true when a feature changes.

### Views read the store directly

There are no view models and no Combine. Each feature view declares `@Query` for what it needs and derives
display values in computed properties. Async work uses `async`/`await`.

`RootView` is a `TabView` of Home · Plan · Add (+) · Spending · Profile (`AppRouter.Tab`: `home, plan, add, spending,
profile`). Profile is `Features/Plan/PlanView`, so the folder name still says Plan; the Plan tab is `Features/PlanTab/PlanTabView`
(the main goal, the monthly plan, the pay period, the other goals and Net worth; see "The Plan tab"). The selected tab lives in `AppRouter`, so notification taps and the
widget's link can switch tabs. Add (`AppRouter.Tab.add`) is a real tab, the full-screen `Features/Add/AddEntryView`
(Z2), not a sheet: `RootView` binds the `TabView` straight to `router.selectedTab`. `presentNewEntry(_:)` is the single
way in from code (Home's "Add income" with `.income`, the Expenses empty state's "Add expense", `open(_:)` for the
widget links and intents): it sets `newEntryKind` and `selectedTab = .add`. A tap on the tab bar's Add item selects the tab
itself and keeps the mode it was left in, as does a draft: amount, day and note live in `AddEntryView`'s `@State` and
carry between the Expense | Income switch's two modes, and stay when the user leaves the tab unsaved.

Spending (`Features/Spending/SpendingHubView`) is a hub of three cards, each one button with a combined VoiceOver label:
Expenses (this period's spending, the three newest expenses, "See All"; the screen is titled Expenses, and its route is still
`history`), Bills (the unpaid total before payday, "Due before payday" as on the Bills screen, from `snapshot.unpaidBillsBeforePayday`,
so subscriptions count, as on Home, and the next one due) and Subscriptions (the monthly cost, the count and the next renewal), then the Envelopes
card (below). It builds a
`BudgetSnapshot` from the same queries as Home. The screens open on the tab's own `NavigationStack`, whose path is
`AppRouter.spendingPath: [SpendingRoute]` (`history`, `bills`, `subscriptions`, `categoryLimits`): `ExpenseListView` and `BillsView` have no
stack of their own. `show(_:)` selects Spending with that one screen pushed, and `showSpendingHub()` selects it with the path
empty. Home's Recent "See All" calls `show(.history)`, Coming up's calls `showSpendingHub()`. Delete all data goes through
`resetAfterDeleteAll()`, which also empties the path. The path is set in the same pass as the tab, so a cold launch that
selects Spending for the first time builds the stack with the screen already on it.

**Envelopes** are a limit per category for the pay period, and they only inform: safe-to-spend still comes from
`BudgetSnapshot.make` alone, and no limit reaches it. `SpendingCategory.limitMinorUnits` (0 is no limit) is in minor units of
its own `limitCurrencyCode` (a category has no currency otherwise, and `StoreCurrency.adopt` needs the old one to rescale
from: it rescales a limit like any other amount, skips categories with no limit so a normal launch loads nothing, and
gives a limit with an empty code the store's). `setLimit` is the one writer: it floors at 0 and clears the code with a 0.
The period is `BudgetSnapshot.cycle`, not the calendar month. `CategoryEnvelopes.compute` (`Support/CategoryEnvelopes.swift`,
pure and app-only) takes the categories, the whole expense list and a `PayCycle` and returns one `CategoryEnvelope` per
unarchived category with a limit, in `sortIndex` order: `spent` is the integer sum of the cycle's expenses filed under it
(`cycle.contains`, so the first instant counts and the next payday does not), a paid bill counts because it is an ordinary
expense (`BillPayment`) and an unpaid one does not yet, an uncategorized expense belongs to no envelope; `left` is floored
at 0 and `over` is the amount above the limit. `EnvelopesCard` draws a row per envelope (icon, name, a `PocketMeter` that takes the over colour past the limit, "X left"
or "Over by X" with an icon, "Spent X of Y", and one VoiceOver label reading all of it), so colour never carries the state; with
no limit anywhere it says so and has a "Set a limit" button. Its "Limits" link and that button push `CategoryLimitsView`,
the only place a category's limit is edited (names, icons and visibility are Settings → Budget → Categories, "Seeding and backfill"): it lists the unarchived categories with their limit
and opens a sheet with a `CurrencyAmountField` ("Limit per pay period"; empty or 0 clears it). It does not rename or re-icon a
category. No notification and no widget reads a limit in v1 (R4: no amounts on the lock screen). The CSV `category` row carries
the limit in `category_limit` (empty without one, last column); a file without the column imports as no limit, a
limit the store's category already has wins over the file's, and an unreadable cell is no limit rather than a lost category.

The tab is one centred column (Instagram / TikTok "+", Revolut / Apple Cash keypad, Spendee / Money Lover category
grid): the switch (a segmented `Picker` on `router.newEntryKind`, so a link that arrives while the tab is open flips it),
the typed amount, a chip row (a day menu: Today / Yesterday / "Pick a date…" with a graphical picker, kept as `EntryDay`
so "Today" resolves at save time; and a "+ Note" chip that opens an inline field, which hides the keypad while it has
focus so the keyboard never shares the screen), the category chips (as wide as their names, wrapping), and the keypad with Record under its tray. `AmountEntry`
(`AmountKeypad.swift`) holds the typed digits as a value: the locale's decimal separator, fraction digits capped by
`Money.fractionDigits`, and whole plus fraction digits capped at 11 so minor units can never overflow `Int` (the
currency's digits are passed per press, so a draft follows a currency change). Backspace takes back a fraction digit,
the separator, then whole digits; a long press clears. The grid is `QuickCategories.ranked`: the 7 categories with the
most expenses in the last 60 days (bill payments not counted, archived ones never shown), ties and unused ones in seed
order (`sortIndex`), plus a "More" cell for the full list (a sheet that ends with a "New category" row, which opens Settings → Categories); the category the note suggests
(`KeywordCategorySuggester`: its keyword rules, then the notes already filed) is ringed and, if it missed the cut, swapped into the last slot. Tapping a category with
an amount above 0 saves through `EntrySaver.saveExpense` (`learn()` unchanged), plays `Haptics.success()`, shows the
toast "Added: 24,50 zł · Dining out" with Undo (it deletes the row by id and plays `Haptics.undo()`), resets the
draft and the router's mode and category, and sets `selectedTab = .home`; with no amount it plays `Haptics.warning()`
and toasts "Enter an amount first". A `SaveLatch` is claimed before the write (the first tap wins, with no `.disabled`)
and given back when the tab is shown again. Income mode keeps the layout and swaps the grid for the six
`IncomeSource`s (Salary, Vinted, OLX, Other sale, Gift, Other; `IncomeSources.swift`): a tap saves through
`EntrySaver.saveIncome` with the source's name as the note (a note typed in the Note chip follows it, "OLX · bike"),
plays `Haptics.success()` and toasts "Added: 80,00 zł · Vinted" (no Undo yet). Amount, day and note live in the view and
carry over between the modes; the mode itself is `router.newEntryKind`, so a link that arrives while the tab is open
flips it. For an irregular earner Income mode adds a "Next income" chip (`NextIncome`: follows the plan's date while
it is ahead, or "Not sure yet", or a picked future date) whose value `saveIncome` keeps or clears; with three chips
too wide for the screen it drops to its own row. `?category=<seedKey>` (`router.addExpenseCategoryKey`, resolved by
`preselectedCategory(in:)`) rings that category, pins it into the grid if it missed the cut and shows "Tap X to
save"; the key is cleared by a save or an Income link. The layout fits an iPhone SE (3rd generation) without
scrolling at the default text size: keys flex between 44 and 68 pt and the big amount absorbs spare height, and a
`ViewThatFits` falls back to scrolling if the column is ever taller than the screen. From the accessibility sizes on,
the column scrolls, the grid goes to two columns, grid labels stop growing at `accessibility1` and the keys grow up to
84 pt. A grid cell reads "Dining out, save expense" / "Salary, save income" to VoiceOver, with "Matches your note" or
"Selected" as its value when ringed, and gets a checkmark under Differentiate Without Color. Editing is separate and has no switch: `ExpenseEditorView(expense:)` and `IncomeEditorView(entry:)` are
edit-only and build their forms from `AmountDateSection`, `ExpenseFormSections` and `IncomeFormSections`
(`Features/Expenses/EntryFormSections.swift`); every save goes through `EntrySaver` (model writes only, so it is
unit-tested; haptics, reminders and navigation stay in the views). Settings is not a tab: a gear at the top right of
Profile pushes it (`router.isShowingSettings`) inside Profile's `NavigationStack`, so `SettingsView` has no stack of its
own, and Delete all data clears the flag next to `selectedTab = .home`. The Achievements gallery is pushed the same way
(`router.isShowingAchievements`). Until onboarding is done, `RootView` covers the
tabs with `OnboardingView`, through `OnboardingCover`, a `ViewModifier` that holds the plan's `@Query`. `RootView` itself
reads no query: every save refetches every `@Query`, and one in `RootView` re-created each tab built so far right after a
save, which held the main thread through the start of Record's 0.9 s green check and cut it short.

When a `@Query` needs a runtime predicate, build it in the view's `init` and capture plain locals — `#Predicate`
cannot reference `self`. `DashboardView.init` can't read the plan or incomes there, and an irregular cycle can start
any distance back, so Home fetches every expense and filters in memory. `WidgetSummary.load` bounds its fetch by
`min(cycle start, today − 175 days)` instead, for the snapshot; the goal widget's math adds the linked rows and the
oldest expense on top (see "The store lives in the App Group").

### Money is stored as integer minor units — never `Decimal`, never `Double`

Every monetary field is an `Int` of minor units plus a sibling `currencyCode: String`
(`amountMinorUnits`, `monthlyIncomeMinorUnits`, `targetMinorUnits`, `savedMinorUnits`). Models expose a
computed `Decimal` accessor that converts through `Money`. The reason is in `Models/Money.swift`: CloudKit has
no decimal type and Core Data's CloudKit bridge round-trips decimals through `Double`, corrupting amounts.

`Money.fractionDigits(for:)` consults a small table of non-2-decimal currencies (JPY/KWD/…, and the ISO 0-digit BIF, CLP, DJF, PYG,
UGX, UYI, XAF, XOF, XPF, VUV, KMF, RWF, GNF) and defaults to 2. Those thirteen were 2-digit before, so `StoreCurrency.migrateZeroDigitCodes`
rescales a store in one of them once at launch (before `adopt`), marked by `AllocationPlan.currencyDigitsVersion`; CSV import
reads an old backup in those codes with cents at 2 digits and rescales it. Until the app has run the migration, the widget
shows "Open the app" for a 0-digit store rather than amounts 100 times too big.
Any new money field must follow this pattern.

Every displayed amount goes through `Decimal.currencyText(_:fractionLength:locale:)` (in `Money.swift`, so the widget
shares it), never `.formatted(.currency(code:))`, and a field's symbol through `Money.displaySymbol(for:)`. PLN reads
"zł" in every app language, in fields and formatted amounts alike ("4,500.00 zł" in English); other currencies keep
the locale's currency format. CSV export keeps codes and dot decimals.

The store holds one currency, the plan's: editors write the plan's code, and a change goes through
`StoreCurrency.adopt`, which rescales each row's minor units so the numbers stay the same (4333.33 PLN → 4333 JPY,
no exchange rates). Launch runs it too, for stores an older build left mixed. The rescale is `Money.rescaled` (integer
math, half away from zero), and a non-zero amount never becomes 0 (CR11): 0.49 PLN is 1 JPY, the smallest unit, because a
0 bill is "Varies" and stops being reserved, and a 0 expense is no expense. A Varies bill stays 0. Unit prices and
quantities (E6 / E8) are not touched. `OnboardingDraft.apply` rescales the plan's income the same way.

### The schema is kept CloudKit-compatible even though sync is off

`SharedStore.makeContainer()` builds the container with `cloudKitDatabase: .none` — v1 has no sync by design — but
the schema obeys CloudKit's rules so it can switch to `.private(...)` later without a migration. That imposes
real constraints on new model code:

- every stored property needs a default value;
- relationships are optional (`var expenses: [Expense]? = []`);
- enums are stored as their raw `String` with a computed enum accessor (`SpendingCategory.bucketRaw` / `.bucket`).

### The store lives in the App Group, shared with the widget

`SharedStore.makeContainer()` opens `default.store` in `group.Solve2Grow.Budget-by-S2G` so the widget extension can
read it. On launch `SharedStore.moveLegacyStoreIfNeeded()` copies a pre-widget store (with its `-shm`/`-wal` files)
from the app's own Application Support once. Once the group store has opened, the private copy is deleted
(`SharedStore.removeLegacyStore`), but only when the move says it's redundant: just copied, empty, or next to a group
store with the user's data. Entitlements and the partial Info.plists (URL scheme `budgetbys2g`, the
widget's `NSExtension`) live in `Config/`, outside the synchronized folders.

The widget compiles a few app files directly: the `PBXFileSystemSynchronizedBuildFileExceptionSet` on the
`Budget by S2G` folder lists them (Models, `BudgetCycle`, `BudgetSnapshot`, `Theme`, `SharedStore`, `WidgetSummary`, and for the goal widget `GoalProgress`,
`NetWorthMath`, `SpendingEstimate` and `IncomeEstimate`, …).
A new dependency of those files must be added to that list in `project.pbxproj`. `WidgetSummary.load` mirrors
`DashboardView`'s queries so the widget's number matches Home — change both together. The goal needs more than the
175-day window: progress and a manual item's value come from expenses tagged `goalID` / `netWorthItemID` / `paidBillID` of
any age, and `SpendingEstimate.window` starts at the oldest expense. So `WidgetSummary.mainGoal` (called by `load`)
fetches every linked row (one unbounded `#Predicate` on those three being non-nil) and the single oldest expense, merges
them with the windowed rows by `id`, and feeds that array to `NetWorthMath.totals`, `SpendingEstimate.make` and
`GoalProgress.status` only. `BudgetSnapshot.make` keeps the windowed array alone, so safe-to-spend does not move. The app reloads widget
timelines on every `ModelContext.didSave` and when it goes to the background.

`BudgetWidgetsBundle` holds Free to spend (small, medium and large, plus the rectangular and circular Lock Screen
families), Main goal (kind `MainGoal`, small and medium), Quick categories (medium), Quick Add (circular Lock Screen only) and the Add Expense and Add Income controls;
MVP-1 cut Upcoming bills, and it stays cut. Medium adds "Left for wants" (or "Left to spend" without a usable plan) and
the next bill beside the per-day number; large adds the `upcomingBills` rows (`WidgetBillRow`, with `RelativeDayText`
so overdue reads "2 days ago" as well as orange). Quick categories shows `WidgetSummary.quickCategories` as four buttons,
each a `Link` to `AppRouter.addExpenseURL(categoryKey:)`; without a readable store it only says "Open the app". Free to
spend reads the store through `SummaryProvider`. Tapping it (when the store is
readable) opens `budgetbys2g://add-expense`, which selects the Add tab on Expense, through
`AppRouter.open(_:)`. The router also understands `budgetbys2g://add-income` (Add tab on Income, category key
cleared), which a Quick Add widget set to Income and the Add Income control reach. It still understands
`?category=<seedKey>` (the Add tab highlights that seeded category, resolved with `SeedData.category(forKey:in:)`, so an
unknown key just opens the tab with nothing ringed), `budgetbys2g://bills` (`show(.bills)`: Spending › Bills) and
`budgetbys2g://plan` (the Plan tab), which the Main goal widget links to. The DEBUG `-PocketOpenTab <name>` argument maps through
`AppRouter.applyLaunchArgument(_:)` (`home`, `plan`, `add`, `spending` with the aliases `expenses` and `history`, `bills`,
`subscriptions`, `profile`, `settings`, `achievements`); an unknown name changes nothing, and `settings` and `achievements` return an
`AppRouter.ProfileScreen` so `RootView` can push that screen once Profile has appeared.
Main goal (`GoalWidget`, kind `MainGoal`) shows `WidgetSummary.goal`: the same `GoalProgress.status` Home's `GoalHeroCard`
computes for `GoalProgress.mainGoal` over the non-archived goals in `sortIndex` order (the `Goal` struct carries the status
plus the name, kind, symbol, currency and safety-net months; no words). Both sizes sit on the hero's denim
(`WidgetDenimBackground`: `denimSurface`, double gold topstitching at insets 6 and 10 against a 24 pt corner, two rivets) with
white text: the name and the percentage, the amount with "of <target>" (beside it on medium, under it on small), a `SeamProgress`
that ends in the coin, and one line of words: "Goal reached", the safety net's months covered, and "Estimate". The "on track
for <month>" line of Home's hero is not here: it needs the plan's pace, which `WidgetSummary.Goal` doesn't carry. In the tinted
and clear home screens (`widgetRenderingMode` not `.fullColor`) the denim, stitches and coin go and the widget uses the card
background, the system's foreground styles and a plain `widgetAccentable` bar. A goal with no target yet (a safety net with no income or
spending) shows the name and the "Add your income…" line; no goal shows "Set a goal" on the card; an unreadable store shows
"Open the app". Every amount is `.privacySensitive()`. With App Lock on, `WidgetSummary.load` returns `.locked` and every widget
shows "Open the app" with no numbers, because `.privacySensitive()` only hides them while the phone itself is locked. VoiceOver reads the visible texts, as in the Free to spend widget: the
percentage is a `Text`, so it needs no separate label, and the seam is decoration. The whole widget links to `AppRouter.planURL`.
The strings it shares with the app (`"of %@"`, the months line, "Set a goal", …) are copied into the widget catalog. Free to
spend's add button (`WidgetCoinButton` in `WidgetStyle.swift`) is the coin with an ink glyph; Quick categories keeps its accent circles.
Quick Add (`QuickAddWidget`, kind `QuickAdd`) is an `AppIntentConfiguration` with one parameter, `QuickAddKind` (Expense
or Income, an `AppEnum`), whose `url` is the `widgetURL`, so the widget is added twice to get both buttons. The enum
lives in `App/` and both targets compile it, so tests can reach it. The provider hands out one static entry with
`.never` and never opens the store; the widget shows a minus or plus and no amount, so there is nothing to redact (R4,
D10). The controls run `AddExpenseIntent` and `AddIncomeIntent`, which both targets compile. Their `supportedModes`
makes the system run them in the app, and they reach the router through `AppDependencyManager`, registered once in
`AppLaunch` (keyed by type, so both share it). `@AppDependency` traps outside the intent runtime, so the intents' `perform()`
can't be unit-tested. Widget views put words through `Text` keys rather than `String(localized:)`, which in the
extension can follow the system language instead of the app's. Each target has its own `PrivacyInfo.xcprivacy` (the
app's declares the file-timestamp reason C617.1 for `StoreRecoveryView` and the UserDefaults reason CA92.1 for the Theme and
Language settings, the onboarding step and currency, and the record of sent reminders), and a new required-reason API must be declared
in the manifest of every target that compiles it.

### Every `@Model` type is listed once, in `AppSchema`

`Models/AppSchema.swift` holds the model list. The app and widget (`SharedStore.makeContainer()`), previews
(`PreviewData`) and tests all build their containers from `AppSchema.schema`. Add a new `@Model` type there: a type
missing from a container only fails at runtime, the first time a relationship to it is touched. The widget compiles
`AppSchema` too, so the new model's file must also join the widget's file list in `project.pbxproj` (see above).
`SavingsGoal` stays in the list although MVP-1 removed the goals screens, so the schema of a store that holds goals
doesn't change; `StoreCurrency.adopt`, `SharedStore.hasUserData` and Delete all data still read it. `GoalEditorView` creates goals
again, and the Plan tab and Home's checklist reach it (see "Goals: screens").

### Goals, net worth and connections: the data

Step 3 of `docs/plan-goals-first.md` landed every stored field the goals-first screens use, so later steps only read and
write them. The goals, net worth, achievements, brokers and Apple Pay sections below use them; `BankConnection` and
`BankAccount` (and `EntrySource.bank` / `.statement`) are in the schema for the deferred bank sync (Steps 17-20) and nothing
reads or writes them yet.

**Added to existing models** (all defaulted, so a store from before opens untouched):
- `SavingsGoal` (the class keeps its name; renaming it would change the stored entity): `kind` (`GoalKind`:
  `safetyNet`, `netWorth`, `debtFree`, `saveFor`), `isPrimary` (the Home hero's goal, at most one), `targetDate`,
  `symbolName`, `sortIndex`, `safetyNetMonths`, `baselineMinorUnits` (`baseline`), `linkedItemID`, `linkedBillID`,
  `completedAt`.
- `Expense` and `IncomeEntry`: `source` (`EntrySource`, stored as `sourceRaw`, "" is typed by hand), `externalID`,
  `needsReview`, `bankAccountID`. `Expense` also has `goalID` and `netWorthItemID`; `RecurringBill` has `linkedDebtID`.
- `AllocationPlan`: `incomeType` (`IncomeType?`, nil until asked), `usualIncomeDay`, the two income-reminder
  switches, `goalSharePercent`, `smartSplitDismissedMonth`, `checklistSkippedRaw`, `isChecklistHidden`,
  `priceRefreshMinutes`.

**New models**, one file each in `Models/`, all in `AppSchema.models` and in the widget's file list: `NetWorthItem`,
`NetWorthSnapshot`, `Achievement`, `CheckInDay`, `BankConnection`, `BankAccount`, `BrokerConnection`. Rows point at
each other by `UUID` (`bankAccountID`, `connectionID`, `linkedItemID`), not by relationship, so deleting a
connection never cascades into the user's history.

**Money.** `NetWorthItem` is the one place that stores something finer than a minor unit. A unit price is `lastUnitPriceE6`
(millionths of the major unit, because a coin can cost under one grosz) and a quantity is `quantityE8`
(hundred-millionths, a satoshi). Both go through `Money.scaledInt(_:decimals:)` and
`Money.decimal(fromScaled:decimals:)`, which round half away from zero like `Money.minorUnits`; the item's `quantity`
(8 decimals) and `lastUnitPrice` (6) wrap them. Everything else is ordinary minor units plus `currencyCode`.

**How a manual item's value moves.** The current value is `valueMinorUnits` (the anchor, set on `valueDate`) plus,
for an asset, or minus, for a debt floored at 0, every `Expense` with `netWorthItemID == item.id` dated after
`valueDate`. Saving to a goal, an extra debt payment and paying a bill linked to a debt all create such expenses, so
deleting or undoing one moves the value back. Typing a balance re-anchors it through `setValue(_:now:)`, which sets
the value and the date together. A bank-linked item takes the bank's balance and a broker-linked one the broker's
quantity.

**The math** (Step 6) is four pure files in `Support/`, with no SwiftUI and no strings, so the screens word the results.
Money stays `Decimal` and is rounded to the currency's minor units (`NetWorthMath.rounded`, JPY to whole yen); the one
`Double` is inside `payoffMonths`, an estimate that is never stored.
- `NetWorthMath`: `currentValue(of:expenses:)` (above, plus a priced item with no usable quote takes its cost basis),
  `totals(items:expenses:)` giving `Totals { own, owe, liquid; net }` (archived items skipped; `liquid` is the owned
  cash and savings), `gain(of:expenses:)` (priced items only, nil while there is no usable quote),
  `monthlyDebtPayment(for:bills:)` and `payoffMonths`. A debt's payment is the `monthlyShare` of its active linked bills
  (`RecurringBill.linkedDebtID`) when there are any, else its typed `monthlyPayment`, never both. `payoffMonths` is nil when
  the payment is 0 or doesn't cover the monthly interest (compared as `Decimal`), 0 when nothing is owed, `ceil(B/P)`
  at 0 %, otherwise the amortisation formula.
- `IncomeEstimate.monthly(plan:incomes:today:calendar:)` gives the typical month and whether it came from history. Counted
  incomes are those `BudgetSnapshot.countsAsIncome` accepts, minus `isStartingBalance`. History needs the first counted
  income to be 30 or more days old; it is the sum over the last 90 days (or since the first income, today left out) over
  its days times `daysPerMonth`. The income type decides first: salary is the typed `monthlyIncome`; freelance and
  business use the history, else the typed income; mixed is the typed income plus the history of the non-salary entries.
  With no type, a monthly or biweekly cadence is the typed income and an irregular one follows the history. Where a salary
  or a mix has no typed month, the **logged paycheck** stands in (`IncomeEstimate.loggedPaycheck`: the latest Salary entry
  `BudgetSnapshot.isPaycheck` counts, in the plan's currency, not dated ahead; biweekly scaled by 26/12). The setup checklist
  reads the same function, so Plan and Home agree (Ignacy's call, 2026-12-17).
- `GoalProgress` turns a goal into a `GoalStatus` by kind. A safety net's basis is `estimate.monthlyTotal` (an estimate
  below `.medium` confidence), else income times needs% + wants% (always an estimate), else it has no target and Home asks
  for income or a week of spending; its target is basis times `safetyNetMonths`, its current is `totals.liquid`, and it
  is only reached on a non-estimate. Net worth measures `totals.net` against the goal's target (a negative net fills
  nothing), debt-free measures the baseline paid down (`reached` once `owe == 0`), and save-for adds the goal's
  `saved` to its contributions (`Expense.goalID`). A goal with no target is never reached. `monthlyPace` is the debts'
  payments for debt-free, otherwise the average moved to Savings over the last 90 days (savings-bucket expenses that
  aren't bill payments, with 30 or more days of history, `SpendingEstimate.window`), else the plan's savings share of
  income. `monthsToReach` rounds up and `reachDate` adds calendar months.
- `SmartSplit.suggest` needs income, some needs and at least `.medium` confidence. Needs% is needs over income rounded
  to 2 decimals, then up to a step of 5 and capped at 100; goals get the goal share of the rest, rounded half up to a
  step of 5; fun gets what remains, so the three always total 100. `differs(from:)` is true when any bucket is 5 points
  or more off the plan, and `apply(to:)` writes the three percentages as they are.

**Model files hold no display names.** The widget compiles `Models/`, so the labels of `GoalKind`, `NetWorthKind`,
`HoldingUnit`, `QuoteSource`, `IncomeType` and `EntrySource` go in app-only files, the way `SubscriptionReminders`
keeps its labels in Settings. **Secrets are not here either:** a bank token or broker API key lives only in the
Keychain as a this-device-only item (`Support/Keychain.swift`; broker keys through `BrokerCredentialStore`), never in
SwiftData or a CSV. Items are `AfterFirstUnlockThisDeviceOnly`, not `WhenUnlocked`, because a broker sync runs from the
background refresh while the phone is locked; Delete all data removes them with the rows (`DataReset.deleteAll`).

**Currency.** `StoreCurrency.adopt` rescales the new money fields with the rest: item value, cost basis and monthly
payment, snapshot assets and debts, and a goal's baseline. `BankAccount` is left alone: its currency and balance
belong to the bank, and sync refreshes the balance (Step 20). A priced item's `lastPriceAt` is
cleared only when its row actually changes currency, because the cached unit price was quoted in the old one and
there are no exchange rates; adopt runs on every launch, so clearing it for a row already in the plan's currency
would throw away a fresh price every time. `SharedStore.hasUserData` counts `NetWorthItem`, `BankConnection` and
`BrokerConnection` beside the older models, so the legacy-store move won't replace a store that holds only those.

**Migration.** All of this is additive, so SwiftData's automatic lightweight migration opens an older store.
`StoreMigrationTests` proves it against `Budget by S2GTests/Fixtures/StoreBeforeGoals/`, a store written by the build
before this step (`StoreFixtureGenerator`, disabled; regenerate it by hand only on the models you want to freeze). The
widget opens the store read-only and can't migrate it, so it shows "Open the app" until the app has launched once.

### Goals: screens

Step 9 of `docs/plan-goals-first.md`, in `Features/Goals/`. The Plan tab (next section) opens them; Home's goal hero opens the Plan tab.
- `GoalEditorView(goal:kind:)` creates or edits a goal of one of the four kinds. The kind is picked when the goal is
  created and fixed after. A safety net shows its live target as `months × one month of spending = target`, both from
  `GoalProgress.status` on a goal that is never inserted (a draft with `safetyNetMonths` 1 and N), so the editor can't
  disagree with the detail screen; the "Estimate" tag is `GoalStatus.isEstimate`. A debt-free goal stores
  `baselineMinorUnits = totals.owe` once, at creation, and can't be created while nothing is owed (a baseline of 0 has no
  target). A save-for goal can take its amount and date from an active bill that repeats every six months or yearly
  ("For a bill"); a bill without an amount is "Varies" and leaves the amount alone, never 0. Save explains itself
  in a footer after a tap that did nothing, and the write is claimed by a `SaveLatch`, with no `.disabled`.
- `GoalDetailView(goal:)` opens on one denim panel (`heroChrome`, as Home's card): the kind with the Main goal and Archived labels, the figure at 58 pt with its "saved of" line (a debt-free goal shows what is still owed), the seam that ends in a coin and the percentage or "Goal reached" (one VoiceOver element), the months covered and the Estimate chip, then the gold "Add money" capsule (`openAddMoney`). On paper under it: the projection (`GoalProgress.monthlyPace`, `monthsToReach`, `reachDate`),
  milestones (a safety net's 1, 3, 6, 12 and 24 months of cover; 25, 50, 75 and 100 % otherwise) and the contributions with
  swipe to delete. `completedAt` is set once, from `GoalStatus.isReached` and nothing else, so a safety net resting on an
  estimate never completes. The menu holds Edit, Make main goal, Archive and Delete.
- `ContributionSheet(goal:)` is "Add money". The destination is a **manual** item: `GoalDestinations.isManual`, which is
  `NetWorthActions.hasTypedValue(item) && !item.isArchived`, so not priced, not bank- or broker-linked and not archived
  (a priced or bank-reported value ignores tagged expenses, and the goal would show progress the item never gets). Liquid
  assets for a safety net, any asset for net worth, debts for debt-free; optional for save-for. The goal's `linkedItemID`
  is preselected, because `EntrySaver.saveContribution` falls back to it.

**A contribution is an expense and nothing else** (`EntrySaver.saveContribution`: the Savings transfer category, `goalID`,
`netWorthItemID`). Neither the goal nor the item stores the money: progress and the item's value are derived from the
expenses, so deleting one (the swipe, or the expense editor) takes the progress back, and the screens only record a
net-worth snapshot afterwards. **Deleting a goal** (`GoalActions.delete`) clears `goalID` on its contributions and keeps
them as expenses, so the money stays moved and the item it went into keeps its value. Both deletes on the detail screen show
the usual toast, "Deleted …" with Undo: `BillPayment.deleteForUndo` / `restore` puts the contribution back under its own id
(every stored value from `ExpenseSnapshot`, `Support/DeletedRecords.swift`) and pays again a due date it had reopened;
`GoalActions.restore` brings the goal back under its id and re-tags the contributions that are still untagged, main again
only if no other goal took that role. A restore finds its id already there and does nothing, so Undo can't add a copy. **`isPrimary`** is set only by
`GoalActions.makePrimary`, which clears it on every other goal; the editor's toggle and the menu both call it, and
archiving a goal clears it.

**Goals: motion.** `GoalDetailView` holds the seam and amounts it shows while `ContributionSheet` is open and releases them when the sheet is dismissed, so the fill and the digit roll play on screen and not behind the sheet. A milestone draws its check (`.symbolEffect(.drawOn)`) when it is passed. The goal-reached pulse and pop come from "Shared motion pieces" (under Add). Make main goal, Archive and Unarchive show a toast ("Main goal changed", "Goal archived", "Goal unarchived", no Undo). `ContributionSheet` shakes a refused Save, and the editor's preset pills animate and squash on a pick.

**Dates and fallbacks.** A contribution must be dated after its item's `valueDate`, because `NetWorthMath` counts only
expenses after it: the sheet's date picker starts at that date, and `EntrySaver.contributionDate(_:after:)` moves a
date at or before it to one second later (the expense editor does the same when it re-dates moved money). The category
is looked up by key: the live Savings transfer category, then the archived one, then the first live Savings-bucket
category, so a contribution never ends up uncategorized (uncategorized counts as spending). The goal's `linkedItemID`
is used when no item is chosen only if that item is still manual; an archived or priced link leaves the contribution
untagged.

### The Plan tab

Step 10 of `docs/plan-goals-first.md`, in `Features/PlanTab/`. `PlanTabView` is a `NavigationStack` over a `ScrollView` of
cards on `WashedPageBackground`. It reads goals, net-worth items, **every** expense, active bills, incomes, the plan and the
`NetWorthSnapshot` history, builds `SpendingEstimate`, `IncomeEstimate` and `NetWorthMath.totals` once per render, and
hands each goal's `GoalProgress.status` the same inputs `GoalDetailView` uses, so the two screens can't disagree. Goals
are filtered in memory (`!isArchived`, not deleted, still in a context): a goal deleted from its detail screen stays in the
query for a render, and reading it can trap. In order:

1. **Main goal** (`isPrimary`): `GoalSummaryCard(goal:status:)` → `GoalDetailView`. It takes plain inputs and draws a smaller denim card (`denimSurface` at corner 22, one stitch row at inset 6, no rivets, white text): the kind and name with a chevron, the amount at 34 pt with "of" the target beside it (stacked when it doesn't fit), then
   a full-width seam that ends in a coin (`GoalSeam`, below) with the percentage as text under it; Home's goal hero (Step 11) reuses `GoalSeam`. With no main goal, "Choose your goal"
   opens `GoalEditorView` as a sheet (the editor has its own `NavigationStack`).
2. **"Your monthly plan"** (`SmartSplitCard`): income (`IncomeEstimate`, "average of your last 3 months" when
   `fromHistory`; a logged paycheck standing in for a missing typed month is not an average, so it has no caption), needs ("learned from N days of your spending"), what is left, and a Needs · Fun · Goals bar. The bar shows
   the **suggestion** (`SmartSplit.suggest`) while there is one and the plan's own percentages before, so the slider moves
   it. The slider ("More for fun" to "More for goals", steps of 10) writes `plan.goalSharePercent` only; the plan's three
   percentages change only through "Use this split" (`SmartSplit.apply`, then the toast "Plan updated"). The button
   follows `PlanSplitRules.showsUseThisSplit`: a suggestion exists, it isn't `needsExceedIncome`, and it `differs` from the
   plan by 5 points or more. `smartSplitDismissedMonth` is not read here: only Home's `SmartSuggestionCard` writes it ("Not now"), and the Plan tab keeps offering the split. Below `.medium`
   confidence (`SpendingEstimate.mediumConfidenceDays`, 30 days) the card says "Early days" with the days left instead of a
   suggestion; when needs are at least the income it says so and offers no split. The slider is hidden in both cases: it has
   nothing to move. The projection ("N months, around <month year>") uses the suggestion's `toGoals` per month, or the plan's
   savings share without a suggestion, through `GoalProgress.monthsToReach` and `reachDate`; it is left out for a debt-free
   main goal, whose money is the debt payments.
3. **"This pay period"**: a Needs and a Wants box (`periodCard`: spent / budget from `BudgetSnapshot`, a `PocketMeter`, and the last 3 expenses of the pay
   period filed under that bucket; the Wants box only when the plan has a Wants share), only when `BudgetSnapshot.make(...).hasIncome`.
4. **Other goals**: the non-archived goals except the main one, as rows with a progress bar and a percentage, then "New goal"
   (a sheet). The card waits for a first goal.
5. **Net worth**: the card is a `NavigationLink` over the top (net as `AmountText`, `OwnOweBar` (shared with `NetWorthView`) and
   "Prices as of <relative day>" from the latest `lastPriceAt`, left out with no priced item) → `NetWorthView`, with
   `NetWorthTrendSection` under it, outside the link so its picker takes taps. `NetWorthSnapshotWriter.record` runs when
   the tab appears, like `NetWorthView`.
   - **The trend.** A 1M / 3M / 1Y / All picker (`@State`, default All, not stored; a menu at accessibility sizes), then
     "+320 zł since 12 Oct" ("−…", or "No change since …"; the sign is in the words, `.privacySensitive()`), a Swift Charts line
     plotted by day (`Date` on x, not the index), and the first and last day under it. It needs two snapshots overall; a range
     holding fewer says "Not enough history in this range yet". The figure, line and dates are one VoiceOver element ("Net
     worth up 320 zł since 12 October"). The math is `Support/NetWorthTrend` (`NetWorthRange`, `NetWorthTrend`): the window starts
     N calendar months back from the start of today, the change is the last point minus the first of the window in minor
     units, and only the chart's y values are `Double`. `Sparkline` is untouched (Home's Last 7 days tile still uses it).

**Motion.** A plain visit plays nothing. The cards and rows press like the Home tiles. A section or row that appears after a save (the main goal, the period card, a goal row, the net worth card's parts) comes in with `pocketInsert`. `GoalSummaryCard` draws its ring, amount and percentage from one `SeenValue`, so they move together when the tab is next seen. The Smart split figures roll, the slider ticks a selection haptic at each 10% step, and "Use this split" gives a success haptic. Insights are keyed by a stable per-kind key and come in 40 ms apart; a line that `InsightWording` rewrites crossfades. The net worth total and the trend's change roll, the trend's line and dates crossfade, and the range picker gives a selection haptic. See "Shared motion pieces" under Add.

### Profile: how you earn

Step 16, in `Features/Plan/PlanView.swift` and `IncomeHistoryView.swift`. Onboarding asks no income question, so Profile is the only
place the income type, the schedule and the amounts are entered, and a first visit lands on it with nothing set: the first card,
"How you earn", then says "Start here" and the rest of the screen depends on its answer.

- **The type maps the cadence, and only picking one writes either.** Freelance and Own business set `.irregular`, Mixed sets
  `.monthly`, Salary keeps `.monthly` or `.biweekly` and turns `.irregular` into `.monthly`. Opening the screen changes nothing, and a plan
  with no type keeps today's three-way cadence picker, Irregular included. A salary or mixed plan shows monthly and biweekly (plus
  Irregular only while the plan holds it). Everything below is keyed on `payCadence == .irregular`, which the type sets.
- **Irregular earners** see "Next money expected" (it feeds `PayCycle`, and the de-dupe above), "Usual income day" (Not set, 1–31), a
  suggestion, and the two switches "Remind me the day before" and "Remind me the day after if I haven't logged it" (dimmed until a day is
  set). The Income card's field reads "Typical month" (still `monthlyIncomeMinorUnits`, the number `IncomeEstimate` falls back to) and the
  gross-to-net helper is left out. No stored property was added.
- **A logged salary is the monthly income, with no "Use it" step.** For a non-irregular plan whose "Monthly income" is 0, the latest
  logged paycheck (`IncomeEstimate.loggedPaycheck`) is the income Plan reads and the checklist counts; a typed "Monthly income" still wins.
  The former "Use it" prompt (`LoggedSalarySuggestion`) copied the salary into the typed figure, so one later paycheck was ignored
  (Ignacy's call, 2026-11-17, and 2026-12-17: no "Use it" step).
- **`IncomeHistory`** (`Support/IncomeHistory.swift`, pure). `usualDay(incomes:)` takes the day of the month shared by the most of the
  latest 6 incomes and returns nil unless some day appears at least twice; a tie goes to the newer income. A starting balance (not an income
  day) and an entry dated ahead are ignored. The suggestion "You usually log income around the %lld. Use it?" shows only while it differs
  from the day already set. `months` and `summary` back the history screen: 12 months of minor-unit totals, and an average and lowest month
  over the finished months since the first income (the month in progress is left out as soon as one finished month exists; quiet months
  between paid ones count as 0).
- **Income history** (a row in the Income card, pushed on Profile's stack by `isShowingIncomeHistory`): a `List` under the system navigation bar (see "Pushed screens"). A card with the bars (`BarMark`, y hidden, one VoiceOver element) and the average and lowest month as `AmountText`,
  then every logged income as an `IncomeRow` (internal now). A row opens `IncomeEditorView`; a swipe deletes and reschedules reminders.
- `planScreenFields` includes the four new fields, so a change saves at once, and each one reschedules reminders.

### Net worth: the screens

Step 7 of `docs/plan-goals-first.md`. The Plan tab's Net worth card (see "The Plan tab") pushes
`Features/NetWorth/NetWorthView`. It lists typed items and priced holdings (next sections) and broker holdings ("Brokers and exchanges"); bank balances arrive in
a later step and reuse the same rows. `NetWorthKind+Display` holds the titles, symbols and the two editor groups
(`typedOwnKinds`, `oweKinds`) because the widget compiles the model file.

- **The list.** A header card (net worth as `AmountText`, a two-part capsule bar of own and owe, a legend whose markers are a
  dot and a ring so the parts read apart without colour, and a Swift Charts line of `NetWorthSnapshot` over 12 months, hidden
  under two points) over "What you own" and "What you owe". A row is icon, name, kind (left out when the name is the kind's
  title), the value from `NetWorthMath.currentValue` and "Updated <relative day>" (`RelativeDay`, since `RelativeDayText` is in
  the widget). A debt row says "<payment> a month" (`monthlyDebtPayment`), "Paid off in about N months" (`payoffMonths`, a
  plural key) or "Paid off" at 0. Rows stack at accessibility sizes like the bill rows. Archived items are not listed, as
  `totals` skips them.
- **The editor** (`NetWorthItemEditor(item:kind:)`, which Steps 9 and 12 call) shows the value as it stands now, so an edit
  that leaves it alone doesn't re-anchor: only a changed value, or a flip between asset and debt (linked expenses move the two
in opposite directions), calls `setValue(_:now:)` (`NetWorthActions.needsReanchor`). A debt adds "Monthly payment",
  "Interest per year (%)" (basis points in the store) and "Paid by bill", a picker over loan bills. Picking a bill makes it the
  only one that pays this debt (`NetWorthActions.setPayingBill`); it is applied only when the picker changed, so a debt that
  several bills pay (the bill editor can link more than one) keeps them on a plain save. Priced, bank- and broker-linked
  items show their value read-only. A new item claims a `SaveLatch`; unsaved edits use `discardChangesConfirmation`.
- **Take money out** (`TakeMoneyOutSheet`) is for typed assets: from a row's context menu it lowers the value at once
  (`NetWorthActions.takeMoneyOut`, re-anchored at now, stopping at 0), from the editor it lowers the value being edited and
  waits for Save.
- **Debts and bills.** `BillEditorView` offers "Pays off" for a loan bill (`linkedDebtID`), and `BillPayment.markPaid` copies
  that id to the expense. `NetWorthActions.delete` clears `linkedDebtID` on every bill and `linkedItemID` on every goal that
  pointed at the item; logged expenses stay, and an id that matches nothing moves no value. Every delete on the net worth
  screens (the swipe, the menu, both editors) goes through `NetWorthActions.deleteOfferingUndo`, whose toast's Undo
  (`NetWorthActions.restore`) re-inserts the item under its id with its stored anchor, so the still-linked expenses move it
  as before, and re-links the bills and goals it let go of that nothing else claimed meanwhile. It skips a broker holding
  that a sync has already brought back.
- **Motion.** Values on the list, the editors and "Take money out" roll. "Take money out" from the list applies in the sheet's `onDismiss`, so the row's value rolls while it is in view. `HoldingEditor` shows "Searching…" only after 150 ms and brings results in 30 ms apart. `ConnectBrokerFlow` pops "Pasted", shakes on a failure and draws the check when connected. All of it follows "Shared motion pieces" (under Add).
- **History.** `NetWorthSnapshotWriter.record` upserts one row per day from `NetWorthMath.totals`, rewriting it each time so
  the day's last reading stays. The row's `day` is a day-only date, found and read through `DayOnly.day` (see "day-only
  dates" under the safe-to-spend section), so a change of time zone neither adds a second row for a day nor moves a point. It runs when an editor saves, an item is deleted or reduced, `NetWorthView` appears, whenever the totals change while the
  Plan tab is built (`PlanTabView`'s `onChange`: every tab is built once and only hidden, so its `onAppear` misses a bill paid or
  an expense deleted on another tab), and on
  the scene turning active and going to the background (`Budget_by_S2GApp`), so a bill paid in between still lands in
  today's point. With no item and no earlier row it writes nothing; once there is history, a day with every item gone
  records 0.

### Prices: the data layer

`Support/Prices/` (app-only; the widget never compiles it). The screens and the refresh triggers are the next section.
Appendix B of `docs/plan-goals-first.md` has the sources and the accepted Yahoo risk.

- **`QuoteFeed`** is `quotes(for: [String]) async throws -> [String: Quote]`, with `Quote` = price per unit, currency and
  `asOf`. A symbol the source doesn't know, or a price that won't parse, is left out of the result rather than failing the
  batch. Feeds: `YahooStockFeed` (spark, 20 symbols a request), `CoinGeckoFeed` (by id; asked for the plan's currency when
  `CoinGeckoFeed.supportedCurrencies` lists it, USD otherwise), `GoldAPIFeed` (USD per **troy ounce**, one request per
  metal; gold falls back to NBP's PLN-per-gram price turned into the same per-ounce shape).
- **Parsers are separate static functions** (`parseSpark`, `parseSimplePrice`, `GoldAPIFeed.parse`, `parseNBPGold`,
  `NBPRates.parseTable`, `FrankfurterRates.parseLatest`, `SymbolSearch.parseYahooSearch` / `parseCoinGeckoSearch`) and a body
  that isn't the expected shape throws `PriceError.malformed`. That includes CoinGecko's rate-limit body, which would
  otherwise read as "no coins". Numbers go `Double` → shortest text → `Decimal` (`PriceHTTP.price`), and zero, negative and
  non-finite prices are no price.
- **London pence.** Yahoo reports `GBp` / `GBX`, and `Subunit.normalize` divides by 100 and calls it GBP (also `ZAc`, `ILA`).
- **`RateFeed`** answers "how many `target` does one unit of X buy": `NBPRates` (table A, then B only when a code is missing;
  X → Y is `mid_X / mid_Y`, PLN = 1), then `FrankfurterRates` (inverts its "1 target is r of X"). `RateFeedChain.live`
  tries them in that order and throws only when nothing at all came back. `…/tables/A/` is always the latest publication,
  so the plan's "404 means step back a day" doesn't arise.
- **HTTP** is `PriceHTTP.get`: HTTPS only, a 10 s timeout, 429 → `PriceError.rateLimited`, other non-2xx → `badStatus`.
  `PriceHTTP.url` escapes every query value to the unreserved characters, because `URLQueryItem` leaves `&` and `+`.
  `PriceHTTP.session` follows a redirect only to the same host and only over https (`HostBoundRedirects`), has a 30 s
  resource timeout (the request timeout only measures silence) and reads through `BoundedBody.load`, which refuses a declared
  length over 2 MB and stops reading at 2 MB (`@concurrent`, in 64 KB chunks, so the loop is off the main actor); an
  over-size body is `PriceError.malformed`. Where a feed's rate multiplies an amount that is then stored (the Apple Pay
  action's foreign payment), the product goes through `Money.checkedMinorUnits` (nil outside the 10^15 bound) rather than
  `minorUnits`, which would hand back a wrong number; `PriceRefresher.apply` bounds a price and the value it makes the same way.
- **`SymbolSearch.search(_:in:)`** takes the holding type: stocks go to Yahoo (shares and ETFs only, `.WA` ranked first),
  crypto to CoinGecko after the eight built-in presets, metals are presets only (Gold `XAU`, Silver `XAG`, names localized).
  An empty query returns the presets and makes no request. `symbol` is what the store keeps (a Yahoo symbol, a CoinGecko id,
  `XAU`), `displaySymbol` what the user knows it by. `TroyOunce.grams` = 31.1034768.
- **`PriceRefresher.refresh(context:plan:now:force:feeds:backoff:)`** (`@MainActor`) prices every active, priced item in the
  plan's currency (a row in another currency is one `StoreCurrency.adopt` hasn't reached; writing minor units for it would
  be wrong). The three sources are fetched concurrently, rates are fetched once for the currencies that differ, and then each
  item gets `lastUnitPriceE6`, `lastPriceAt` = the fetch time (`now`, not the market's `asOf`, so a closed market doesn't
  keep the list due), `valueMinorUnits` = quantity × the **rounded** E6 price (the same product
  `NetWorthMath.currentValue` shows) and `valueDate`. A metal in grams is the ounce price ÷ 31.1034768. One save, after
  `NetWorthSnapshotWriter.record`. **A holding that gets no usable price keeps its stored price and value**; a save error restores them.
  A price that rounds to 0 at E6, or would overflow the scaled integer, is skipped like a missing one.
- **Results.** `.updated(n)` when at least one holding got a price (other sources failing doesn't hide that), `.notDue`
  (nothing priced, or not due), `.rateLimited(until:)` (paused, even for a forced refresh), `.offline(lastUpdate:)` when every failure was a connectivity `URLError`, `.failed`
  otherwise. Due is judged on the *newest* `lastPriceAt`, so one symbol that never answers can't keep the list due.
  `isDue`: interval 0 is "only when I refresh", never due by itself; a last refresh in the future counts as due.
- **Backoff.** `PriceBackoff` (in memory) pauses refreshing with a reason. A 429 pauses `.rateLimited` until the next due time
  (15 minutes for the manual interval), and `force` skips the due check but not that pause. A refresh that asked the feeds and
  priced nothing pauses `.failed`, because `lastPriceAt` hasn't moved and the one-minute timer would otherwise ask every feed
  again: 5 minutes when every failure was a connectivity error, 15 otherwise (a cancel pauses nothing). During a `.failed` pause
  an unforced refresh returns `.notDue`, so the badge from the refresh that failed stays, and a pull to refresh asks anyway.
  A refresh that prices at least one holding clears the pause, and a clock set back before the pause began ends it (as `isDue` does).
- **Privacy and staleness.** All feeds use `PriceHTTP.session`: ephemeral, no cookies, no cache (Yahoo's cookies on the shared
  session would be a lasting identifier). A quote whose `asOf` is over 30 days old (a delisted ticker) is not a price. The
  holdings are read again after the network awaits, so a currency change or delete in flight is never written over.
  A failed save restores only this refresh's own values, not the whole context.
- **Precision (decided in Step 8a).** Prices stay E6 and quantities E8, as the stored property names say. A price under
  0.0000005 of the plan currency is unusable rather than stored as 0; the preset coins are all far above that. The
  `Money.scaledInt` overflow limit (about 92 billion units at E8) is guarded where a refresh writes, not in `scaledInt`.

### Holdings: screens and refresh

Step 8b of `docs/plan-goals-first.md`; the data layer above is untouched.

- **Adding.** Net worth's Add menu and its empty state offer "Add an investment" → `HoldingEditor`, which asks the type
  first (`HoldingType`: Stocks and ETFs, Crypto, Gold, Silver) and shows the rest once a symbol is chosen. The map is
  stocks → `.investment` / `.share` / `.stock`, crypto → `.crypto` / `.coin` / `.crypto` (the symbol is the CoinGecko id),
  metals → `.preciousMetal` / `.gram` or `.troyOunce` / `.metal` (`XAU`, `XAG`). Stocks search through
  `SymbolSearch.search(_:in:)` 400 ms after the last keystroke (`.task(id:)` cancels the previous one), or take a typed
  symbol (`HoldingForm.typedSymbol`, capitals); crypto filters the eight presets at once and adds provider results,
  and a failed search leaves the presets so a coin can be added offline; metals have a unit picker and quick picks
  (1 oz coin; 1, 10, 100 g). "What you paid" is typed per unit or as a total (a segmented switch that re-expresses the
  amount so the total stays) and the store keeps the total as `costBasisMinorUnits`. The quantity goes through
  `Money.scaledInt(_, decimals: 8)`. A new holding starts at its cost as `valueMinorUnits`, is saved, and then a forced
  refresh runs in an unstructured `Task`, since a `.task` would die with the sheet.
- **Editing a priced row** opens `HoldingEditor(item:)`, not `NetWorthItemEditor`: the symbol, type and unit are locked
  (a price per gram is no price per ounce), while name, quantity, cost and date stay editable. Saving re-derives
  `valueMinorUnits` as quantity × the stored E6 price, the same product `PriceRefresher` writes, so the row is right before
  the next fetch; with no price yet the cost stands in. "Worth now" and the gain or loss show only once there is a usable
  price and a cost: an arrow plus "Gain", "Loss" or "No change", never red or green. A holding with no price source (a
  priced row restored from a backup without one) still opens the plain editor.
- **Rows.** "<quantity> × <price>" (metals as `Measurement`, `.asProvided` so grams stay grams) and "As of <day>" from
  `lastPriceAt`; with no price yet the value is the cost and the row says "Waiting for a price". The value is always the
  stored one.
- **The badge.** `PriceRefreshStatus.shared` (`@Observable`, in memory like `PriceBackoff`) is the one door every refresh
  goes through (`run(context:plan:force:)`) and remembers how the last *fetch* went and which holdings it left without a
  new price (`lastPriceAt` not equal to that refresh's `now`). The badge is per holding (`badge(for:)`): a missed holding
  reads "Offline" after an `.offline` refresh and "Update failed" otherwise, so with Yahoo down and CoinGecko up the stocks
  are badged while the coins are not (a symbol and a word either way). `.notDue` and `.rateLimited` asked nobody and change
  nothing, so the minute timer under "Only when I refresh" can't clear the badge. A cancelled refresh (the app leaving
  `.active`, iOS ending the background time) records nothing: its `.failed` is the fetches' `URLError.cancelled`, not an
  answer. A cold start has no outcome, so rows show only "As of". A call during a refresh in flight returns nil, except a
  forced one, which waits its turn.
- **Triggers.** (a) The scene turning `.active` calls `refresh(force: false)`. (b) `.task(id: scenePhase)` on the root view
  runs `AppLaunch.keepPricesFresh`: sleep 60 s, refresh (not-due is cheap), until the phase changes. (c) Pull to refresh on
  the net worth list and a holding just added force it (a rate-limit pause still holds). (d) Background, best effort:
  `.backgroundTask(.appRefresh(PriceBackgroundPlan.taskIdentifier))` on the `WindowGroup` runs
  `AppLaunch.refreshPricesInBackground` on the main actor with `container.mainContext`, then submits the next request.
  Going to `.background` and changing the setting call `PriceBackgroundPlan.schedule`: a `BGAppRefreshTaskRequest` whose
  `earliestBeginDate` is `nextRequestDate(intervalMinutes:now:)` (now + interval, nil for 0), or a cancel when the interval
  is 0 or nothing is priced. SwiftUI registers the identifier itself, so there is no `BGTaskScheduler.register`. The id is in
  `BGTaskSchedulerPermittedIdentifiers` and `UIBackgroundModes` has `fetch` (`Config/Budget by S2G-Info.plist`, merged by
  `GENERATE_INFOPLIST_FILE`). The privacy manifests need no change.
- **Settings → Connections → Price updates** (`PriceUpdatesSettingsView`) is an inline picker over `PriceUpdateInterval`, stored in
  `plan.priceRefreshMinutes`: 15 minutes, 1 hour, 4 hours (the default), 1 day, 0 = only when I refresh. Its footer says
  only the names of what you track are sent, and the credits "Powered by CoinGecko" and "Yahoo Finance" are
  `Text(verbatim:)`; NBP's is the localized "Source: NBP" (pl "Źródło: NBP"), since its first word is a word.
- **Privacy wording.** Pocket still has no server, but it is no longer offline: the requests are price lookups that
  carry the names of what is tracked, never amounts or quantities, and, for a person who connects one, the calls to
  that broker (next section). A card payment logged in another currency (Apple Pay taps, below) also asks the rate feeds
  for that one rate, with the two currency codes and never the amount. The App Privacy label stays "Data Not Collected":
  nothing reaches Pocket's makers.
  `PrivacyPolicyView` and `docs/app-store/privacy-policy.html` have a "Prices" point that names the providers (an IP
  address is personal data under GDPR); the listings and `docs/app-store/app-privacy.md` say the same.

### Brokers and exchanges

Step 21 of `docs/plan-goals-first.md`. `Support/Brokers/` and `Features/Brokers/` are app-only (the widget compiles neither).
No schema change: `NetWorthItem.brokerConnectionID` / `externalHoldingID` and `BrokerConnection` came with Step 3.

- **Keys.** `BrokerCredentialStore` keeps one `{key, secret}` JSON item per connection id in the Keychain (`Support/Keychain.swift`).
  `BrokerConnection` holds only the broker (`brokerRaw`, a `Broker` case), a label, `statusRaw` (`BrokerStatus`: connected or
  needsAttention) and `lastSyncAt`. A key is never in SwiftData, a CSV or a log; the secret is never on screen (the setup screen
  takes each part with a "Paste" pill that reads `UIPasteboard` and empties it again, since the system `PasteButton` can't take the app's font or button
  style). Calls go straight from the phone to the broker (`BrokerHTTP`: HTTPS only, an ephemeral
  cookie-less session, 15 s request and 30 s resource timeout), never through a relay. `BrokerHTTP` refuses every redirect
  (`RefuseRedirects`: each call goes to a fixed broker host, and a followed redirect would resend the key headers), so a 3xx
  is `server(3xx)`; the live transport reads through the same 2 MB `BoundedBody` as the price feeds, and a larger body is
  `malformed`. Numbers a broker supplies go through `Money.checkedMinorUnits` and `Money.checkedScaledInt` (a quantity
  against `Money.maxHoldingQuantityE8`, 9e10 units), which return nil instead of a wrong `Int`.
- **Connectors.** `protocol BrokerConnector { validate() -> Permissions; holdings() -> [BrokerHolding] }`, one per broker, each
  with an injected `BrokerTransport` so tests hand in recorded answers. Signing is CryptoKit only. A fetch that fails throws;
  it never returns an empty list, because an empty answer archives holdings.

  | Broker | Auth | Permissions | Holdings |
  |---|---|---|---|
  | Trading 212 (`live.trading212.com/api/v0`) | HTTP Basic `key:secret` | not reported | `equity/positions` (scope `portfolio`); `validate` reads it too and `holdings` reuses that answer, as positions allow one request a second |
  | Binance | HMAC-SHA256 hex of the query, signature last, `X-MBX-APIKEY` | `sapi/v1/account/apiRestrictions` | `api/v3/account` free + locked |
  | Kraken | POST `nonce=`, HMAC-SHA512 of path + SHA256(nonce + body) over the base64-decoded secret | `private/GetApiKeyInfo` | `private/Balance` |
  | Coinbase (CDP) | JWT per request, `uri` claim "GET api.coinbase.com/path", ES256 as raw r‖s | `brokerage/key_permissions` | `brokerage/accounts`, all pages |

  The Kraken nonce is `max(last + 1, now in ms)` (`KrakenNonce`), since validate and balance can share a millisecond. A Coinbase key
  whose `key_permissions` is a 404 is "not reported". A Kraken key whose key info answers "Unknown method" is refused as `invalidKey`: Kraken
  documents `GetApiKeyInfo` as needing no permission, so the check fails closed, and as a key problem the connection is marked
  as needing attention instead of backing off for good. Any other failure, a 500 included, is an error to
  retry, never a pass. Every sync repeats the permission check before it fetches holdings, so a key given trade or withdraw rights
  later marks the connection as needing attention and fetches nothing. Advanced Trade rejects the Ed25519 keys the CDP portal offers by default,
  so such a secret is `unsupportedKey` and the Coinbase step says to choose ECDSA.
- **Fail closed.** A reported-but-odd permission answer refuses: Binance's documented flags count as on unless literally `false`
  (and any unknown `enable…` flag or `enableFixApiTrade` that is on refuses), Kraken accepts only a granted set inside
  `readOnlyPermissions`, and Coinbase's absent `can_trade` / `can_transfer` count as true. A Binance 400 with code -1022,
  -2014 or -2015 is a key problem ("Needs attention"); a wrong phone clock (Binance -1021, Kraken "Invalid nonce") is an error to
  retry. A sync re-checks after its awaits that the connection and its Keychain item still exist and that the plan's currency
  hasn't changed, so a disconnect or a currency change mid-sync writes nothing (a new connection leaves the cost unset); a quantity over the E8 limit (9e10) skips the holding and leaves an
  existing row as it is.
- **Refusing a key.** `Permissions.requireReadOnly()` throws `BrokerError.keyCanMoveMoney` ("For your safety, create a read-only
  key.") for any trade, borrow, futures, withdraw, transfer, earn or deposit right, and `missingPermission` when the key cannot
  read. Trading 212 has no permission report, so its setup screen says "Create the key with read permissions only.
  Pocket can't move money, and doesn't need to."; so do Coinbase's and Kraken's, which can be unreported (above). Only Binance is always checked.
  For Trading 212 and Coinbase, Connect stays disabled until the "This key can't trade or withdraw" toggle is on.
- **A row it can't read throws.** A connector throws `BrokerError.malformed` on a position or balance it cannot parse, rather than
  dropping it, because `BrokerSync.apply` archives every holding missing from the answer. A real zero quantity is still left out.
- **Mapping.** A Trading 212 ticker maps to Yahoo (`Trading212Tickers`: "AAPL_US_EQ" is AAPL, "VUSAl_EQ" is VUSA.L, by country or by the
  exchange letter, with Meta's old code "FB_US_EQ" as the one exception); one it cannot map keeps `symbol` empty and the broker's own value stands in (an unpriced broker row takes `value`).
  Crypto codes map to CoinGecko ids through `CryptoAssets.coins` (checked against `simple/price`); `coin(forExchangeCode:)` folds
  Kraken's `XXBT` / `XETH`, the `.S .M .F .B .T` suffixes and Binance's `LD` Earn prefix, and skips cash and unknown coins.
- **Holdings as items (`BrokerSync.apply`).** One `NetWorthItem` per `(brokerConnectionID, externalHoldingID)`, found again including
  archived rows. It is a normal priced row (`symbol`, `quoteSource`, kind `.investment` / `.crypto`, unit share / coin, currency of the
  plan), so `PriceRefresher` prices it and `NetWorthMath` values it. The broker owns the quantity (E8) and the cost (Trading 212's
  `walletImpact.totalCost`, converted from the account currency with `RateFeedChain`; an unknown rate leaves the cost unset rather than
  wrong; exchanges give none, so no gain is shown). Dust that rounds to 0 at E8 and quantities of 1e9 or more are skipped. A position
  missing from a complete answer is archived, and the same row comes back un-archived when it returns. A second sync of the same
  answer changes nothing (`Outcome.changed` is false). The editor shows quantity and cost read-only, and Delete is hidden for these rows
  (the next sync would recreate them): disconnecting is how they leave.
- **Schedule.** `PriceRefreshStatus.run` calls `BrokerSync.syncDue` before the price refresh, so a sync is serialized with prices and
  follows the same triggers: due on `lastSyncAt` and the plan's interval, forced by pull to refresh (net worth and Connected brokers).
  A sync that added a holding forces the price refresh, since a new row has no price. Offline, rate limits and odd answers keep the
  rows; a rejected key sets `needsAttention`. `lastSyncAt` moves only on success, so any failure pauses that connection in
  `BrokerBackoff` (in memory, per connection id) for the plan's interval, at least 15 minutes, or 5 minutes when it was offline
  (every `URLError` from a connector, as `PriceRefresher` waits 5 for connectivity errors): without it the one-minute timer
  would send a revoked key or a 429 again every minute. A pull to refresh gets past the pause, except a 429's. A connection
  that needs attention is synced only by a pull to refresh; a sync that works clears the pause and sets it back to connected.
  A cancelled request (the app leaving .active) pauses nothing unless it was a 429, and a clock set back before a pause began ends it. `PriceBackgroundPlan` schedules the wake-up when there is a
  connection even before any row is priced.
- **Screens.** Settings → Connected brokers (`ConnectedBrokersView`: rows with count, last sync, "Needs attention", Disconnect; pull
  to sync) and "Connect a broker" at the top of "Add an investment" both open `ConnectBrokerFlow`, a sheet: pick the broker (one
  connection per broker), then `BrokerSetupView`: three illustrated steps with "Open <broker>" (a link to the broker's API key page,
  Trading 212's help article since keys are made in its app), a "Paste" pill for each of key and secret, the read-only line, then
  validate, read holdings, store, and "Connected · N holdings". A save latch guards the connection. Disconnect
  (`BrokerSync.disconnect`) deletes the Keychain item, archives the holdings and removes the connection; nothing changes at the broker.
- **Privacy.** The calls carry the key to that broker only, never through Pocket. `PrivacyPolicyView` ("Broker connections"),
  `docs/app-store/privacy-policy.html` and `docs/app-store/app-privacy.md` say so; the App Privacy label stays "Data Not Collected"
  because the developer cannot reach any of it.

### Safe-to-spend is computed in one place

`BudgetSnapshot.make` produces what Home and the widget show, so they can't disagree. It holds
the current `PayCycle`, the bills still due in it, and `SafeToSpend`. Since decision D8 the daily number is the
**wants** money: the plan's wants % of the cycle's income, less wants spending and unpaid bills filed under Wants,
divided by the days left, and capped by what the period has left after savings, all spending and all unpaid bills
(`safeToSpend.cycleLeft`, which feeds "Left until payday"). Needs (bills, groceries) come out of the rest. Without a
plan, or with a 0% wants share, it falls back to that capped remainder. `BudgetSnapshot.bucket(of:)` files an
uncategorized expense under Wants and an uncategorized bill or its payment under Needs, so paying a bill never moves the
number. An `IncomeEntry` with an `allocationBucket` goes whole to that bucket; without one it's split by the plan. A
paid bill (`Expense.isBillPayment`) counts as spending even in a Savings category, because it was reserved while unpaid.
Any other Savings-category expense (money moved to savings) stays out of `spent`, and the savings set-aside covers it
instead: the set-aside is the larger of the plan's savings share plus income sent to Savings, and what was moved to
Savings this cycle, so a transfer with no set-aside behind it (irregular pay has none) still lowers what's left (CR20). The pay cycle runs from the last payday to the next, or is the calendar month
when a salary has no payday set. Irregular pay with no date for the next money (or one already past) ends
`PayCycle.rollingDays` (30) calendar days from today, whatever the date (D13, CR23; `PayCycle.isRolling`): a month end spread
900 zł over 3 days on Oct 29 and over 30 on Nov 1, though nothing renews then, so now the per-day number moves only when money
is spent or earned. Its start is still the last income, the bills reserved are those due in those 30 days, and no payday
reminder is planned for it (the planner reads `nextExpectedIncomeDate`, never the cycle's end). Screens that name a payday
say "the next 30 days" instead for it (the breakdown, the To pay tile, Bills, the Spending hub, Plan's pay schedule); the
widget already shows no payday line without a known payday. For irregular earners the logged `IncomeEntry` rows are the income, and a new income doesn't
drop what the last one left: `BudgetSnapshot.carryOver` walks the earlier income days, each stretch passing on what it
had left after its spending and savings (floored at zero at every boundary, unpaid bills not taken off), and adds that to
the cycle's income as `carriedOver`, split by the plan with no savings set aside (CR19). It looks back only to
`carryOverHorizon` (175 days), which is also how far back the widget fetches expenses for the snapshot, so the two agree. For a salary
the logged rows are extras on top of the plan's monthly income, except entries marked `isSalary` (the Add tab's Salary
source): for a monthly or biweekly earner those are the paycheck arriving, so their total replaces the planned income
for that cycle instead of adding to it (CR18). With a known payday, a salary dated up to `earlyPaycheckDays` (3) before
it counts for the cycle that payday starts, since a weekend or holiday payday is paid early. The date math is in `Support/BudgetCycle.swift`.

Paydays, next-income dates, bill due dates (and an old build's `lastPaidDueDate`), goal target dates and a net worth
snapshot's `day` are day-only dates (T26, A2-03). They are stored as the start of the day where they were entered (`DayOnly.store`), and read back
through `DayOnly.day`: a start of day in the reading zone is that day; anything else on a quarter hour is a start of day
written in another zone, and the nearest UTC midnight names it (right for writers from UTC−12 to UTC+11:45; a tie, noon UTC, keeps the UTC day); any other time
keeps its local day. So Oct 10 entered in Warsaw stays Oct 10 in Los Angeles and Auckland, where `startOfDay` had read
Oct 9 and moved bills, paydays and reminders a day early. The stored form didn't change, so no row is rewritten (the
widget and background launches never write), and a reader that skips `DayOnly.day` reads a row at home as before.
`BillSchedule`'s init, `PayCycle`, the watermark in `DueDayStatus`, the reminder planner, the "Mark as paid" action
(whose request carries the due day's start where it was scheduled), the editors' initial values and the CSV export (a bill's first
due date, the plan's pay anchor and next income date, a goal's target date; and the import's match of an id-less bill row) read through it.
Paid and skipped day keys are formatted from the schedule's own dates, so a key written at home matches the same due
date abroad. Left: a date written at UTC+12 or further east (New Zealand, Fiji, Tonga, Kiribati) still reads a day early
west of there, an afternoon time on a quarter hour west of UTC that wasn't stored through `DayOnly.store` reads a day late (no writer makes one). `BillSchedule` computes
every due date from the anchor's day of the month, so a bill on the 31st lands on Feb 28 and is back on Mar 31.

`NetWorthSnapshot.day` is the one day-only date written daily, so one series holds rows written in different zones.
`NetWorthSnapshotWriter.record` finds today's row by the day each row names (it fetches the rows within 26 hours of the
local start of day, every start of that day in any zone, and filters them with `DayOnly.day`), updates it without
moving its `day`, and deletes any other row of that day; matching the local start of day alone had added a second row for
a day already recorded before a flight. The charts (`NetWorthTrend.Point.init(_:calendar:)`, `lastYearByDay` in
`NetWorthView`), the CSV export and the import's match of snapshots by day read through `DayOnly.day` too, and both
charts keep one point per day, the later row winning, for the pairs an older build left. Rows written from UTC−12 to
UTC+11:45 read as the day they were written for in every zone, so no two of them share a day. The same limit as above
applies further east: a row written at UTC+12 to UTC+14 reads a day early anywhere else, so after a trip there it can
land on the day of the row written before the trip (the chart shows one of the two, and the writer treats the row that
reads as today as today's).

A plan split by amounts (`AllocationPlan.splitMode == .amounts`, the Amounts method card; `splitModeRaw` is "" for the
percent split) takes another branch of `make`, beside `share(_:)`. Every bill is a need there, subscriptions too:
`needsBudget` is this cycle's bills, the paid ones as their expenses (`paidBillsThisCycle`, so a paid bill is never
counted again at `bill.amount`, and a "Varies" bill adds what was paid) plus the open occurrences (`unpaidBillsBeforePayday`,
where an unpaid "Varies" bill adds 0), plus income sent to Needs. `wantsBudget` is `wantsFixedMinorUnits`, a monthly
amount, turned into the cycle by `PayCycle.share(ofMonthly:cadence:)`: whole for a monthly cycle, 12/26 for two weeks,
and for irregular pay the cycle's days at 30.4375 days a month (the income rule would give irregular pay 0, and a daily
number of 0 for good). The savings are what is left, `amountsSavings` = split income − the bills − the wants amount −
everyday needs spending (needs-bucket expenses that aren't bill payments, after any income sent to Needs) − wants
spending above the wants budget, all in the one function `BudgetSnapshot.amountsSavings`; negative
when short, which the Plan screen words as "Short by X", while `plannedSavingsThisCycle` and the set-aside take it
floored at 0 (and, as for a percent split, only with planned income). The wants pool holds only spending that isn't a
bill (`wantsSpent`) and no bills (`wants.unpaidBills` is 0), so a subscription isn't reserved twice and paying one moves
nothing. While the income covers bills, wants and everyday needs, `cycleLeft` equals the wants money left; when it
doesn't, `available` takes the smaller and the daily number shrinks. A wants amount of 0 is a wants budget of 0, not the
"everything not promised" fallback of a 0% wants share. `needsSpent` is the paid bills, so the Plan tab's boxes read
Needs (bills, listing bill payments) and Wants (spending that isn't a bill). The widget reads the same `make`, and
`PlanSplitMode` lives in `AllocationPlan.swift`, which it already compiles.

A shortfall is worded by `SafeToSpend.ShortfallReason` (over income, short of savings, over the wants budget). Home and the widget
both show it through `SafeToSpend.shownShortfall` / `shownShortfallReason`, which hide a shortfall that rounds to 0 at whole units.
Scheduled income and each bucket's share are rounded to minor units, and savings takes the remainder, so the shares add up to the income. `SafeToSpendBreakdown` ("How it's calculated") lists the cycle's logged income under the totals, led by a "Left from
before" row with `carriedOver` when it's above zero, so an irregular earner's entries add up to the income line.

### Home

Step 11 of `docs/plan-goals-first.md`, in `Features/Home/`. `DashboardView` reads every expense (no lower date bound, see its
`init`), the plan, incomes and active bills, builds one `BudgetSnapshot`, one `SpendingEstimate` and one `IncomeEstimate` per
render, and hands them down. Top to bottom:

1. **Header**: the Pocket mark (`PocketMark`: the `PocketLogo` icon at 32 pt, light and dark variants, and "Pocket" in Bricolage; one element
   read "Pocket", the heading; in dark a 1 pt `pocketHairline` rim and a soft shadow, since its near-black tile is close to the page) and the **streak pill** (`StreakPill`, below: "7-day streak", "Start streak" at 0, the coin and the number when the words would crowd the mark, which never shrinks)
   at the trailing edge, under the mark at accessibility sizes. There is no greeting; the mark replaced the date (2026-12-17).
2. **`GoalHeroCard`**: the denim card (`.denimSurface`, `.stitchedEdge` with insets 7 and 11, `.rivets`, corner 28, padded clear of the stitches). The main goal (`GoalProgress.mainGoal(in:)` over the non-archived goals, filtered for deleted ones like
   `PlanTabView.goals`) shows its name with a trailing chevron, the current amount at 58 pt (`AmountText(hidesZeroFraction:symbolColor:)`, white, the symbol
   at 86% white), a "saved of <target>" line worded by kind ("net worth of", "paid off of"), then the seam (`GoalSeam`, `.onDenim`, 24 pt coin). The name,
   the amount, that line and the seam are one button, and a tap selects the Plan tab. Under them is a bottom row: the percentage in front of the status
   line on the left, and a compact "Add money" capsule (`CoinButtonStyle`, gold, a faint top light and a short shadow that tightens when pressed) on the right, which opens the goal's `ContributionSheet`
   (`DashboardView.addingMoneyTo`); at accessibility sizes the capsule drops below the percentage. The status line is "On track for <month year>"
   (`GoalProgress.monthlyPace` / `monthsToReach` / `reachDate`), "Goal reached", or "Set aside money in your plan to see when you'll get there"; a
   debt-free goal with no debt payments shows none. Under the row, a safety net adds "%@ of %lld months covered" and an estimate adds the "Estimate" chip. When the card sees the goal cross its target (`goalReachedTracking`, never on first appearance), `onReached` hands it to `DashboardView`, which sets `completedAt` if it is empty and shows `GoalReachedSheet` (denim, the coin at 84 pt, the name, "Goal reached", the amount, "Set the next goal" and "Done"). If another sheet is up or still closing (`isSheetClosing`, set when a sheet's binding clears and cleared in its `onDismiss`), the goal waits and the sheet opens from that `onDismiss`. Nothing stores that it was shown, so reaching the goal again shows it again. A
   goal with no target yet (a safety net with no income or spending) shows the Plan tab's "no target" sentence and the capsule in place of the row. With no
   goal the card says "Pick what you're working toward and your progress shows up here." with a "Choose your goal" capsule that opens `GoalEditorView`
   (`ChecklistSheet.goal`); the setup checklist leaves its own goal row out for that reason (below).
   Motion: the figures button is a `PressableRowStyle` (dips to 0.98 and dims to 0.7; only the dim, fading, under Reduce Motion) and the capsule dims to 0.85
   on `.settle`. The card draws everything that moves through one `SeenValue` over the `GoalStatus`, so when Home comes back after a save the big amount rolls
   (`.numericText`, as the four numbers do) while the seam fills and the percentage rolls with it (`GoalSeam` takes `holdsUntilSeen: false` here, because a second
   `SeenValue` inside would hold the same change twice). When that seen fraction crosses from below 1 to 1 while the card is on screen (`onChange`, so never on
   first appearance, and no stored flag), `reachedPulse` counts up once: the "Goal reached" icon and the seam's coin pop 1.0, 1.15, 1.0 over 0.3 s
   (`goalReachedPop`). The count goes up one task later because the badge is inserted by the same change and a keyframe animator ignores a trigger that moved
   before it existed. Under Reduce Motion nothing is counted, so the badge only appears.
3. *(Review slot, Step 20: a comment in `DashboardView`, no code yet.)* Then, while the plan hasn't hidden it
   (`isChecklistHidden`) and it has something to list, **`SetupChecklistCard`** ("Finish setting up", Step 12; see "Setup checklist" below).
   `SetupChecklist.State.pendingSteps` is `pending` without the goal row, which the hero asks for itself, so a card with nothing else left stays away; its
   count reads "N of 7": `total` and `completedCount` leave the goal out too, so a goal changes neither number.
4. **`HomeSummaryGrid`**: one card with four numbers, 2 x 2 with a `StitchDivider` between the cells (vertical and horizontal), or one column of four
   at accessibility sizes, where two side by side cut their numbers. A cell is the private `HomeSummaryCell`: a `pocketLabel` title, the amount at 26 pt
   (`AmountText(hidesZeroFraction:)`), a caption and an accessory in the top corner. The amounts roll through a `SeenValue` (`.settle`).
   - *Free to spend*: the per-day figure, `PerDayFigure.shown(safeToSpend.perDay)` (rounded down; whole units from 10 up, minor units under 10),
     with "a day" after it, captioned "%@ left for %lld days" (the pool, `available` floored at 0); at or below zero it reads 0 a day and in a shortfall
     the caption is the `ShortfallReason` sentence instead (neutral wording, no red). A tap opens `SafeToSpendBreakdown`.
     With no income the tile holds "Add income" (`router.presentNewEntry(.income)`) instead.
   - *Saved*: `savedThisCycle` (money moved to Savings plus income sent to Savings). The "of %@ planned" caption and the ring
     show only when `plannedSavingsThisCycle > 0`; an irregular earner plans nothing and gets "This pay period" and no ring.
   - *Last 7 days*: the sparkline (`Sparkline(endsInCoin: true)`, 56 x 24 pt, its line ending in an 8 pt coin at today's value) and the comparison with the
     week before.
   - *To pay*: `unpaidBillsBeforePayday`, with "%@ of %@ paid" (`paidBillsThisCycle` of `billsThisCycle`) and a ring only when
     `billsThisCycle > 0`. A tap calls `router.showSpendingHub()`.
   - *Entrance*: only right after onboarding (below), the card fades in and rises 8 pt (`easeOut` 0.3 s) 0.15 s after the hero's reveal. `HomeSummaryGrid`
     takes a plain `isRevealed` (default true) from `DashboardView.isHeroRevealed`; an ordinary visit to Home has no entrance.
   - *Minor units*: the headline amounts (the hero's figure and its "saved of" line, and these four) leave the minor units out only when they are zero
     ("2 340 zł", but "2 340,50 zł"; a currency with none never shows them), through `Money.headlineFractionLength(for:currencyCode:)` (`AmountText(hidesZeroFraction:)`,
     `Decimal.headlineText`). Row amounts (Recent, Coming up, bills) always show them. The cells' captions ("a day for", "of … paid") are rounded to whole units.
5. **`UpcomingBillsStrip`** ("Coming up"), when a bill is due in the next 30 days: a section header above one card of rows with stitch dividers between them
   (`HomeSectionHeader`: the title in `sectionTitle`, and "See all" in accent at the trailing edge, both outside the card; the link stacks under the title at
   accessibility sizes). "See all" opens the Spending hub.
6. **`SmartSuggestionCard`**: the smart split, shown when `HomeSuggestion.shouldShow` says so: a suggestion exists
   (`SmartSplit.suggest`), it `differs` from the plan, the bills step is resolved and it wasn't dismissed this month. "Bills step resolved" is
   `SetupChecklist.State.isResolved(.bills)`: a bill that isn't a subscription, or `bills` in `plan.checklistSkippedRaw` (a person with
   only subscriptions is asked about bills first). It reads the state whether or not the card is hidden. "Use it" calls
   `SmartSplit.apply(to:)`, saves behind a `SaveLatch` and toasts "Plan updated"; "Not now" writes
   `HomeSuggestion.monthKey(for:)` to `plan.smartSplitDismissedMonth`.
7. **Recent** (`RecentExpensesCard`, with the same section header; "See all" opens History), or `FirstExpenseCard` once there is an income and nothing logged.

#### Streak

Step 13a, `Support/Streak.swift` (pure: day keys, a `Calendar` and "today" passed in), `Features/Home/StreakPill.swift` and
`StreakSheet.swift`. `activityDays(expenses:incomes:checkIns:calendar:)` returns the set of `RecurringBill.dayKey`s of every expense,
income and `CheckInDay` (a check-in's stored key as it is, a blank one dropped); `DashboardView` filters deleted or detached models first
(`streakDays`), like `checklistState`. `current(days:today:calendar:)` counts consecutive days ending today, or yesterday while today
isn't logged yet (`loggedToday` false: the run is alive until a whole day passes), else 0. `longest(days:today:calendar:)` is the longest run
up to today. Both step by calendar day from noon, never by 86,400 seconds, so a 23- or 25-hour day doesn't split a run. Future-dated
entries (the date pickers allow them) count in neither, so the 13b streak badges can't be earned by pre-logging. `checkIn` deletes its
row again when the save throws, so a retry isn't mistaken for a duplicate.

The pill is a `PillButtonStyle` button with a coin (`CoinMark`, 14 pt) and "N days", labelled "%lld-day logging streak" for VoiceOver. The count is drawn through a `SeenValue`, so when it goes up
(a save made on another tab) the number rolls and the coin pops 1.0, 1.2, 1.0 over 0.3 s once Home is seen; a fall (a broken run) and the first appearance do neither, and under Reduce Motion the number changes plainly. It is shown
when the streak is above 0 or any activity day exists, so it reads 0 after a broken run, and it is hidden for a store with no entry,
income or check-in. It opens `StreakSheet`, which gets Home's day set (no second fetch) and shows the current and the longest streak, a
status line ("You're all set for today" with a checkmark once today has any entry or check-in), "Nothing to log today" and "Log
something". "Nothing to log today" calls `Streak.checkIn(on:context:)` behind a `SaveLatch`: it inserts one `CheckInDay` for today's key
unless one exists, and saves. The button then gives way to the done line (Home's query hands the sheet the new day). "Log something"
dismisses the sheet, then `router.presentNewEntry(.expense)`. A check-in is the only thing that counts toward a streak without being
spending, so it is the one achievement input (13b) the store can't derive from expenses.

`BudgetSnapshot` carries the figures the summary needs (`paidBillsThisCycle`, `savedThisCycle`, `plannedSavingsThisCycle`,
`billsThisCycle`); the widget reads none of them. `PercentRing` (the caller words its VoiceOver label), `Sparkline` and `SummaryTile` are in `DashboardCards.swift`; Home no longer uses `SummaryTile` (its cells are
`HomeSummaryCell`, in `HomeSummaryGrid.swift`), only the onboarding scene does, which draws it without a surface inside its own card. The file also keeps `SafeToSpendBreakdown`, `CardHeaderRow`,
`RecentExpensesCard`, `FirstExpenseCard` and `UpcomingBillsStrip`.
Each cell is one VoiceOver element; a cell's ring is read inside it with its own label ("40% of bills paid").

#### Setup checklist

Step 12, `Support/SetupChecklist.swift` (pure, no strings), `Features/Home/SetupChecklistCard.swift` and `Features/Bills/QuickBillsSheet.swift`.
`SetupChecklist.evaluate(plan:goals:bills:items:expenses:incomes:notificationsAuthorized:)` returns a `State` (`done`, `skipped`; `isResolved`,
`pending`, `completedCount`, `isComplete`) over the eight `Item`s: goal, income, bills, subscriptions, savings, debts, firstExpense, reminders.
The header's `total` and `completedCount` count the seven the card lists: the goal is left out, since its card is the hero's.
The deferred bank sync (Step 19) would put `bank` in front. A skipped item counts as done.

| Item | Done when |
|---|---|
| goal | a goal that isn't archived |
| income | salary or mixed: a typed monthly income, or the logged paycheck that `IncomeEstimate.loggedPaycheck` reads (a Salary entry `BudgetSnapshot.isPaycheck` counts, not dated ahead; Ignacy's call, 2026-11-17, and 2026-12-17). Freelance, business, or no type with an irregular cadence: also any logged income. The setup's money on hand (`isStartingBalance`) is not income, as in `IncomeEstimate` |
| bills / subscriptions | an active bill whose kind isn't / is `.subscription` (Home passes its active bills; a paused one doesn't count) |
| savings / debts | a non-archived `NetWorthItem` that isn't / is a debt |
| firstExpense | an expense that isn't a bill payment |
| reminders | notifications are authorized or provisional |

Bills, subscriptions, savings, debts and reminders can be skipped. `checklistSkippedRaw` holds the raw values separated by spaces;
`skipping(_:in:)` appends and keeps every other token, so a value from a later build (the deferred Step 19's `bank`) survives, and `skippedItems(in:)`
ignores tokens that aren't a skippable item. Data wins over a skip: an item with data is done, not skipped.

`DashboardView` owns the state and the actions, because the card disappears with its last row and a sheet attached to it would go too:
goal opens `GoalEditorView`, income opens Profile on its root (`router.showProfileRoot()`, which closes Settings, Achievements or Income history if one was left pushed), bills and subscriptions open `QuickBillsSheet(scope:)`, savings and debts open
`NetWorthItemEditor(kind: .savings / .loan)`, firstExpense calls `router.presentNewEntry(.expense)`, and reminders ask for authorization,
then reschedule (after a refusal they open the app's notification settings instead, since iOS asks only once). Authorization is read in
`.task` and again on `scenePhase == .active`; until the first read it counts as granted, so the card doesn't flash a step that isn't open.
At rest the card is one line: the ring, "Finish setting up · N of M" and "Next: …", which a tap opens; its "…" menu has "Show all steps",
the next step's skip and "Hide". "Show all steps" lists every open row ("Show less" folds it back); a row's context menu and VoiceOver action
skip it ("I don't have any", or "Not now" for reminders); "Hide" sets `isChecklistHidden` and toasts where to find it. Profile (`PlanView`) shows a
"Setup checklist" row only while the checklist is hidden; it clears the flag, saves, and selects Home.

`QuickBillsSheet` started as a copy of onboarding's chip picker (`QuickBillChip`, `QuickBillCard`, `QuickBillsTotal`, a Rent chip in the bills
scope), which Step 15 then deleted from onboarding (it asks for no bills); it is now the only bill picker. Saving goes through `QuickBillWriter.insert`, which only inserts
(it never edits or deletes a stored bill): it drops a blank custom bill and a preset an active bill already has, uses the plan's currency,
and files each bill under its seeded category. A bill with no amount is saved as "Varies". The sheet then reschedules reminders.

#### Achievements

Step 13b, `Support/AchievementCatalog.swift` and `Support/AchievementEngine.swift` (pure, app only, no strings; titles and meanings
are `AchievementText`, below). `AchievementCatalog.all` lists the 49 `AchievementDefinition`s of Appendix C
in table order: `key` (the string stored in `Achievement.key`, so never renamed), `family` (the gallery category; its raw value is the key
prefix), `threshold` and `unit` (months, days, goals, kinds, percent, or money in major units before `GoalPresets.multiplier`; both nil for a
milestone). `AchievementCatalog.Key` names the milestones the engine matches on.

`AchievementStats.make(plan:expenses:incomes:checkIns:bills:goals:items:snapshots:banks:brokers:notificationsAuthorized:today:calendar:)`
reads the store once into plain fields; `AchievementEngine.qualifying(_:)` reads only those fields and returns the keys that hold now
(`progress(for:in:)` / `progress(forKey:in:)` give a locked badge its `current` of `target`). Callers drop deleted models first, as Home
does, and pass all bills, goals and items. `notificationsAuthorized` is used only by `start.setupDone` (the checklist's reminders item).
The unlocker (13c) subtracts the keys already stored: keeping a badge forever is a row that is never deleted, not engine logic.

How each rule is read where Appendix C leaves room:
- **Reused sources:** `Streak.longest` (streak.*), `SpendingEstimate` and `NetWorthMath.totals` (safetyNet.*), `IncomeEstimate`'s type
  switch (belowMeans, saver.rate20), `GoalProgress.status` (goal.halfway, debt.half), `GoalPresets.multiplier` (netWorth.*),
  `SetupChecklist.evaluate` (start.netWorth is `done.contains(.savings) && isResolved(.debts)`; start.setupDone is `isComplete`).
- **Safety net:** `liquid >= monthlyTotal * N`, compared by multiplying, never by dividing. No badge below `.medium` confidence or
  with a zero monthly total. The stats still carry `coverageMonths` for progress (rounded down to a tenth, so 2.96 reads 2.9).
- **Complete months:** the months before the one `today` is in, in the passed calendar. A run of N months ends at the latest complete month
  and counts back (at most 12); a month that fails ends it. A month is observed only if it starts on or after the day of the first logged
  expense or counted income, so a salary plan on day one doesn't beat the zero spending of every empty month.
- **belowMeans:** the month has some spending (no data, no badge) and income is strictly above it. Spending is `countsAsSpending` and not a
  savings move, bill payments included (`SpendingEstimate` leaves them out only because it adds bills separately). Income per month follows
  `IncomeEstimate`: salary, or no type on a monthly cadence, is the typed figure; mixed is typed plus that month's non-salary entries;
  freelance, business, or no type on an irregular cadence is that month's logged entries only (the setup's money on hand never counts).
  The plan keeps no history, so a typed income is today's figure for every month.
- **Savings moved (saver.*):** `AchievementStats.isSavingsMove`: not a bill payment, and `!countsAsSpending` (the definition `BudgetSnapshot` and
  `GoalProgress.monthlyPace` use), or a `goalID` contribution, or a category whose `seedKey` is `savingsTransfer` (matched by key,
  never by name, and even if moved to another bucket). Spending and savings are split once, so no row is in both. saver.rate20 is any one
  observed complete month with `moved * 100 >= income * 20` and income above 0, not a run.
- **bills.onTime.N:** read as a run of N months like the others (the appendix table doesn't say "consecutive"). Active bills only; a due
  date counts if it is on or after the bill's `createdAt`; it needs a payment linked by `paidBillID` and `paidDueDayKey`, made before the
  start of due + 2 days. A due date paid before payments were linked has no date and is not on time. A month with no due dates ends the run.
- **Goals:** goal.halfway is the main goal (`GoalProgress.mainGoal` over the live goals sorted by `sortIndex`), `current * 100 >= target * 50`
  on Decimals (`GoalStatus.fraction` is a Double), true for a completed one, and false for a safety net whose target rests on a guess.
  goal.reached.N counts `completedAt`, archived goals included. debt.half is any debt-free goal, finished or live.
- **Debt:** a debt "had a balance" if its anchored value is above 0 or an expense points at it; it is gone at a current value of 0 (archived
  debts count, since paying off then archiving is how an account is closed). debt.free is at least one such debt and nothing owed on any
  debt, archived ones included (hiding a loan doesn't clear it); a debt that was only deleted proves nothing.
- **Net worth:** the net in minor units against `base * GoalPresets.multiplier` through `Money.minorUnits`. aboveZero needs a snapshot with
  assets below debts and a net of 0 or more now.
- **First steps:** firstEntry is an expense that isn't a bill payment, or an income that isn't the setup's money on hand; start.goal counts
  an archived goal; firstSave is any savings move (above).
- **Investing and connections:** invest.first is a live item that is priced or of kind investment or retirement; invest.three is three
  distinct kinds of live own items (cash and savings count). connect.bank is any `BankConnection` row and connect.broker any `BrokerConnection` row, whatever its status
  (`BrokerStatus.needsAttention` still counts: the key was connected once).

**Unlocking (13c).** `Support/AchievementUnlocker.swift` is app only (not in the widget's file list). `AchievementUnlocker.load(context:
notificationsAuthorized:today:calendar:)` is the one read of the store for achievements: it fetches the plan, expenses, incomes, check-ins,
every bill, goal and item, the snapshots and the connections, drops `isDeleted` / detached models as Home does, and returns the
`AchievementStats` plus the streak's day keys. The gallery uses the same loader, so a badge's progress cannot disagree with its unlocking.
`unlockNew(context:notificationsAuthorized:now:calendar:)` subtracts the stored `Achievement.key`s from `AchievementEngine.qualifying`,
inserts a row (`unlockedAt = now`) for each new key and returns those keys in catalog order. It **saves only when it inserted something**: it
runs from the `ModelContext.didSave` loop, and a save with nothing new would post `didSave` again. Rows are never removed when the numbers
fall back, a duplicate stored row is harmless, and a stored key the catalog doesn't know is ignored (the gallery counts only catalog keys).
It returns `[]` and does nothing while the plan is missing or `hasCompletedOnboarding` is false, so no toast fires under the onboarding
cover; badges earned meanwhile unlock on the first save after.

`AppLaunch.scheduleAchievementCheck()` (`Budget_by_S2GApp.swift`) is called on `.active` and for every `didSave`: it cancels the pending
`Task`, sleeps 1 s, awaits `ReminderScheduler.isAuthorized()` (for `start.setupDone`), re-checks cancellation, runs `unlockNew` on the main
context and hands the keys to `AchievementToast.show` (`Support/AchievementToast.swift`, testable with a `ToastCenter` and an `AppRouter`), which holds the toast behind any toast with an action (`presentWhenFree`).
One key toasts "Achievement unlocked: <title>", several "You unlocked N achievements"; both with `trophy.fill`, `Haptics.success()` and a
"See" action that holds the router only. See calls `AppRouter.showAchievements()`: with Profile already selected and Settings closed it sets
`isShowingAchievements` straight away; otherwise it closes Settings, selects Profile and sets `pendingAchievements`, which Profile's
`onAppear` turns into the push through `openPendingAchievements()`. That avoids the race `RootView.openTabFromLaunchArguments` waits out
(a tab's stack isn't built until first shown, so a flag set in the same pass can beat the destination's registration). Delete all data
clears both flags.

**Screens (13c).** Profile starts with an "Achievements" section: one row, "N of 49 unlocked" and the current streak (read from the same
queries as Home), a single VoiceOver element, that sets `router.isShowingAchievements`. Profile's stack pushes `AchievementsView`
(`Features/Achievements/`) through `.navigationDestination(isPresented:)` beside Settings. The gallery keeps `AchievementUnlocker.Loaded`
in `@State`, loaded in `.task` and again on every `didSave`; what is *unlocked* comes only from the stored rows (first `unlockedAt` per key),
progress only from the loader. A summary card at the top (count, current and longest streak) opens `StreakSheet`. Below it come the families in
`AchievementDefinition.Family` order, each a section header and an adaptive grid of `AchievementBadge`s (one column at accessibility sizes).
An unlocked badge shows its date with a checkmark; a locked one is dimmed and shows a lock with `AchievementText.progress`
("2.1 / 3 months", "12 / 30 days", "3,000 zł / 10,000 zł", "20% / 50%"; numbers use the locale), or just "Locked" for a milestone with
nothing to count. Each badge is one VoiceOver element that starts with "Locked" or "Unlocked".

`Features/Achievements/AchievementText.swift` holds every title, meaning and family name (no strings in `Models/` or the catalog) and the
symbols per family. Fixed titles and meanings are dictionaries of `LocalizedStringResource`s keyed by achievement key; streak, month-run
and net-worth titles are built from the threshold (`"%lld-day streak"`, `"Net worth %@"` with the target through `targetMinorUnits` and
`currencyText`). The wording is noun phrases, the present tense or the imperative, never a gendered past tense. Plural keys carry all four
CLDR forms in pl, ru and uk, and "N of M unlocked" and the progress strings use a substitution whose plural follows the second number.
`AchievementTextTests` walks `AchievementCatalog.all` (a key is a plain string, so no `switch` can force a title), resolves the new keys in
the pl, ru and uk bundles and pins the plural forms.

### Insights

Step 24 of `docs/plan-goals-first.md`: one card on Home, all of them on the Plan tab. `Support/Insights.swift` is pure and
app-only (the widget shows none, so it is not in the widget's file list): `enum Insight` carries numbers, dates and ids,
`Insights.all(...)` returns every insight that applies and `Insights.top(...)` the first. `today` and the calendar are
passed in. The callers pass the **whole** history, never a windowed fetch: the category insight needs three earlier months
and the goal replay every contribution, and a short fetch would hide them silently. Home's `recentExpenses` is already an
unbounded `@Query`, and its only addition is `NetWorthSnapshot` (`CheckInDay` was there for the streak).

- **Order**, most pressing first: category above average, streak at risk, goal date moved, savings rate, subscriptions.
  Subscriptions are last because nearly everyone has one, and earlier it would hold Home's single card for good.
- **Category above average.** Calendar months, over the same number of days: the 1st to today against the 1st to the same
  day (or the month's end) in each of the three months before. Pay periods would follow the money better, but only the
  current one can be rebuilt (`BudgetSnapshot.cycle`). Fires at 25% above the average and at least 50 (major units) more;
  needs three whole months of history; a category with no earlier spending has no average and is skipped. Counts
  `countsAsSpending` without bill payments, money put toward a goal, an asset or a debt. The category with the largest
  excess wins; ties fall back to name and id.
- **Subscriptions.** The active subscription bills' monthly share (`RecurringBill.monthlyShare`, a yearly 120 is 10),
  rounded once. A "Varies" bill is left out and never counted as 0.
- **Savings rate.** Money moved to savings plus income sent straight to Savings, over the income logged in the last
  finished pay period (the cycle before `BudgetSnapshot.cycle`, ending at the current one's start). Only logged income, never
  the plan's typed one; a paycheck logged up to `earlyPaycheckDays` before payday pays for the period that starts on payday,
  as in `BudgetSnapshot.make`. Nothing while that period has no income, or when the plan expects a paycheck (monthly or
  biweekly with a typed income) and that period logged none: side income alone made a goal contribution read as 92%. Can pass 100%.
- **Goal date moved.** The main goal's projected date now against the same projection as it stood 30 days ago, replayed
  from what is stored. By kind: save for something replays from the contributions up to that day; net worth and debt-free
  use the `NetWorthSnapshot` of that day, or the latest up to 7 days earlier (snapshots exist only for days the app was
  opened), and give no insight without one; safety net never fires (its liquid money isn't in a snapshot, and a manual
  item's value history is lost on each re-anchor). Compared in fractional months (remaining over pace), not the rounded-up
  `monthsToReach`, so a goal on track can't jump on rounding; fires from a 45-day shift (more than the 30-day look-back, so a plain stall or an on-track goal before its monthly contribution shows nothing) and shows whole months, at least 1 (45 days reads 1, 59 reads 2).
  Nothing beyond 600 months, as the hero.
- **Streak at risk.** A run of at least 2 days up to yesterday and nothing logged today.

`Features/Insights/InsightCard.swift` words and draws one insight: `InsightText.make` returns the symbol, title and line
(so a test can pin every case), and `InsightCard` shows them in a `RoundIcon` and `cardSurface()`. It has no button, no
dismissal and no navigation. A seeded category's name comes from `SpendingCategory.displayName` (so it follows the
phone's language), a custom one from the payload; the goal's direction is in the words ("moved closer" / "moved further
away"). Plural keys (subscriptions, months, the streak's days) carry all four CLDR forms in pl, ru and uk, and the ru and
uk wording avoids a gendered past tense. `DashboardView` shows `Insights.top` below the smart-split card, and
`PlanTabView` an `InsightsSection` (`Features/PlanTab/`) with all of them under an "Insights" heading, drawn only when
there is one.

**Wording (Step 25).** On an iPhone with Apple Intelligence the card's one line may be said differently; everywhere
else the card is the Step 24 template, byte for byte, with the same layout. `InsightWording`
(`Features/Insights/InsightWording.swift`) takes the finished `InsightText` and returns it or the same card with
another line, so it never sees an `Insight` and cannot calculate. `TemplateInsightWording` returns the template.
`ModelInsightWording` is the model path with the model as two closures (`isAvailable`, `generate`), which is what the
tests stub; `ModelInsightWording.appleIntelligence` (`AppleIntelligenceInsightWording.swift`, the only file that
imports `FoundationModels`) fills them in and is the environment's default (`\.insightWording`).

- **When the template shows:** the model's `availability` isn't `.available`; it doesn't support the language the
  template is written in (`Bundle.main.preferredLocalizations.first`, not `Locale.current`: a phone in German shows the
  English strings); the generation throws; or `InsightWordingGuard` refuses the answer. Today that is every simulator and
  all of pl, ru and uk.
- **The guard.** The answer must hold exactly the template line's runs of digits, in the same order and each with its
  percent sign (none changed, added, dropped or swapped), and
  every string in `InsightText.facts` (the formatted amount, the goal's month and year) letter for letter, be one line of
  at most 160 characters, and carry no emoji, `*` or `#`. Spaces are compared loosely and each fact is then put back as
  the app formatted it, so an amount keeps its non-breaking spaces. The guard can't see a reversed meaning, a changed
  unit ("6-day" as "6-week") or a number spelled out, so the title, which says the direction, is never reworded and the
  instructions ask for the rest.
- **The card** draws the template at once and swaps the line when the wording arrives (`.task(id:)` on the template; the
  result is kept with the template it came from, so new numbers never show under old words). One wording per line is
  remembered for the life of the process, a refused answer included, and a card that asks while another's request is
  still out joins it; a thrown error is not remembered, so the next appearance asks again.
- The model runs on the phone and nothing is sent anywhere, so this is not network code. It has only been run as a stub
  (`InsightWordingTests`); the real model needs a supported iPhone (Step 28a).

### The spending estimate is computed in one place

`SpendingEstimate.make` (`Support/SpendingEstimate.swift`, pure: no SwiftUI, no strings) learns what the user really
spends per month, split into needs and wants. Nothing else averages spending. It is not part of safe-to-spend. The goals
math reads it: `GoalProgress` takes `monthlyTotal` and `confidence` for a safety net, and `SmartSplit` takes
`monthlyNeeds` and `confidence` (see "Goals, net worth and connections").

- **Window.** The last 90 days, never including today. `daysOfData` runs from the earliest expense of any kind (savings
  transfers included, since they show how long the person has been logging) or the 90-day floor, whichever is later,
  to the start of today. A future-dated first expense gives 0. `SpendingEstimate.window` computes this, and
`GoalProgress.monthlyPace` reuses it so "30 days of history" means the same everywhere.
- **Everyday spending** is every expense that `BudgetSnapshot.countsAsSpending` and isn't a bill payment, filed with
  `BudgetSnapshot.bucket(of:)` (so uncategorized is Wants), as `sum * daysPerMonth / daysOfData` with
  `daysPerMonth` 30.4375. It stays 0 under 7 days of data, where one expensive weekend would swing the average.
- **Bills** come from the active ones only, through `RecurringBill.monthlyShare` (amount over `monthsBetween`; 0 for
  "Varies"). A paid bill is already inside its bill, so its expense is skipped above and never counted twice. A
  "Varies" bill uses the average of its payments (`Expense.paidBillID`) in the last 365 days over its cadence, and with
  none it adds 0. A bill filed under Savings is money moved, not spent, so it is
  left out of both. `SubscriptionRadar.monthlyCost` sums the same `monthlyShare`.
- **Confidence** (`none`, `low`, `medium`, `high`): `none` under 7 days with no active bills, then `low` under 30 days,
  `medium` under 60, `high` after.

### Bills and reminders

Paying a bill, from Bills or from a reminder's "Mark as paid" action, goes through `BillPayment.markPaid`. It logs
an ordinary `Expense` and records which due date it covered. Nothing else turns a bill into spending, so a skipped
bill never shows as spent. A bill repeats monthly, every 2, 3 or 6 months, or yearly (`BillCadence`, stored by raw
value; an unknown value reads as monthly), and monthly totals count each bill's monthly share. A new bill starts as
kind Other, filed under Utilities (a need), so a bill typed without a preset doesn't come out of the daily number.
Changing its type moves the category to the new type's default until the category is picked by hand; an existing
bill's category is never moved. `BillsView(scope:)` is one screen with two scopes, opened from the Spending hub: `.bills`
lists the fixed bills and `.subscriptions` the subscriptions under the subscription radar. The scope filters only what is
listed (the due-soon rows and the "Due before payday" total); the radar still gets every active bill, because its "All fixed
costs" and "Not counted" lines read all of them, and it shows only in `.subscriptions`. "Add bill" there opens
`BillEditorView(initialKind: .subscription)`, applied in `load()` before the default category and the unsaved-changes
baseline, so Cancel doesn't ask "Discard changes?".

Bills pays a bill in one tap with no confirmation, so a mistaken tap needs a way out (F4). `BillPayment.pay` is
`markPaid` for a named due date and returns a `Receipt`; `BillPayment.undo` deletes that expense and reopens the due
date it covered, and still reopens it when the expense was deleted in the meantime. Both save at once and reschedule
reminders. Deleting a bill payment anywhere else (the Expenses swipe and long-press, the editor's Delete expense) goes
through `BillPayment.delete`, which reopens the due date too, or the bill would count neither as spent nor as reserved
(CR9). `markPaid` links the expense to its bill and due date (`Expense.paidBillID`, `paidDueDayKey`) and, for a loan bill
that pays off a debt (`RecurringBill.linkedDebtID`), to that debt (`Expense.netWorthItemID`), so the payment lowers the
debt and deleting or undoing it puts the debt back (see "Net worth: the screens"); a payment
without the link (logged before it existed) falls back to the one bill with its name and reopens its paid day nearest
the expense's date, within `fallbackDays` (45) and not held by a linked payment, and to nothing when no bill or several
match. `BillsView` puts up a toast ("Zapłacono: <name>" with a "Cofnij" pill, see "The shared toast" below) for
about 8 seconds after a payment, including one made through the "Varies" amount sheet. A newer payment replaces it,
which makes the earlier one final, and leaving the screen dismisses it (its own toast only). Only a bill's earliest unpaid
due date is payable (`UpcomingBill.isPayable`, F9): paying a later copy first left the earlier one due while the bill
looked handled, so later copies get no checkmark or swipe. Home and the widget have no pay control and are unchanged.

Every unpaid occurrence stays due (D11, CR21): `BillSchedule.outstandingDue` is a bill's oldest due date that is neither
paid nor skipped, and `BudgetSnapshot.upcomingBills` lists every open one from there, so a missed September rent stays in
"Waiting to be paid" and in the reservation (`unpaidBillsBeforePayday`) after October's due date passes, and safe-to-spend
doesn't rise with nothing paid. Two bounds: never a due date before the bill's `createdAt` day, and never more than
`BillSchedule.overdueLookBack` (12) due dates before the next one, which also caps the work; the walk is by occurrence
index and stops at the first open date (CR28), with the paid and skipped days parsed once per bill (`DueDayStatus`), and
`make` builds the unpaid list once for the total and both buckets. An overdue row (any copy, not only the payable one) has
**Skip** on a trailing swipe and in its long-press menu: `BillPayment.skip` closes that due date without logging anything,
so it stops being due, reserved and reminded and never counts as spent. Only a date already past can be skipped, and only
on an active bill and its schedule. It is stored apart from the payments, in `RecurringBill.skippedDueDaysRaw` (day keys
like `paidDueDaysRaw`, default empty), because the paid days are what "Already paid", the backup's paid days and an old
unlinked payment's reopen-on-delete read, and none may take a skip for a payment; `isPaid` stays "paid", `isClosed` is
paid or skipped, and `clearPayments` forgets both. Skip has the same Undo toast as a payment ("Pominięto: <name>",
`BillPayment.undo(_: Skip)`), tracked in the same state, so the one-second double-tap guard and leaving the screen apply.
A skipped due date has no linked payment, so the "Bills on time" achievement counts it as not on time.

The bill editor's "Next due date" field shows the first occurrence from today that is neither paid nor skipped
(`BillEditorView.shownDueDate`), not the oldest unpaid one, and Save
re-anchors the bill (`clearPayments`, `createdAt = .now`) only when that date or the cadence was changed: a field showing
a months-old overdue date invited a "correction" that dropped every overdue month from the reservation. Resuming a
paused bill sets `createdAt` to now, so the months it was paused don't come back as overdue.

`markPaid` refuses, logging nothing, a due date that is already paid or skipped, a paused bill (`isActive` false), and a
date that isn't on the bill's schedule (CR26): a reminder delivered before the bill was moved names an old date, and paying
it left the new one due, so the rent was logged twice. The comparison is by day (`BillSchedule.isDue(on:)`).

Bill rows also have a long-press menu: Edit, Mark as paid (only on the payable copy, through the same `markPaid`, so a
"Varies" bill still asks for its amount) and Delete, which asks "Delete this bill?" first, as the swipe and the editor do. The rule is `isPayable`
(the bill's earliest open due date) for the check button, the swipe, and the menu alike. Rows in the bottom list pass that
same occurrence (`BudgetSnapshot.billsDueSoon([bill]).first`), so a bill's menu and its upcoming row agree. A later copy
behind an open earlier one has no Mark as paid (F9).

A "Varies" bill's bottom-list row shows what was paid for its current period (`BillPeriodPayment.amount`): the period starts at
the latest due date on or before today, and a `BillPayment` logged for that due day gives the amount. Once the next due date
arrives it reads "Varies" again. Upcoming rows list only open occurrences, so they keep "Varies". A payment plays
`Haptics.success()` and Undo plays `Haptics.undo()`, as does saving from the Add tab (success for both an expense and an income) or an expense in the editor. They are fired from the
action rather than `.sensoryFeedback`, because a sheet that dismisses in the same transaction can swallow a modifier tied
to itself (the keypad's key tick is a `.sensoryFeedback`, on a screen that stays); the simulator has no haptic engine, so they need a device check.

Presets come from `Models/BillCatalog.swift` (the bill editor's menu and the quick bills sheet's chips). `.poland` presets
(SkyShowtime, Allegro Smart!, akademik, stancja, media share, Play/Orange/Plus/T-Mobile, raty 0%, …) show only for a
PLN budget. A price prefills the amount only in PLN, and only where there's one fixed list price (cited in a comment);
city-, tariff- or landlord-dependent costs have none, so they save as "Varies" unless the user types one. Every
subscription has a `Topic` (video, music and audiobooks, AI tools, …), and the bill editor shows them as one submenu per
topic (`subscriptionsByTopic`); the topic titles live in `BillEditorView`, not the catalog the widget compiles. Fixed
costs stay one flat section, and the quick bills sheet's chips ignore topics.

Brand presets (the 25 subscriptions and the four carriers) have a colour and a 1–3 letter monogram in
`Models/BrandMark.swift`, drawn by `RoundIcon(brand:)` instead of the SF Symbol: no logos, the Bobby/Subby pattern. The
text is black or white, whichever contrasts more (always at least 4.5:1, pinned by `BrandMarkTests`). `forBill` finds the
mark by preset key, or by the folded name for a custom bill typed "Netflix"; the bill editor's preset menu label uses the
key only, because it reads "Choose a preset" while no preset is picked. The file is in the widget's membership list because
`Theme.swift` uses it.

A bill saved without an amount is "Varies" (`hasVaryingAmount`, decision D4). It reserves nothing, stays out of the
Bills totals (which say how many were left out), and `markPaid` never logs it as 0,00: Bills asks for the amount in a
sheet and passes it in. Its reminder has no "Mark as paid" action, since there's nowhere to type the amount, and the
handler refuses one anyway (a bill switched to Varies after scheduling) and opens the bill's screen instead (Subscriptions
for a subscription, read from the store at tap time, otherwise Bills). It does the same for a bill that is gone or paused
and for a due date no longer on the schedule (CR26). Otherwise "Mark as paid" pays the bill's oldest open due date, as the
Bills tab does (D12, CR22): with September's rent open, the October reminder pays September and October stays due and
reserved. It never pays past the reminder's own date: when that date was paid or skipped in the app since and nothing
older is open, it logs nothing.

A tapped bill reminder opens Spending › Bills, or Spending › Subscriptions when `PlannedReminder.opensSubscriptions` is
set: true when every bill in the reminder is a subscription. It travels in the request's `userInfo`
(`opensSubscriptionsKey`), because a grouped or "Varies" reminder has no `billID` to look the kind up from.

`ReminderPlanner` decides what to send over the next 30 days as plain `PlannedReminder` values, which are
unit-tested without the notification center. `ReminderScheduler` turns them into local notifications. Notification
fatigue is the main constraint for this audience, so bills due within 3 days of each other share one notification
(decision D5: a group starts at the earliest bill not yet grouped, takes every bill due up to 3 days after it, and
fires at the earliest of their own reminder times). A bill a delivered reminder named is not reminded again, and the
scheduler knows which those are from a record of sent reminders (`Support/ReminderLedger.swift`): each reschedule saves the bill
reminders it planned (`PlannedReminder.occurrences`, a bill id and a due-day key each, never a name or an amount, and only the
requests the notification centre accepted); the next one, inside the same queue, first moves those whose time has passed into the
record's `named` set and drops the rest, which it plans again. `ReminderPlanner.billReminders` takes that set and the record's start
as plain values and skips exactly those occurrences; everything else whose own time is ahead is planned, regrouped among the rest.
So turning a reminder back on, paying a bill of a sent group, or adding a bill after its group went out each leave the other bills'
reminders right. The record lives in `UserDefaults` (`pocket.reminderRecord`), not SwiftData, so the schema is unchanged and it never
syncs. It starts on the first reschedule after the update, even without permission; while notifications aren't allowed nothing
counts as sent and whatever was planned is dropped, since permission may have been taken away after it was saved (a reminder that
did go out just before then can come again). If notifications are switched off and on again in iOS Settings with no reschedule in
between, a group whose time came while they were off still counts as sent, and its members whose own times were ahead are not
reminded (the guess did the same). Occurrences due more than 40 days ago are pruned, and Delete all data empties it.
For reminder times before the record began, the planner still guesses as it did before: it groups before dropping past times, a group
counts as sent at the earliest past reminder time of an unpaid member that existed by then, and it groups twice (the unpaid bills
alone, and with this window's paid occurrences in place) and skips a bill only when both say it was named. Gaps left: the guess's own gaps remain for groups
that went out before the record began; and moving a due date or raising a lead time so that a bill's
own time is already past drops it, even when it would have joined a group still ahead, as it always has. Nothing is sent except bills, payday and an irregular earner's income days. MVP-1 cut the weekly
recap and the seasonal nudges; `AllocationPlan.areSeasonalNudgesEnabled` and `seasonalNudgeLogRaw` stay as unused stored
properties so the schema doesn't change, and nothing in Settings reads them. No title or body contains an amount,
because notifications show on the lock screen (R4). Every widget amount is `.privacySensitive()` for the same reason,
home-screen size included, because StandBy shows it on a locked phone (D10); iOS redacts it only while locked. Each
reschedule removes all our pending requests (`bill-…`, `payday-…`, `income-…`) and adds them again; `removeAllPending` also clears
`seasonal-…` and `recap`, which an earlier build scheduled (the recap repeated weekly), so an upgrade doesn't keep them.
Every reminder is a one-shot request, because a repeating trigger can't express "the 31st, or the last day of shorter
months", and it would keep firing for a bill that's already paid. Because reminders only reach 30 days ahead, the
app reschedules whenever it becomes active and after bill, plan and income edits. `NotificationHandler` (in
`ReminderScheduler.swift`) handles taps and the "Mark as paid" action. The app holds it strongly because the
notification center keeps only a weak reference to its delegate. "Mark as paid" requires an unlock
(`.authenticationRequired`), and the store keeps the default `completeUntilFirstUserAuthentication` protection so the
widget can read it while the phone is locked (D1).

Settings → General → Notifications (`Features/Settings/NotificationSettingsView.swift`) lets people turn kinds of reminder
off rather than all of Pocket's notifications in iOS. The switches are stored on the plan, so Delete all data turns them
back on: `areBillRemindersEnabled` (every bill that isn't a subscription), `subscriptionRemindersRaw`
(`SubscriptionReminders`: All, the default, Yearly only or Off; an unknown value reads as All) and
`arePaydayRemindersEnabled`. Each bill also has its own "Remind me" toggle in the editor (`RecurringBill.isReminderEnabled`;
the 0–7 day stepper, now labelled "When", shows only while it's on). `ReminderPlanner.remindedBills` applies all of
these before the D5 grouping, so a silenced bill neither gets a reminder nor turns up in another bill's; the scheduler
passes the plan's values in as plain arguments so the planner stays testable. An irregular earner gets the expected-day
reminder plus a follow-up three days later at 09:00 ("Did the money come in?", `payday-followup-…`, so `removeAllPending`
clears it), and both are dropped once an income that counts for the budget (`BudgetSnapshot.countsAsIncome`) is logged
on or after the expected day; logging, editing and deleting income all reschedule. An irregular earner with a usual income
day (`usualIncomeDay` 1–31) also gets the pair `income-before-<dayKey>` at 18:00 the day before ("Income day tomorrow") and
`income-after-<dayKey>` at 10:00 the day after ("Did your income come in?"), planned by `ReminderPlanner.incomeDayReminders`. The key
is the income day, clamped to the month's last day (31 is the 28th in February 2027), and the day before and after are built with day
arithmetic, so the eve of the 1st is in the previous month. The after reminder is dropped when a counted income was logged on or
after the day before. Both obey `arePaydayRemindersEnabled` and their own switch (`remindsDayBeforeIncome`,
`remindsDayAfterIncome`), and nothing is planned for a plan that isn't irregular or has no usual day. A `nextExpectedIncomeDate` within a
day of an occurrence (past ones too) is replaced by the pair: its `payday-…` reminder and the follow-up are dropped, so a day never gets
two pings; with both switches off nothing replaces it. A tap on an `income-…` reminder calls `presentNewEntry(.income)`
(`NotificationHandler.route`). Settings → Notifications shows the two switches under the income reminders for an irregular earner,
dimmed until a usual day is set. The screen shows a card while iOS
hasn't been asked ("Turn on reminders" asks, then reschedules) or has been refused ("Turn on in Settings" opens
`openNotificationSettingsURLString`), and refreshes it when the app becomes active. Every change saves and reschedules.

### The shared toast, and no double actions

`Support/UndoToast.swift` holds `ToastCenter` (`@Observable`, owned by `AppLaunch` next to the router and injected at the
root, read with `@Environment(ToastCenter.self)`) and `ToastHost`, the banner, which `RootView` hangs on each tab's content through `.toastHost()` (an overlay inside the safe area; the Add tab hangs its own, see below). It drops in under the status bar on a flat `pocketToast` fill with a soft shadow, not glass (`bannerSurface()` in `Theme.swift`), like an iOS notification, floats over the content without moving it, and a flick toward its edge dismisses it (see "Four more motions"). **The Add tab's save toasts sit low** (`Toast.nearThumb`, set only by the expense, income and contribution "Undo" in `AddEntryView`): their bottom edge is 8 pt above the pinned keypad tray, over the category chips and never over a key or Record. `AddEntryView` puts `toastHost(isActive:allowsLow:)` on its scrolling area, inside the bottom `safeAreaInset`, so the tray is drawn over the card and it slides out from behind it (a fade under Reduce Motion); there a flick down dismisses, a pull up rubber-bands and the button is at least 88 x 40 pt. It is low only while Add is the selected tab, the amount is zero, the note isn't focused, the text size isn't an accessibility size and VoiceOver is off; otherwise the same toast is at the top, and moving between the two keeps the card (so its 8 s clock and announcement don't restart) and jumps without an animation (`ToastPlacement`, a `Layout`). Every other toast, and every other tab, uses the top. A save clears the amount and shows its toast in one change (`finish(showingToast:)`), so the card doesn't start at the top and jump. It used to be a bottom safe-area inset above the tab bar, which read as part of the screen rather than as a notification. Only the selected tab is on screen, so there is still one banner. An inset on the `TabView` itself drew the floating tab bar over the card (iOS 27 simulator), and `tabViewBottomAccessory` was dropped: iOS 26.1 only, a glass capsule of fixed height, and no exit transition. There is
one toast at a time with an optional action ("Paid Rent · Undo"), about 8 seconds. `show`
replaces the current toast, so the older one's action is gone, and returns the new id. `dismiss(id)` clears only that id,
so a late 8 s timer or a screen that is closing can't remove a newer toast. `perform` runs the action once and clears it,
so a second tap on a fading Undo does nothing. The message is a localized `String` (`String(localized:)`, drawn with
`Text(verbatim:)`). An action must not capture a view, because the toast outlives the view struct: capture the
`ModelContext` and plain values, as Bills' undo does. The VoiceOver announcement (high priority), the timer that waits
while VoiceOver focus is on the toast and Reduce Motion are the old Bills banner's, moved over. The host hangs on the
tabs, so a sheet or the onboarding cover covers it: screens inside one don't show toasts. Any preview of a view that reads
the center needs `.environment(ToastCenter())`.

A fast second tap must not repeat an action (Z1). `SaveLatch` (`Support/SaveLatch.swift`) is a one-shot claim kept in
`@State`: the new-bill branch of `BillEditorView.save`, `ExpenseEditorView.save` (a second tap would learn the same
keyword rule twice), `AddEntryView`'s three saves (after the amount guard) and `OnboardingView.finish` claim it before writing and return early on the second tap, with no `.disabled`, so the button
doesn't flash grey while the sheet slides away. Editing a bill is idempotent and has no latch. PlanView's "Create a plan" guards with a `fetchCount` of plans instead of
a latch, because that tab outlives its save and Delete all data brings the button back. The edit sheets (expense, income,
bill) can't be swiped away while they hold unsaved edits, and their Cancel asks "Discard changes?" first
(`discardChangesConfirmation` in `Support/DiscardChanges.swift`, an alert: on iOS 26 a confirmation dialog opened as a
popover and dropped "Keep editing"; SwiftUI has no "attempted to dismiss" callback, so the
swipe is off while dirty). Each sheet compares its fields with a `Draft` snapshot taken in `onAppear`, so a form's own
appear-time fill isn't an edit, and never reads the model itself, which may be deleted while the sheet slides away. Paying an already-paid due date shows "Already paid"
(an info toast, no action), decided with `BillPayment.isPaid`, because a nil from `markPaid` can also mean "no amount to
log". The one exception is a double tap on the check of the bill whose Undo toast is still up: that shows nothing (and a second tap within 1 s of the payment returns before paying, because the row has already re-rendered with the bill's next due date), since
replacing the toast would end the 8 s window to take the payment back, and the Undo toast already says "Paid …". The
reminder action "Mark as paid" has no screen to show a toast on and stays silent.

### Categorization is rule-based, not ML

`Intelligence/KeywordCategorySuggester.swift` matches an expense note against stored `CategoryRule` keywords by
substring — no model inference, no network. Keywords are stored **already folded** (lowercased,
diacritic-insensitive) by `CategoryRule.init` via `CategoryRule.fold`, so callers must fold input before
comparing. A keyword under three characters must be the whole note. Longest keyword wins; ties go to the newest rule. A note no rule matches takes the live category it was
most often filed under, counting every past expense with the same folded note except goal and net-worth contributions,
ties going to the latest filing (the Add tab, the editor, `EntrySaver` and the Apple Pay logger all pass that history).
Archived categories are never suggested, and a correction is still learned as a rule, since rules outvote older filings.

`ExpenseFormSections` (in `ExpenseEditorView`) closes the loop: it suggests a category as the note changes. It stops
suggesting once the user picks one by hand (`didChooseCategoryManually`). The Add tab suggests by ringing the category
the note matches (a note typed under Income suggests one after a switch to Expense); with nothing tapped, Record files the
expense under that ringed category rather than asking "Choose a category" (the ring stays a ring, not a pick), and `EntrySaver.saveExpense` calls
`learn(...)` **only** when the suggester disagreed with the user's choice.

The Expenses screen (Spending › Expenses) is searchable: `Expense.matches(searchText:)` filters by note and the category's `displayName` before
the day grouping (`localizedStandardContains`, with ł folded to l by hand because it has no decomposition), and a query
with no hits shows `ContentUnavailableView.search` while "No expenses yet" stays for an empty store. Above the list, a
chip row (`ExpenseFilterBar`, pinned with `safeAreaBar`, one line that scrolls sideways at every text size) holds a
Period menu (grouped Pay period / Calendar / Everything: this and the previous pay period; today, this week, this and
last month, last 3 months, this year, a custom range; all time), one-at-a-time Needs/Wants/Savings toggles and a Category menu of
the categories some expense uses. The rules are in `ExpenseFilter` (next to `ExpenseSearch.swift`, unit-tested): the
bucket comes from `BudgetSnapshot.bucket(of:)` and the pay period from `BudgetSnapshot.cycle`, the two Home uses, so
the chips can't file an expense differently from Home. The previous pay period asks `BudgetSnapshot.cycle` for the
cycle as of the day before the current one began, so the cycle math stays in one place. Weeks, months and years are
calendar ones: a week starts on the locale's first weekday, and "last 3 months" is this month plus the two before it
(not a sliding 90 days). "Custom range…" opens a sheet with two dates (`ExpenseFilter.customRange`, both days
included); backing out of it with no range yet restores the previous period. The list view keeps the
filter in `@State` (not persisted) and the day totals add up the filtered rows. A non-default menu chip shows its
choice and is filled like an on toggle, and all chips carry `.isSelected`. When the chips (not only the search) leave
nothing, the empty state offers "Clear filters". Rows have a
long-press menu (Edit, Delete) next to the swipe, both going through `delete(_:)`. "Delete expense", behind a
confirmation, lives only in the edit-only `ExpenseEditorView`, so it can't show on a new expense; Home's Recent rows
open the same editor.

### Single-plan assumption

There is exactly one `AllocationPlan` row and no history; views use `plans.first` and create one if absent.
Besides income and the bucket split, it holds the pay schedule (`payCadence`, `payAnchorDate`) and
`hasCompletedOnboarding` and `isAppLockEnabled`. Both flags are stored on the plan rather than in `@AppStorage` so
that they travel with the data once sync is on and Delete all data resets them. `UserDefaults` holds the Theme
and Language settings (Settings → General) and `OnboardingProgress` (below); Currency, beside them, is the plan's `currencyCode`, which are preferences of the device and not budget data.
The record of sent reminders (`ReminderLedger`, bill ids and due days only; "Bills and reminders") is kept there too.
`SeedData` adds a plan only when the store has none, whatever the categories (T38).
The split always totals 100%: the sliders of Settings → Budget method (steps of 5, around a shared `DonutChart`) go through
`AllocationPlan.rebalance`, which gives the difference to the other two buckets in proportion and normalises a plan
an older build left off 100. Choosing a method is for people who want to change something, so it is not on Profile: the
monthly-plan card there (`PlanSplitCard(isEditable: false)`) is read only, with the current method's name
(`BudgetMethod.displayName(for:)`), the donut and legend or, in Amounts mode, the three amounts, and a caption "Change
the method in Settings." under it. The editable card (`PlanSplitCard(isEditable: true)`) is `Features/Settings/BudgetMethodView`,
pushed from Settings → Budget → Budget method, whose row shows the method's name as its value and, like Currency, is
disabled until a plan exists; the screen saves its own edits. Above its sliders sit the method cards (`Support/BudgetMethod.swift`, app-only, pure):
Classic 50/30/20, Tight budget 70/20/10 and Pay yourself first 80/0/20, each with its proportions and one sentence on
who it suits, plus Custom. The method is not stored: `BudgetMethod.matching(plan:)` reads it back from the three
percentages (nil is Custom, so moving a slider off a preset selects Custom), and a card's tap writes them through
`apply(to:)`. The selected card has a filled checkmark, an accent outline and the selected trait; Custom is a state,
not a button. The Classic card carries a "Recommended" badge above its name, as the one to start with. The Classic card replaces the old "Reset to 50/30/20". At 0% wants (Pay yourself first, or any custom
split with none) `BudgetSnapshot.make` has no wants budget, so the daily number is the income less savings, spending
and unpaid bills; the card then reads Spending (the needs share) and Savings, with no Wants row or slider, and
the Plan tab's "This pay period" shows one Spending box (needs and wants spending against both budgets) instead of
a Needs box. `rebalance` keeps a bucket at 0 once it is there, so a method card is the way back to a wants share.
The Amounts card, after the presets, is the one stored method: it sets `splitMode` to `.amounts` (`PlanSplitMode`, kept
with `wantsFixedMinorUnits` on the plan) and leaves the three percentages as they are. In that mode `matching` returns
nil, no percent card or Custom is selected, and the donut and sliders give way to three rows (`AmountsSplitRows`): Needs,
read only, from this pay period's bills and subscriptions; Wants, a monthly `CurrencyAmountField`; Savings, "About X
left this pay period" or "Short by X", all from `BudgetSnapshot.make`. A percent card's `apply(to:)` switches back, and
so does Custom, which is a button only in this mode and brings back the kept split (on Profile the same rows are read only,
the wants amount included). The smart split proposes
percentages, so `PlanSplitRules.showsSmartSplit` hides the Plan tab's card and, through `showsUseThisSplit`, Home's
suggestion. `GoalProgress` takes a goal's pace before 30 days of history from `plannedMonthlySavings` (the same
`BudgetSnapshot.amountsSavings`, fed the estimate's monthly bills, everyday needs and usual wants spending, floored at 0) and a safety net's fallback basis from the wants
amount; the savings-rate insight, which compares with a savings percentage, doesn't show. `StoreCurrency.adopt` rescales
`wantsFixedMinorUnits` with the income, and the CSV plan row carries `plan_split_mode` and `plan_wants_fixed` (a file
without them, or with a mode this build doesn't know, imports as the percent split). A percent plan with no wants share
(Pay yourself first) is never offered the smart split's "Use this split" either: `showsUseThisSplit` is false without
`AllocationPlan.hasWantsBudget` (a wants share of 1...100, the one test `BudgetSnapshot.make` and `BudgetMethodView` use too), on Home and on the Plan tab, whose card stays without the button (a plan that chose no wants budget
is not offered one back).

### Onboarding

The research behind the pivot says people abandon budgeting apps that need effort before they give anything back. So
onboarding is four screens that ask for no numbers but the currency (`OnboardingView.Step`: spending, bills, saving, currency; never more, and
`OnboardingDraftTests` guards the count). The data (income, goal, bills, subscriptions, savings, debts, reminders) is collected by the rows of Home's
"Finish setting up" checklist, where each can be skipped or done later. There is no reveal screen: Home is the payoff.

**The three problem screens** (`ProblemStep` in `Features/Onboarding/OnboardingScenes.swift`) each take one everyday problem, worded as the user would say it
and not as a feature, and show it resolving in a short before -> after scene that is a mini replica of the real screen that answers it, built from the app's own views
and tagged "Example" (so no amount reads as the user's own). The scene sits straight on the page, as that screen does, and fills the height under the header
(`OnboardingView` gives the step the scroll view's height as a minimum; `SceneCard` puts the replica right under the header row, keeps 32 pt clear below it so the last element never reads as part of Next, and taller content scrolls; the cell rows (`StretchRow`, with `SummaryTile(fillsHeight:)` pinning amounts to the bottom under a three-line `SummaryCaptionSlot` so amounts line up across a row; Home's own cells no longer use these), bill rows, net worth card and goal card share the spare height up to a cap each, never a fixed height; the caps are dropped at accessibility sizes, and the banner has a dim placeholder until it lands).
The title is the pain statement, the subtitle one short line, the button reads "Next":

1. **Spending**, "I never know how much I can spend." / "The balance is there. What's free to spend isn't." Home's summary: one card (`cardSurface()`) of four cells in a 2 x 2 split by `StitchDivider`s, like `HomeSummaryGrid`. `SummaryTileFrame` shows a "Balance"
   (640, then 560) with a "?" and the days to payday ticking down (12 to 10); then it becomes the real "Free to spend" tile (350, "35 a day for 10 days", the chevron) and the
   `SummaryTile`s "Saved" (with its `PercentRing`), "Last 7 days" (`Sparkline`) and "To pay" arrive around it. They are always laid out, at opacity 0 until the answer, with a quiet fill inside the cell's area standing in so the card keeps its size; the dividers fade in with their neighbours (0.25, 0.31, 0.37 s), so the empty card is not cut in four.
2. **Bills**, "I forgot a bill again." / "One missed date, and it's a late fee." Home's "Coming up" rows (`RoundIcon`, name over a small due line, amount, `rowSurface()`):
   the first reads "Due tomorrow", then a red "Overdue" (words and icon change too, so colour is not the only signal); then a notification-style banner
   ("Streaming plan is due tomorrow", no amount, as on a real reminder, R4) lands and the row reads "Paid", dims and sinks below the unpaid ones.
3. **Saving**, "I never manage to save anything." / "By month end, there's nothing left." The Plan tab: the Net worth card (`RoundIcon`, the total, `OwnOweBar`, and the
   history as a `Sparkline`) over the goal card ("Weekend trip": the real `GoalSeam`, with the percentage in front of the caption under it; the airplane the ring held is dropped). Nothing set aside, "Left at month end" 0, the
   seam at 0% and a "Nothing left" tag; then a small amount "Set aside": the net worth ticks up, its line extends to the right (a mask, not a morph), the coin moves to 20% ("A little closer").
   Plain sample values only, no SwiftData rows; `GoalSeam` and `OwnOweBar` take an `animation` so the scene's own timing (including the slow return) drives them.

The scenes use `cardSurface()`, `rowSurface()`, `bannerSurface()`, `SummaryTile`, `PercentRing`, `Sparkline`, `GoalSeam`, `OwnOweBar`, `AmountText` and `RoundIcon`, with no new dependency. The timeline is
`OnboardingSceneTimeline` (a pure type, so it is tested): the stages are `SceneStage.calm`, `.trouble`, `.after`, and a scene plays once and rests on the answer (`restingStage`).
A loop that restarted every few seconds pulled the eye off the header and Next, and the answer is the part worth looking at. The picture rests on `.calm` for
`firstPause` (1 s, counted from the screen appearing so it includes the slide-in), `.trouble` lands, and `.after` follows 1.4 s later and stays. `OnboardingScenePlayer` drives it from a
`.task(id:)` on `plays && scenePhase == .active`: leaving the screen cancels it (`Task.sleep` throws and the pass ends), and the app going inactive cancels it too. A pass cut short
starts over from `.calm` when the app is active again; one that finished is not played a second time (`run()` returns when the stage is already `restingStage`). Onboarding shows one step at a
time (`.id(step)`), so no off-screen page runs a pass. Motion is all `motionAwareAnimation`: the player gives a baseline (`.smooth` 0.6 s to reach a stage), and each element adds its own
through `sceneMotion` with a small stagger (cause first, then the answer). Amounts, the days to payday and the captions use `contentTransition` (`.numericText`, `.interpolate`), and the
spending scene's tile is one amount that counts 640 to 350 rather than two views cross-fading. Under Reduce Motion or with VoiceOver
running (`OnboardingSceneTimeline.plays`) nothing plays: the player draws `shown(stage, plays:)`, which is `.after` from the very first frame, with no flash of "before". The scene is
`accessibilityHidden`; the header (title and subtitle) is the content and says the point in words. The scenes have no fixed heights (the changing tag and the
reminder banner are always laid out, hidden, so nothing resizes; every alternative wording or tag (the tile's two captions, the bill's three due lines, the saving tags, `SwappingCaption`'s wordings) is laid out in the same spot and `sceneSwap` fades the old one out fast before the new one fades in, so two strings are never half-visible together; the tile title changes without a cross-dissolve), the grid becomes one column and the bill rows stack at accessibility sizes (as on Home), and the whole
screen scrolls.

**Currency** (`CurrencyStep`, last, so the three problem screens come before the only question): "Which currency do you use?" and the currency chips
(`CurrencyChoices.commonSection()`), the device region's currency selected through `CurrencyCode.current` as a proposal; the subtitle says it is a suggestion for the
region that can be changed later in Settings → Currency. Under the chips, outside the part that dims when they are disabled, the four privacy points (No account, No bank login,
Your data stays on your phone, No amounts in notifications, the last being the R4 rule; there is no privacy screen of its own), and then a line saying Home has a short checklist for the income, goal and bills (said once, here).
The chips are enabled only while the store holds no expenses, incomes, bills, goals or net-worth items and the plan has no monthly income (the checklist's income row
writes the plan, not an `IncomeEntry`; `SharedStore.hasUserData` draws the same line): a pick on a populated store (Redo setup) would relabel the amounts
without converting them, and Settings → Currency asks first. Then the subtitle is left out (it would promise a change the caption denies), and disabled chips say why in a caption that is also each chip's VoiceOver hint; the stored
currency joins the list when it is outside the short one, so a chip is always selected. `finish()` passes the same guard to `OnboardingDraft.save(canChangeCurrency:)`,
so a restored `OnboardingProgress` currency is never written while the chips are off. The button reads "Get started".

There is no "Restore from a file" in onboarding; Settings → Your data → "Import CSV" is the way to bring a backup in. There is no Skip either:
a screen that asks for nothing has nothing to skip. Back is on screens 2 to 4, and the progress bar reads "1 of 4" for VoiceOver. Each header title is a
heading, and `OnboardingHeader` moves VoiceOver focus to it (`@AccessibilityFocusState`, after the slide-in) so a Next or Back reads the new screen.

**Motion of the chrome.** Each step's pieces arrive in a stagger (`onboardingEntrance(order:)` in `OnboardingComponents.swift`: title, subtitle, then the scene or the rest of the currency screen, each rising 10 pt and fading in over 0.35 s ease-out, 60 ms apart);
the Next button, which outlives the steps, does the same once, on the first appearance (0.18 s delay). Moving between steps is an offset of 36 pt toward the edge plus a fade, not a full-width slide, and the exit is quicker than the entrance (0.18 s ease-in against 0.35 s ease-out).
The progress bar's segments are a `pocketFillHigh` track with a `pocketAccent` capsule scaled from the left, so the segment just reached grows in the direction of travel. Under Reduce Motion the entrance is a plain `.reducedFade`
with no offset or stagger, the step change is the 0.2 s cross-fade, and the bar's accent fades instead of scaling.

**Finishing.** The only state is `OnboardingDraft`, which holds the currency. `finish()` calls `OnboardingDraft.save`, which writes the plan's
`currencyCode` (the stored income keeps its number across the change, as in `StoreCurrency.adopt`), runs `StoreCurrency.adopt` and sets
`hasCompletedOnboarding`. It creates no goal, income, bill, debt or savings item and touches neither the pay schedule nor `checklistSkippedRaw`, so a
fresh plan has no income and the checklist's rows are all open. `finish()` then clears `OnboardingProgress`, selects Home and sets `AppRouter.justFinishedOnboarding`
(never persisted). A second tap claims a `SaveLatch` first and returns early.

**Redo setup** (Profile's button clears the flag after a confirmation, and its alert says the four intro screens show again and the data stays) shows the same four screens with the stored currency selected and the chips
disabled (the store has data). Finishing sets the flag again and writes nothing else, so nothing a person entered can be duplicated or lost; it ends on Home like a
first run.

**Home after onboarding.** `DashboardView` watches `router.justFinishedOnboarding` with `onChange` (Home is built under the cover, so
`onAppear` never fires for it). It hides the hero and the summary tiles with no animation, waits for the cover to slide away, reveals the hero once through
`motionAwareAnimation` and then the tiles one by one, 0.15 s later and 40 ms apart (under Reduce Motion they are never hidden) and shows the toast "You're set. Finish the steps below to make your plan
accurate." only when the checklist card is on Home (a Redo setup can land with it hidden or done, and "the steps below" would point at nothing); the flag is cleared at once, so a relaunch never replays it. The toast has no action. The checklist's "income" row opens the Profile tab on its root (`showProfileRoot`), where the income type, schedule and amounts are entered (see "Profile: how you earn" below).

Ending the app halfway doesn't lose the currency: `OnboardingProgress` (`Support/OnboardingProgress.swift`) saves the
draft (the currency) and the step as JSON in `UserDefaults` when the scene leaves the foreground and on each step change. It is not in the
store on purpose: nothing may touch the store before the last screen. `finish` and Delete all data clear it, and it is ignored after a week.
The key is versioned (`onboardingProgress.v2`), so a five-step v1 save, whose step index would land on the wrong screen, is never read (and its key
is removed). The step is stored as its index (`currency` is 3), and an index past the end falls back to the first screen, so a saved index always lands on a screen. An unreadable save is dropped. The same file's empty states: Home shows `FirstExpenseCard` in
Recent's place for someone with an income and no expenses, and the Free to spend widget opens Add Income, not Add
Expense, while there is no income.

### Polish pay

`Support/PolishPay.swift` (app target only, not the widget) holds `ContractType` (UoP, zlecenie, dzieło, B2B,
stypendium, kieszonkowe) and `PolishPay.netMonthly`, a brutto → netto estimate under the 2026 rules in integer grosze
(sources and simplifications in its header comment; `PolishPayTests` pins the minimum-wage case). B2B returns `nil`
and gets a set-aside note instead of a number. The plan stores `contractTypeRaw`, `isUnder26` and `isStudent`, with
the enum accessor in `PolishPay.swift` so `AllocationPlan` stays widget-safe; age is an "I'm under 26" answer, never a
birth date. Everything Polish shows only when the plan's currency is PLN: the contract picker and "Calculate from
gross" live only in Profile's income section, opening `NetPayHelperSheet`; onboarding doesn't ask about contracts. It's information only: nothing changes until the user taps "Use … as
income". Update the rates each January.

### Seeding and backfill

`SeedData.seedIfNeeded(context:)` runs on every launch. An empty store gets the default categories, their starter
keyword rules and the initial `AllocationPlan`. An existing store is backfilled instead. Categories an older build
created get their `seedKey`, matched by SF Symbol because the symbol, unlike the name, is neither localized nor
editable. Any seeded category the store lacks is appended with its rules. Relaunching never duplicates data.

Look up a seeded category with `SeedData.category(forKey:in:)`, as the bill presets do, never by name.
Names are localized once, when the category is inserted, in whatever language the app ran in then. A store can hold
renamed categories (an older build, a CSV import), so lookups stay by key. Previews reuse the seed, so preview data
matches a fresh install.

**Other, and the order.** The 15th seed, `other` ("Other", `ellipsis.circle.fill`, Wants), carries a fixed
`sortIndex` (`SeedData.otherSortIndex`, 10 000) instead of the next free one, so it is always last in every list
that sorts by `sortIndex` (the More sheet, the envelopes, the CSV file). `backfill` inserts it with that index into
an older store, and takes the next free index for any later seed from the highest index below 10 000, so a seed or a
category the person makes still sorts before it.

**Own categories** (Settings → Budget → Categories). A category the person makes is a `SpendingCategory` with an empty
`seedKey`; there is no extra stored property. `Support/CategoryActions.swift` (app-only, pure) is the one writer: `create`
and `update` check the name with `problem(forName:among:excluding:)` (empty, or the same as another category's shown or stored name after
`CategoryRule.fold`, hidden categories included), a new one gets `nextSortIndex` (highest index below 10 000, plus 1, so it
sorts before Other), and `delete` refuses a built-in category (`backfill` would put it back). Deleting one nullifies its
expenses and bills (they stay, with no category, and `affectedEntryCount` is what the alert says) and cascades its keyword
rules. A built-in category is hidden, not deleted: `setHidden` sets `isArchived`, which takes it out of the pickers and
the Add grid and leaves it on entries that already use it; `savingsTransfer` is never hidden because `EntrySaver` files
every contribution under it. `CategoriesView` lists the person's own categories (a tap opens `CategoryEditorView`, a sheet
with a name field, a grid of 30 SF Symbols in `RoundIcon`s and a Needs / Wants / Savings picker, saved through a
`SaveLatch`), a "New category" row, and the built-in ones with a switch. The Add tab's More sheet ends with a "New
category" row that closes the sheet and calls `AppRouter.showCategories()`; the pickers in the expense and bill editors
are unchanged.

### Settings: General, Budget, Connections, Security, Your data, Help, App Lock, export, delete, privacy

Below the privacy card the rows sit in six groups, in this order (the pattern of Instagram's and TikTok's settings): General (Theme, Language,
Notifications), Budget (Currency, Budget method, Categories), Connections (Price updates, Connected brokers, Log Apple Pay automatically),
Security (App Lock), Your data (Export CSV, Import CSV, Delete all data) and Help (Privacy policy, Help & contact), then the disclaimer and, in
DEBUG builds only, Developer. Budget method is described under "Single-plan assumption", Notifications under "Bills and reminders", Price updates
under "Holdings: screens and refresh", Connected brokers under "Brokers and exchanges", Log Apple Pay automatically under "Apple Pay taps logged by a
Shortcuts automation", Categories under "Seeding and backfill". The Categories row sets `AppRouter.isShowingCategories`, and Settings carries the
matching `navigationDestination(isPresented:)`; `showCategories()` selects Profile, opens Settings and leaves the request in `pendingCategories`,
which Settings takes up from `onAppear` (`openPendingCategories()`, the pattern of `pendingAchievements`), because the destination inside Settings
doesn't exist until Settings does. With Settings already on screen it pushes Categories at once. `showProfileRoot()` and `resetAfterDeleteAll()`
clear both flags, and the DEBUG launch argument `-PocketOpenTab categories` opens it.
Theme and Language are preferences of this iPhone, so they live in `UserDefaults`, not on the plan, and Delete all data leaves them
alone (the privacy manifest declares CA92.1 for them). Theme (`Support/AppAppearance.swift`) is `@AppStorage("pocket.appearance")`,
System / Light / Dark; the app root applies it with `.preferredColorScheme` over both the tabs and the store-recovery
screen, so sheets and the onboarding cover follow, and `AppLock` sets `overrideUserInterfaceStyle` on its own window.
Widgets keep following the system theme, which iOS can't force. Language (`Support/AppLanguage.swift`) is the app's own
`AppleLanguages` entry, the key iOS's per-app language setting writes, so the two stay in sync: a pick writes
`[code]` and System removes the key. iOS reads it once per launch, so the change shows after a restart: the list
marks the pick "After restart" while it differs from `AppLanguage.atLaunch` (read in `AppLaunch.init`, before Settings
can change it) and an alert says to close the app in the switcher; the app never quits itself, which App Review reads
as a crash. The stored choice is read from `persistentDomain(forName:)`, never `array(forKey:)`, which falls back to
the iPhone's language list and would show System as whichever language that is. Widgets and notifications built by
the widget process stay in the system language; reminders are scheduled by the app, so they follow after the restart.
Seeded category names are looked up by key at display time, so they switch language too.

Currency is the plan's `currencyCode`, not a device preference, so Delete all data resets it. The row pushes
`CurrencyListView`: a searchable list with the common currencies first (`Support/CurrencyChoices.swift`, shared with
onboarding's picker, the device region's currency in front and the current one always visible), then every other
`Locale.commonISOCurrencyCodes` entry by its localized name. Search ignores case and diacritics, and folds "ł". A pick
asks first, because nothing is converted: `StoreCurrency.adopt` keeps the typed numbers and only rescales the minor
units. When the new currency has fewer decimals (PLN to JPY) the message adds that amounts are rounded to its decimals
and none down to 0 (`StoreCurrency.roundingNote`). A confirm adopts, saves and reschedules reminders; the widgets follow through `didSave`, and the PLN-only bill
presets and prices hide when the currency isn't PLN. The row is disabled until a plan exists.

App Lock (`App/AppLock.swift`) is off by default. The Settings toggle turns it on only after a successful
`LAContext` `.deviceOwnerAuthentication` check (Face ID with the passcode as fallback) and explains why when the phone
can't authenticate. When on, the app locks at cold start and as it goes to the background, so the app switcher's
snapshot shows the lock screen. The lock screen is a separate `UIWindow` above the app's, so it also covers sheets
and the onboarding cover; it prompts once per lock, so a cancelled Face ID sheet doesn't come straight back. The
window is tied to the scene it was made on: iOS can disconnect a background scene and bring the app back on a new one
while the process lives, so every `presentIfLocked` (each return to `.active`, each link in `onOpenURL`, the curtain's
`onAppear`) drops a window whose scene is gone or another one and builds it again on the scene on screen
(`AppLock.sceneToCover`, `canReuse`). Under the window, `RootView` carries an in-tree curtain that is the same
`LockScreenView`, Unlock button included, for the first frame of a cold start. `LockScreenView` draws a denim jeans pocket (`PocketShape`, `PocketStitches`) with the app icon on it and a coin peeking out of the top, shrinking to 60% when the text and button need the height. A phone without a passcode never
locks. The widget, reminders and "Mark as paid" don't go through it.

The store-recovery screen (`App/StoreRecoveryView.swift`, shown when the store won't open) can't know whether App Lock
is on, since the flag is in the store that failed. So "Set aside and start fresh" first asks for Face ID or the
passcode whenever the phone has one (`AppLaunch.startFresh`, `ownerConfirmsStartFresh`); a cancel or failure leaves
everything as it was. Try again asks nothing: a store that opens locks itself. Every successful open (launch, Try
again, Start fresh) also runs `BrokerKeySweep.removeOrphans`, which deletes each broker Keychain item whose account
isn't the id of a `BrokerConnection` (a reinstall, Start fresh, or a connect killed between writing the key and saving
the row). It deletes nothing when the fetch fails or the Keychain can't be listed (`Keychain.accounts` returns nil
before the first unlock).

Export CSV (`Support/CSVExport.swift`) writes `Pocket-export-yyyy-MM-dd.csv` to the temporary directory and shows the
share sheet. It is also the backup format (version 3). The first seven columns,
`date,type,amount,currency,category,bucket,note`, are the version 1 file, unchanged and in order; the rest is appended:
`id, category_key, is_bill_payment, is_starting_balance`, then `bill_kind, bill_preset_key, bill_symbol, bill_cadence,
bill_remind_days, bill_paid_due_days, bill_varying_amount, bill_active, bill_created`, then `plan_pay_cadence,
plan_next_income_date, plan_needs_percent, plan_wants_percent, plan_savings_percent, plan_contract, plan_under_26,
plan_student, plan_onboarding_done`, then `goal_saved, goal_archived`, then the notification switches:
`bill_reminder_enabled` (the bill's `isReminderEnabled`) and `plan_bill_reminders, plan_subscription_reminders,
plan_payday_reminders` (`plan_subscription_reminders` is `all`, `yearlyOnly` or `off`), then `income_is_salary`
(`IncomeEntry.isSalary`, so a restored salary still stands in for the planned income, CR18), `expense_paid_bill_id` and
`expense_paid_due_day` (a bill payment's link, so deleting a restored payment still reopens its due date, CR9). New
columns only ever go at the end; on import a missing column or an empty cell reads as the model's default (every switch
on, subscriptions `all`, not a salary, no link), so v1 files and v2 files from before a column existed still import. The columns, the `type` values (`expense`,
`income`, `bill`, `plan`, `goal`, `item`, `snapshot`, `achievement`, `checkin`, `category`, `rule`) and the enum values stay English; a column that doesn't apply to a row stays empty.

Version 3 appends the goals-first data after `expense_paid_due_day`, in this order: `goal_kind` (`GoalKind`), `goal_primary`,
`goal_target_date`, `goal_symbol`, `goal_safety_months`, `goal_baseline`, `goal_item_id`, `goal_bill_id`, `goal_completed`;
`expense_goal_id`, `expense_item_id`, then `entry_source` (`EntrySource`, empty is typed by hand), `entry_external_id` and
`entry_needs_review`, which apply to expenses and incomes alike; `bill_debt_id` (`RecurringBill.linkedDebtID`);
`plan_income_type` (`IncomeType`), `plan_income_day`, `plan_remind_before_income`, `plan_remind_after_income`,
`plan_goal_share`, `plan_checklist_skipped`, `plan_checklist_hidden`, `plan_price_refresh`;
`item_kind` (`NetWorthKind`), `item_symbol`, `item_source` (`QuoteSource`), `item_quantity`, `item_unit` (`HoldingUnit`),
`item_cost`, `item_purchase_date`, `item_unit_price`, `item_price_date`, `item_monthly_payment`, `item_interest_bp`,
`item_archived`, `item_sort`; and `snapshot_debts`; then `bill_skipped_due_days` (the due dates closed with Skip, D11, written and
re-keyed like `bill_paid_due_days`; a file without it restores no skips); then `category_symbol, category_sort, category_archived, rule_created` (CR4, below); then `plan_split_mode, plan_wants_fixed` and `category_limit` (a category's limit per pay period). The four goals-first `type` values: **item** (`note` is the name, `date` empty,
`amount` is `NetWorthMath.currentValue` at export, so the expenses linked to it are already counted; the quantity and unit
price are written from their integers as dot decimals with up to 8 and 6 digits, trailing zeros dropped), **snapshot**
(`date` is the day, `amount` the assets, `snapshot_debts` the debts), **achievement** (`note` is the key, `date` empty) and
**checkin** (`note` is the day key, re-keyed through `CSVExport.fileCalendar` into Gregorian digits like
`expense_paid_due_day`, since the stored key is in the phone's calendar: 2569-09-10 under a Buddhist one; a key that can't
be read back, or that lands outside the years a file may hold, is left out). Achievement and check-in rows carry a zero
amount and the plan's currency only because every row has those columns; the importer reads neither. **Never exported:**
bank and broker connections, accounts, tokens and keys, and the `bankAccountID` / `brokerConnectionID` of an item or
expense. After a restore the user connects again, and `entry_external_id` keeps the bank's transactions from importing twice.
The shared columns mean, per type: **bill** has the first due date in `date`, the amount in `amount` (0.00 for a
"Varies" bill), the name in `note`, its category in `category` / `category_key` and that category's own bucket in `bucket`
(empty without a category); **plan** has the pay anchor in `date`
(may be empty) and the monthly income in `amount`; **goal** has the creation day in `date`, the target in `amount` and
the name in `note` (its target date is in `goal_target_date`). The day-only dates (a bill's first due date, the plan's pay anchor and
`plan_next_income_date`, `goal_target_date`, a snapshot's day) are written as the day they name (`DayOnly.day`), so an export made in another
time zone writes the days they were typed on. `bill_paid_due_days` is built by asking `isPaid` for each due date of the schedule (240 at most), which re-keys the
stored days as Gregorian and spells out a legacy `lastPaidDueDate` watermark as the days it covers. `isAppLockEnabled` and `UserDefaults` are not exported. The
plan's notification switches come back only where the file's plan is applied (not when it is `planSkipped`); each bill
gets its own switch at insert, and the reminders rescheduled after `apply` read both from the store. Day keys are always Gregorian in the user's time zone (`CSVExport.fileCalendar`), even on a Buddhist or Japanese
calendar; on import the paid days, and `expense_paid_due_day` (an expense's stored key is in the phone's calendar, the
file's is Gregorian), are re-keyed the way the app keys them. Amounts are built from minor units with a dot, expense
buckets follow `BudgetSnapshot.bucket(of:)`, so a bill payment names its category's own bucket, or Needs when it has none.

Import (`Support/CSVImport.swift`; the screens are below) works in three steps so a screen can preview before writing:
`CSVImport.parse(_:)` is pure (no SwiftData, no calendar): an RFC 4180 reader (quotes, doubled quotes, embedded commas and
line breaks, CRLF / LF / lone CR, a BOM) that reads v1 and v2 files by header name, so missing columns are fine (the file
needs `date`, `type`, `amount` and `currency`). A file that ends inside a quote is unreadable. A row short of the header
but with the seven original columns is padded; any other wrong column count, a malformed or negative amount, a
date that doesn't exist, an unknown `type` or enum value, a bad id or a currency other than the file's is dropped and
counted in `badRows`; the file's currency is the plan row's, else the most common. Amounts stay digit strings until the
target currency is known, then become minor units with integer math only: read exactly in the file's own currency
(`Money.fractionDigits`; more decimals than it has, other than trailing zeros, is a bad row), then rescaled to the target's
decimals with `Money.rescaled`, which changes nothing unless "Keep" reads the file in a currency with other decimals (CR2). An amount
with more than 11 digits before the decimal point is a bad row (counted by `resolve`, in `badRowsSkipped`): 11 is what the keypad types in a
currency without decimals. The cap is on the text in the file's own currency, not on the minor units, because
`StoreCurrency.adopt` keeps the number and rescales the minor units: 1,000,000,000 JPY is 100,000,000,000 minor units in a
PLN store, which the export writes and the import must read back, as must "Keep" for a JPY file in a PLN store. `CSVImport.plan(_:in:)` is the read-only dry run and returns an
`ImportSummary` (added per type, `duplicatesSkipped`, `badRowsSkipped`, `planSkipped`, `isRestore`, the file's
`currency`, `currencyMismatch`); `CSVImport.apply(_:in:)` runs the same resolution, inserts, saves once (a failed save
rolls back) and then reschedules reminders. A row is checked completely before it is inserted, so there is no
half-written row. The new types count in `ImportSummary` (`itemsAdded`, `snapshotsAdded`, `achievementsAdded`,
`checkInsAdded`), in `totalAdded` (which gates `apply`, so a file of only items still applies) and in `isRestore`: a store
that holds only an item, snapshot, achievement or check-in is not empty.

Category and rule rows (CR4). Two types appended after the check-ins, with the four new columns last in the header.
A **category** row is one per `SpendingCategory`, seeded ones included: `category` is its name (`displayName`, as entry rows
name it), `category_key` its seed key (empty for a custom one), `bucket`, `id`, and `category_symbol` (SF Symbol name),
`category_sort`, `category_archived`; amount 0 and the store's currency only because every row has those columns. There is
no stored colour. A **rule** row is one per `CategoryRule` that has a category: `note` is the folded keyword (through
`textCell`, like every free-text cell), `category` / `category_key` its category, `id`, `date` the day it was made and
`rule_created` the exact moment in whole microseconds since 1970, because `KeywordCategorySuggester` breaks a tie between
keywords of one length toward the newest rule and a day cannot keep that order. Neither type reads an amount or a currency
and neither takes part in the file's currency. On import the category rows are applied first in `resolve`, before anything
that names a category: a custom category the store doesn't have is created with the row's id, icon, order, bucket and archived
state (so entries and bills find it by name instead of making a grey `tag.fill` one; its order is the file's when that number
is free, else the end), and counts in `categoriesCreated`. An entry or bill that names a custom category asks the file's
category rows first (`fileCategoryByName` in `categoryRef`), then `CategoryLookup`: a row matched by id to a category
renamed since the export sends its entries to that category, not to a new one under the old name. An existing category (the seed key, any state; else the id; else
the folded name, as `CategoryLookup` matches) is **never duplicated and never overwritten with a change the user made**:
a custom one keeps the store's settings, and a seeded one takes the file's icon, bucket, order, archived state and name
(a rename, never a shipped name) only while it is still in its factory state (not archived, the seed's icon and bucket,
a shipped name). Its place in the list is not part of that test: no screen reorders categories, and a seed the backfill
appended to an older store never sits at its index in `SeedData.categories`, so it would never have taken the file's
settings (a reorder screen, if one is added, has to bring this condition back another way). That is every seed after
Delete all data, which is what makes a restore
work, and it leaves a seed the user changed since alone (`categoriesAdjusted`). An adopted seed's order goes through the
same free-number check as a new category's: the file's number when no other category holds it (the seeds being adopted
don't hold theirs against each other, so a swap in the file is a swap here), else the number it has, else the end; a
seed left with nothing to change is not counted. A seed key the store lacks is skipped, never
created, and a key this build doesn't know is a custom category. A **rule** is matched to its category the same way and
never creates one (an unresolvable category is a bad row). A rule the store already has (same folded keyword on the same
category, which is every seeded rule) is not added again and is not counted as a duplicate, so a restore doesn't report the
seed list as already there; but it takes the file's date when that is older (`rulesRedated`): after Delete all data the seeded
rules are as new as the reinstall, and would otherwise beat every taught rule of the same length. Rules added take the file's
moment (the day at noon without `rule_created`). `rulesAdded`, `rulesRedated` and `categoriesAdjusted` are not in `totalAdded`,
which counts what the user logged, but `apply` writes whenever `hasCategoryChanges` (so a file of only these rows is applied);
`CSVImportFlow` still reads `totalAdded == 0` as "nothing new", so such a file shows that message in the preview. A file
without these rows imports exactly as before, a category made from an entry or bill name taking its bucket as CR1 describes.

Rules: the category is found by `category_key` (`SeedData.category(forKey:in:)`), else by name in any shipped language
(`SeedData.shippedNames`, folded with `CategoryRule.fold`), else by the name of a category the user made or renamed, else a
custom category is created from the name, once per name (`categoriesCreated`). Its bucket is the first valid `bucket` of
a row that names it: ordinary expenses first, then bill payments, then bills (all three carry the category's own, so
they agree in a file we wrote; the order only settles a hand-edited one). With none, a name an ordinary expense uses
falls back to Wants and a name only bills and bill payments use to Needs, as `BudgetSnapshot.bucket(of:)` files a bill
(CR1); seeded categories are never created, and a seeded name the store has
archived leaves the row uncategorised (a seed's own settings change only through a `category` row, above). A plan split that doesn't total 100 is dropped and the plan keeps its own. A payment's link needs both
`expense_paid_bill_id` and `expense_paid_due_day`, a malformed id or day makes the row bad, and a link to a bill that is
neither in the store nor added by the file is dropped (`BillPayment.delete` trusts a link and then never finds the bill by
name); bills match by id, so a surviving bill keeps its id and nothing needs remapping. Dedupe is by `id` against the store and earlier rows
in the file; a v1 row has no id, so it matches on (day, type, amount, note) and counts per key, so two identical coffees
on one day both come in while importing the same file twice adds nothing. An imported expense or income is dated at noon
(never later than now), a bill or plan date at the start of the day, and a bill never becomes spending on import. The
plan: the first plan row is used, the rest count as skipped; if the store's plan is onboarded the file's is skipped
(`planSkipped`), otherwise the existing row is filled in, so there is never a second `AllocationPlan`. When the store is
empty (no expenses, incomes, bills or goals, and no onboarded plan) it is a restore and `StoreCurrency.adopt` moves the
store to the file's currency first. When a non-empty store holds another currency, `currencyMismatch` is set and `apply`
throws unless it is given a `CurrencyChoice`: `.keepStore` reads the file's numbers in the store's currency, rounded to
its decimals as `StoreCurrency.adopt` rounds (12.34 PLN into a JPY store is 12, 0.49 is 1, never an unreadable row), and
`.adoptFile` adopts the file's currency for the whole store. Nothing is converted. The 11-digit cap applies to the
rounded amount. Nothing leaves the device and no
new required-reason API is used.

Goals-first rules. An unknown `goal_kind`, `item_kind`, `item_unit`, `item_source`, `entry_source` or `plan_income_type`, or a
malformed link id, is a bad row; `plan_price_refresh` outside the app's own choices (0, 15, 60, 240, 1440) reads as 240 instead,
so the plan isn't lost over it. A "save for" goal still needs a name and a target; a safety net or debt-free goal may have
neither, since its target is worked out elsewhere. A restored item's `valueDate` is **the import time** and its value is the
file's `amount`, so every restored linked expense predates the anchor and `currentValue` equals what was exported: an item
cannot change by being restored. Its `createdAt`, and an achievement's `unlockedAt`, are also the import time; a price date
without a price is dropped. Dedupe, in order: items and goals by `id` (an item row without one matches on kind, value and
name, like a v1 row); achievements by `note` (the key), so an earned achievement is never added twice; check-ins by day,
compared in the phone's own key (the file's Gregorian day is re-keyed with `RecurringBill.dayKey`, which is what keeps a
check-in from duplicating on a Buddhist-calendar phone); snapshots by day (the store's rows read through `DayOnly.day`, so a row written in another time zone
matches the day it names), where **the store wins** and the first row of a
day in the file wins over the later ones; expenses and incomes by `id` and then also by `entry_external_id` when the row
has one, so a restore into a store that already synced the same bank transactions doesn't double them. Link ids
(`expense_goal_id`, `expense_item_id`, `goal_item_id`, `goal_bill_id`, `bill_debt_id`) are kept only when the target is in
the store or was added by the file, decided after every row is resolved so the order of the rows doesn't matter; a dangling
one is dropped, not the row. At most one goal is primary: the store's, else the first in the file. The plan's new columns
come back only where the file's plan is applied, like the notification switches.

Import flow (`Features/Settings/CSVImportFlow.swift`, the `csvImportFlow(isPickingFile:)`
modifier) is started from Settings → Your data → "Import CSV"; onboarding has no restore
button. Steps: `.fileImporter` (CSV and plain text, read with
security-scoped access through `CSVImport.readData`, which stops at 20 MiB + 1 byte so a huge file is never loaded
whole and gets "This file is too big to be a Pocket backup" (`fileTooLarge`); empty data, data with a NUL byte or
data that isn't UTF-8 counts as not a backup) → `parse` (stops past 200,000 rows, `isTooLarge` → `fileTooLarge`, and
cuts every field at 1,000 characters; the caps are `CSVImport.Limits`; a bill's `presetKey` and `symbolName`, a goal's `symbolName`
and the checklist tokens are validated by shape (identifier-like words only), as are a holding's quantity and unit price against
the bounds the app itself stores, `Money.maxHoldingQuantityE8` and `Money.maxUnitPriceE6`, so a hand-edited file can't plant a formula or a number
near `Int.max`) → a file that isn't
recognised gets an alert "This file isn't a Pocket backup" → on `currencyMismatch` a confirmation dialog (keep the store's
currency, switch the store to the file's, or cancel; the message says nothing is converted and, when the two currencies
have different decimals, that amounts in the one with fewer are rounded, none down to 0) → `plan` again with the choice
→ nothing to add (`totalAdded == 0`) is a toast "Nothing new to add", otherwise a confirmation alert listing only the
non-zero counts, the duplicates and unreadable rows skipped, and "Your current plan is kept" when the file's plan was
skipped → `apply`, `WidgetCenter.shared.reloadAllTimelines()`, and a toast "Imported N entries". An `apply` error is an
alert. The confirmation lists the new types after goals (net worth items, history entries, achievements, check-in days), each
a plural key. The wording is built by the pure `CSVImportText` (pinned by `CSVImportFlowTests`, which reads the `pl` and `en`
bundles so the plural forms don't depend on the simulator's language). Each hand-off between the picker, the dialog and
the alert waits 350 ms, because a presentation started while the previous one is still leaving is dropped.

Settings import is merge-only: an onboarded plan is never replaced (the summary says so), and nothing is deleted. Onboarding has no restore button, so
a backup is brought in from Settings after the four screens. `apply` saves or rolls back the whole `ModelContext`, so the flow starts only from a pushed
Settings screen, never with an editor open. The privacy screen and `docs/app-store/privacy-policy.html`
say that a file is read only when the user picks it and nothing leaves the phone; the Carrd page is a hand-uploaded copy
of the HTML.

Delete all data (`Support/DataReset.swift`), after a destructive alert, deletes every
row of every `AppSchema` model, re-seeds, removes our pending and already delivered reminders (`ReminderScheduler.clearAll`, which waits its turn behind any reschedule in flight, so one that fetched the bills before the delete can't add their reminders back; it runs `removeAllPending` and `removeAllDelivered`, and only the first runs on a normal reschedule) and old exports, and reloads the widgets, so
the app lands on onboarding with App Lock off. The privacy policy is an in-app screen (`PrivacyPolicyView`) with a
"Read online" link to its web copy, `PrivacyPolicyView.onlineURL` (`https://pocket.solve2grow.com/#privacy`). Settings →
Your data also has a "Help & contact" row (pl "Pomoc i kontakt") that opens `SettingsView.supportURL` (`.../#support`)
in the browser. Both are the URLs entered in App Store Connect, so change them together.

Settings → Developer (`#if DEBUG`, English only and outside the catalogs) fills the store with `Support/SampleData.swift`: about
a month and a half of Polish spending, a paycheck, bills, net worth items and a holiday goal, for the phone and for screenshots.
Sample rows are tagged by deterministic UUIDs (`SampleData.id(for:)`: a "SMPL" prefix and version nibble 5, which a random
`UUID()` never has), so no stored property is added. "Add sample data" is idempotent (it skips every id already in the store,
including a payment or contribution expense whose bill or goal was deleted) and never creates or changes the `AllocationPlan`
row; "Remove sample data" deletes only rows with a sample id, through the app's own delete paths, and real spending logged
against a sample bill, goal or item stays. The Remove button follows `ModelContext.didSave`, so Delete all data and a CSV import on
the same screen keep it right. Known limitation: the net-worth history snapshots written while sample items existed stay after
Remove (the daily writer adds one per day), so the chart keeps those days; Delete all data clears them. This is not the App Store
screenshot data: that is still Step 27's `docs/app-store/sample-data.csv`, which imports like a user's own file.

### Apple Pay taps logged by a Shortcuts automation

`LogCardPaymentIntent` (`App/`, app-only: the widget doesn't compile it) is the "Log card payment in Pocket" action a Shortcuts
automation runs on "When I tap [card]", set to Run Immediately. It is a background intent (`supportedModes = .background`) that
still runs in the app's process, so it takes the app's container through `@AppDependency` (`OpenStore`, registered by
`AppLaunch` next to the router and filled in when the store opens) and writes through `CardPaymentLogger.log` on its main
context, so Home's `@Query` shows the row at once; then it reloads the widget timelines. With no open store (the recovery
screen) it fails with "Open Pocket once, then try again." Parameters are Amount (text) and an optional Merchant and Card, so
Run Immediately never stops to ask; the card is accepted but not stored: an expense has no field for it. The returned dialog
is "Logged in Pocket" with no amount (R4), and the three errors don't repeat it either.
The amount text is read only up to 64 characters (`CardPaymentParser.maximumTextLength`; longer is unreadable), and the
merchant is cut so the whole note stays within 1,000 characters, the length CSV import cuts text at (a payment abroad gives
up merchant characters to its "(EUR 3.20)" suffix). The converted amount goes through `Money.checkedMinorUnits`, so a hostile
rate is "unreadable", not a wrong number.

`Support/CardPaymentParser.swift` reads the amount text the phone printed ("12,50 zł", "€3.20", "1 234,00 PLN") into minor units
with no `Double` (a leading minus is a refund, not a payment, so it reads as no amount): it strips one currency marker (a symbol table, or an ISO code from `Locale.commonISOCurrencyCodes`), checks the
rest has the shape of a plain number (digits, or groups of three joined by a space, no-break space, apostrophe, "." or ","), then
decides the decimal separator: the last of two kinds, a repeated one is grouping, and a lone one is grouping only when exactly
three digits follow and the currency doesn't use three decimals. Text with no currency is read in the store's. A symbol several
currencies share is read as the store's currency when it is one of them ("$" in a CAD, AUD or MXN store, "¥" in a CNY store),
otherwise as the usual one (USD, JPY); prefixes ("US$", "CA$", "A$", "R$") name theirs outright, "руб." and "грн." may carry a
trailing dot, and "kr" (matched only as a word, so "KRW" stays won) outside a SEK/NOK/DKK/ISK store is read as SEK and flagged
as a guess. Anything else, or zero, is nil.

`CardPaymentLogger.log` inserts an `Expense` with `source = .applePay`, note = the merchant, and a category from
`KeywordCategorySuggester` (an archived category doesn't count). With no match the category stays nil (counted as spending by
`BudgetSnapshot.bucket(of:)`) and `needsReview` is set. The row is always in the plan's currency. A payment the text names in
another one is converted at the latest published rate from the price feeds' `RateFeed` (`RateFeedChain.live`: NBP, then
Frankfurter) with a 5 s limit, rounded to the plan currency's minor units, and the typed amount is appended to the note
("Biedronka (EUR 3.20)"); a guessed "kr" also sets `needsReview`. If no rate comes back in time nothing is saved and the action
fails with "Couldn't get the exchange rate, add it in Pocket." The feed is passed in, so tests use stubs. No reminder is
rescheduled. Settings → Connections → "Log Apple Pay automatically" opens `ApplePayLoggingGuideView`, a sheet with five text steps (Shortcuts
Automation tab, "When I tap" a card, Run Immediately, add the action, set Merchant, Amount and Card) and no screenshots. The action
has to be added to the automation by hand, because "Always Allow" doesn't stick from a pre-built shortcut. It only catches
contactless Apple Pay and is best-effort. The intent has been exercised only through `CardPaymentTests` (parser and logger) and the sheet
in the simulator: `@AppDependency` traps outside the intent runtime, so `perform()` has not run in a real background launch, and the Shortcuts and
Wallet wording is untried on a device.

### Shared styling lives in `Support/Theme.swift`

The "pocket and coin" look (`docs/design/pocket-and-coin.md`, which supersedes the neo-tactile spec) sets the look: cards with 16 pt corners on a cream paper page (`WashedPageBackground`: `pocketCanvas` under the `PaperTexture` tile at 78% light / 70% dark, plain colour under Increase Contrast and Reduce Transparency), the `Color.pocket*` palette (light and dark, checked by `PocketPaletteTests`), and one bundled OFL font, Bricolage Grotesque, through `Font.pocket(_:size:)` (`PocketFonts.register()` runs at launch; see Typography below). The accent is navy #1E3354 in light and coin gold #F2B630 in dark, so a label on an accent fill is always `pocketOnAccent` (white on gold would be 1.8:1); gold is a fill, never text on a light surface. In light `cardSurface()` lifts the card off the cream page with a soft two-step shadow (0/1/1 at 6% and 0/6/8 at 5%, navy-tinted), since cream and white are too close to separate alone; in dark a hairline edge does it. The pill styles and the hero's Add money press to 0.97 (`buttonPress`, 90 ms in, a 200 ms spring out; a dim only under Reduce Motion); rows keep `PressableRowStyle`'s 0.98. `TactileButtonStyle` is only a press response (a nudge and a dim) with no hard shadow. Labels are sentence case, never uppercase or tracked. The denim goal card's tokens (`pocketHeroTop`, `pocketHeroBottom`, `pocketOnHero`), the coin (`pocketCoin`, `pocketCoinRing`, `pocketOnCoin`), the stitch colours (`pocketThread`, `pocketThreadOnDenim`) the rivet brass and rim (`pocketBrassLight`, `pocketBrass`, `pocketBrassDark`, `pocketRivetRim`) and the denim's light (`pocketDenimGlow`) are drawn by `Support/Stitch.swift` (below); the denim card itself is Home's goal hero (`GoalHeroCard`), and the other places it goes (the goal screen, the Plan tab's main goal, the goal-reached sheet, App Lock and the onboarding saving scene) are listed in the design spec's "Where denim goes". The over-budget meter fill is `pocketDanger`; the colour never carries it alone, so a caller pairs the meter with words. Bills, Expenses, Profile and Settings reuse it, and new
screens should too, instead of styling locally. The pieces are `cardSurface()`, `Color.pageBackground` and
`.cardBackground` (both adapt to dark mode), `PillButtonStyle`, `AccentPillStyle`, `CircleIconButtonStyle`, `AmountText` (draws the
currency symbol smaller and in the secondary ink; the figure and its sign stay in ink) and `RoundIcon` (the leading icon of every expense and bill row; a brand preset shows its `BrandMark` monogram). `List`
screens use `washedListBackground()`, `listCardRow()` and `homeSectionHeader()`. The widget uses
`Color("AccentColor")`, because `Color.accentColor` renders system blue in a home-screen widget, and `Color.pocketOnAccent` for the text on it.
`Color.pocketSuccess` (light #1B7A3A, dark #7FD99A) with `pocketOnSuccess` is the green of a save that landed (Record's check); it always comes with a shape, never alone.

#### Stitch, seam and coin (`Support/Stitch.swift`)

The shared pieces of "pocket and coin" (drawn in Phase 2; Home's goal hero and its cards use them since Phase 3). **`Stitch.swift` is widget-safe**: the widget compiles it (it is in the widget's exception set in `project.pbxproj`), so it
uses only SwiftUI and the Theme tokens, never `Support/Motion.swift` (app-only), and no `Canvas`: everything is a `Shape`, a `Path` or a plain view. Every piece is decoration, hidden from VoiceOver.
- `StitchDivider(axis:)`: a dashed 1.5 pt `pocketThread` line (the caller applies its inset). `StitchThread` holds the one dash, `[5, 3.5]` with round caps.
- `.stitchedEdge(cornerRadius:insets:color:rivets:)`: dashed rounded rects over a view, one per inset, each `cornerRadius - inset`, 1.6 pt in `pocketThreadOnDenim` with a 0.6 pt light line on top and a 1 pt dark shadow under the thread (hero: insets [7, 11] at 28; widget: [6, 10] at 24). `rivets` names the rivets drawn over it, and the thread stops 3 pt short of each.
- `.rivets(size:inset:)`: two brushed-brass discs in the top corners (a conic sweep of light and dark brass; hero: 10 / 9; widget: 8 / 8).
- `.denimSurface(cornerRadius:)`: a 165 degree gradient from `pocketHeroTop` to `pocketHeroBottom`, the `DenimTwill` tile (a 200 pt seamless weave made by `docs/design/texgen.py`; 60% in dark), a soft light at 10% from the top left (`pocketDenimGlow`), a shade at the lower right and an inner edge (a 1 pt dark line, a soft inner shadow, a faint light along the top), clipped to the shape. The white text on it was measured at 6.5:1 or better at its brightest point with the tile and light blended in (light 6.57:1, dark 6.64:1 at 60%), so neither may get brighter.
- `.denimSurface(in:)`: the same denim in any `InsettableShape` (the goal-reached sheet's panel, the pocket). `PocketShape` is a jeans back pocket (a square top with 10 pt corners, straight sides to 68% of the height, a point at the bottom centre; `inset` draws the stitch line parallel to the edge) and `PocketStitches` its two stitch rows at insets 7 and 11 and the two hem rows across the top, solid under Increase Contrast.
- `CoinMark(size:)`: a gold coin with a raised rim, a recessed face, a fixed highlight and the app icon's leaf pressed into the face (from 14 pt up). No text. The leaf turns by `\.coinRoll`, which `SeamProgress` sets from the coin's position (one turn per circumference), so a change in progress reads as a roll; the light stays put.
- `SeamGeometry.printed(_:)`: the fraction every progress percentage prints, held at 99% until it reaches 1, so rounding never shows 100% early.
- `SeamProgress(fraction:style:coinSize:coin:)`: a goal's progress as a dashed 2 pt track with a solid 4 pt capsule fill (`.onDenim`: gold on gold thread at 60%; `.onCard`: `pocketAccent` on `pocketThread`) ending in a coin; its height is the coin's size (24 on the hero, 18 on cards, 12 in a small row). `coin` is a generic parameter (default `CoinMark`) so an app call site wraps it in motion without Stitch.swift importing Motion.swift. `SeamGeometry` is the pure math (fraction clamped to 0...1 with NaN as 0, the coin's centre kept within half a coin of each end, the fill never past the coin's centre) and is unit-tested in `StitchTests`.
- **Increase Contrast** draws every stitch solid instead of dashed and darker (`pocketInkSecondary` on a card, white at 80% on denim); the seam's coin and fill keep their colours. **Reduce Transparency or Increase Contrast** drops the denim's weave, light, shade and inner edge and keeps the plain gradient.

`GoalSeam` (`Features/PlanTab/GoalSummaryCard.swift`, app-only) is the seam with the app's behaviour: held until seen through `SeenValue` (or `holdsUntilSeen: false` inside a caller's own), filled under `.motionAwareAnimation(.goalFill)` (or the scene's timing), and the coin pops on `goalReachedPop` when the goal is reached. A seam cannot print a figure, so each call site shows the percentage as visible text in its own combined VoiceOver element, as the ring used to inside itself.

#### Typography

Every piece of text takes one of twelve `PocketTextStyle` roles through `Font.pocket(_:size:)` (`Support/Theme.swift`), which owns the
role table and the mapping from the system text styles (`.title3`, `.subheadline`, `.caption`, ...) to a role; follow it when converting a screen.
Titles and amounts are Bricolage Grotesque; everything else is the system font (SF Pro) through `Font.system(_:weight:)`, so Dynamic Type works as it
always has. "System" sizes are the text style's default size.

| Role | Face (Latin) | Size | Scales like | Use |
|---|---|---|---|---|
| `displayAmount` | Bricolage Grotesque Bold | 58 | largeTitle | The Home hero figure; `AmountText` and `.pocket(.displayAmount, size:)` |
| `heroAmount` | Bricolage Grotesque Bold | 40 | largeTitle | The big money figure; `.pocket(.heroAmount, size:)` also draws fixed-size glyph text (keypad digits, monograms) |
| `screenTitle` | Bricolage Grotesque Bold | 28 | title | A screen's headline: onboarding, empty states |
| `sectionTitle` | Bricolage Grotesque Bold | 22 | title2 | A section header |
| `cardTitle` | Bricolage Grotesque SemiBold | 18 | headline | The title of a card or sheet block |
| `rowTitle` | System semibold | 15 | subheadline | A row's name, a button label |
| `body` | System regular | 15 | subheadline | Running text, field text |
| `bodySmall` | System regular | 13 | footnote | Secondary lines, footers, hints |
| `bodySmallStrong` | System semibold | 13 | footnote | A chip, a badge, a short emphasised label; `pocketLabel()` |
| `rowAmount` | System semibold, `monospacedDigit()` | 15 | subheadline | A money amount in a row |
| `meta` | System regular | 13 | footnote | Dates, counts next to a row |
| `microLabel` | System semibold | 12 | caption | A small label inside a chip |

| System style | Role |
|---|---|
| `.largeTitle`, `.title` | `screenTitle` (a money figure: `heroAmount` with a size) |
| `.title2`, `.title3` | `sectionTitle` on a page, `cardTitle` heading a card |
| `.headline` | `cardTitle` (a row's name: `rowTitle`) |
| `.body`, `.callout`, `.subheadline` | `body` |
| `.body`/`.subheadline` + medium or semibold | `rowTitle` (medium on body text: `body`) |
| `.footnote` | `bodySmall`; semibold: `bodySmallStrong` |
| `.caption` | `bodySmall` for a sentence, `meta` for a date, count or number; medium/semibold/bold: `bodySmallStrong` |
| `.caption2` | `microLabel` |
| `.monospacedDigit()` on an amount | `rowAmount` (big figures: `AmountText`) |
| `.system(size:)` on a `Text` | nearest role by size |
| `.fontWeight`, `.bold()`, `.fontDesign` on a role | dropped, the role owns its weight |
| `.system(size:)` / a style on an `Image(systemName:)` | stays, it is an icon size |

Russian and Ukrainian: Bricolage Grotesque has no Cyrillic, so `PocketTypography.face(_:cyrillic:)` moves the three title roles (`screenTitle`,
`sectionTitle`, `cardTitle`) to the system font (title bold, title2 bold, headline), and `heroAmount` and `displayAmount` stay on Bricolage, because
a figure is digits and a symbol (₴, ₽, zł), which it has. The language is read once from `Bundle.main.preferredLocalizations`, so a change applies at
the next launch. Bricolage is one variable font (axes opsz 12-96, wght 200-800, wdth 75-100) with seven named instances; a role is looked up by
PostScript name (`BricolageGrotesque-96ptExtraBold_<Weight>`, Regular through ExtraBold; `UIFont` and `Font.custom` match only these, not a shorter `BricolageGrotesque-Bold`), which also serves `UIFont`. A lookup by name keeps the optical size at 14
at every point size, so a caller that passes an explicit size (`.pocket(.heroAmount, size:)`, `.pocket(.displayAmount, size:)`, `AmountText`) goes
through `PocketFonts.variableFont(weight:size:)`, a descriptor with `opsz` set to the size (clamped to 12-96) and `wght` to the weight, wrapped with
`Font(ctFont)` at that fixed size. Without a size the role is `Font.custom(_:size:relativeTo:)` and keeps opsz 14, which is accepted for titles.
`AmountText` tightens its figure by -0.03 em from 56 pt up and -0.02 em from 26 to 55 pt, and takes its weight as a `wght` value (400 to 800), so no
`.weight(...)` goes on top of it. `.monospacedDigit()` on a figure built this way is not verified to change Bricolage's digit widths.

`pocketDefaultFont()` (applied once on the app's root `Group`) makes `.pocket(.body)` the default font, so a `Button` label, `TextField`, `Toggle`,
`Picker` row or plain `Text` that sets nothing is not system font. It does not reach what the system draws itself (navigation titles, alerts,
confirmation dialogs, menus, date pickers), SF Symbols, or the widgets. UIKit chrome is set once in `Support/PocketAppearance.swift`
(navigation bar title attributes, bar buttons), from `PocketAppDelegate`'s did-finish-launching and never from the `App`'s `init` (a `UIFont`
made there, before UIKit is up, turned the app's tint and `Color.accentColor` system blue); alert and menu text has no public font hook and stays system.

The widget bundles Bricolage (the file joins the widget target through the same exception set as the shared Swift files, and the
widget's Info.plist lists them in `UIAppFonts`; `BudgetWidgetsBundle.init` also calls `PocketFonts.register()`). `Support/PocketFonts.swift` and
`Support/Theme.swift` are both compiled by the widget. A face that fails to load leaves the system font, never a failed widget.

### Root navigation: the system tab bar

`RootView` is the system `TabView` (Liquid Glass on iOS 26) bound to `router.selectedTab`, with five equal `Tab`s: Home (`house`), Plan (`target`),
Add (`plus.circle.fill`), Spending (`receipt`) and Profile (`person`), titled by the existing catalog keys. It is tinted with `Color.pocketAccent`, so the
selected tab reads in the accent and the others in the system grey (the Add icon is not kept in the accent when unselected: the system colours a tab's
label itself). The bar is always visible (no `tabBarMinimizeBehavior`) and has no `UITabBarAppearance` overrides.
The selection is still `AppRouter.selectedTab`, so deep links, widget links and `-PocketOpenTab` work unchanged. `TabView` keeps each tab's content (and so its scroll
position and navigation path) across a switch, and each tab's `.toastHost(isActive:)` (the Add tab's is inside `AddEntryView`) is active only while that tab is selected, so there is one banner.
The system bar gives every scrolling screen its bottom inset, so no screen adds clearance of its own. The earlier custom bar (a raised "+", `PocketTabBar`)
needed `tabBarClearance()`, `TabBarClearanceRow` and a measured environment value to keep the last content clear of it; all of that was removed with it
(Ignacy, 2026-11-25). A new scrolling screen needs nothing; if one is seen ending under the bar, fix that screen (for example with
`.contentMargins(.bottom, …, for: .scrollContent)`) rather than restoring the mechanism.

### Pushed screens: the system navigation bar

Every screen pushed on a tab's `NavigationStack` uses the system bar: Settings and its sub-screens (Currency, Language), Budget method, Categories,
Price updates, Notifications, Privacy policy, Connected brokers, Income history, Category limits, Bills (and Subscriptions) and Net worth. Each sets
`.navigationTitle(_:)` with `.navigationBarTitleDisplayMode(.inline)` (a centred title and the system's glass back button), puts its actions in a
`ToolbarItem` (Bills and Net worth: trailing) and ends with `.scrollEdgeEffectStyle(.soft, for: .top)`, so the content fades under the bar. Only the Home
root hides the bar (`.toolbar(.hidden, for: .navigationBar)`) and draws its own date row. The custom header that came before (`pocketHeader`,
`Support/PocketHeader.swift`) is gone, and so is what kept its swipe back working (`PopGestureKeeper`, a retroactive gesture delegate): the system supplies
Back, its label and the edge swipe, and a new pushed screen sets the three modifiers and nothing else. `PocketAppearance` sets the bar's title fonts
(`cardTitle` for the inline title, `screenTitle` for a large one, both in the Pocket ink) and the bar buttons' font through the UIKit appearance proxies;
it installs no `UINavigationBarAppearance`, so the glass stays the system's.

### Add: type, pick, then Record

`AddEntryView` shows the amount, the day and note chips, and the category, income-source or Save chips. A tap on a chip only picks it; the
Record button saves the typed amount under the pick (`recordTapped` → `saveExpense(in:)` / `saveIncome(from:)` / `saveMoney(to:)`). With nothing picked it files under the category ringed for the note (asked
again from the current rules on Record), and with nothing ringed either it says
"Choose a category" ("Choose an income source" in Income mode, "Choose where the money goes." in Save mode). A widget `?category=` link preselects its chip instead of saving.

**Fixed keypad.** The keypad tray and Record are pinned in the bottom `safeAreaInset` (`pinnedBottom`), outside the ScrollView, so they sit at the same
height in all three modes and don't follow the grid, the repeat chips, the next-income chip or a typed amount; only the column above scrolls, and only when it
doesn't fit. At accessibility sizes only Record is pinned and the keypad scrolls inline. Both leave while the note field is focused. Record keeps
`recordClearance` (12 pt) above the system tab bar: the safe area already ends at the bar's top, so this is only breathing room (it covers Record's 2 pt hard edge).
Inside the column the title and the mode switch stay at the top, and a `Spacer` after the switch takes the spare height, so the amount,
day and note and the grid sit right above the keypad, within a thumb's reach (Ignacy, 2026-11-25). The amount therefore moves a little
when a mode's grid is taller or shorter. Motion (Ignacy, 2026-11-25): keys and the tactile buttons press in about 120 ms
(`.snappy(duration: 0.12)`), the mode switch's accent pill slides between segments (`matchedGeometryEffect`, as does `PocketSegmented`'s), a `BlinkingCaret` marks where the amount is typed (here and in `CurrencyAmountField`), and a toast
leaves in 0.13 s, faster than it arrives (`ToastHost`); under Reduce Motion nothing here moves (the toast fades, see below).

**Motions are held until seen** (`SeenValue`, 2026-11-27). A save happens on the Add tab, so Home's tile amounts and every `GoalSeam` used to change off screen and never visibly move. On appearing, each
now draws the value it last showed for 0.35 s and then the live one; the live value is the default, so a figure can't stay stale, and under Reduce Motion or VoiceOver it is drawn at once. An achievement toast's message also fades in 0.26 s after its icon starts to pop.

**A tab switch counts as seeing** (2026-11-28). `RootView` builds every tab once and only hides it, so `onAppear` doesn't fire when a tab is selected again. It sets the `isTabSelected` environment value on each tab's content, and `SeenValue` replays on `onChange` of it as well as on appear (the same two steps: draw the last shown value, then the live one). The goal-reached pulse and pop (below) also wait for it, so nothing plays on a hidden tab.

**Shared motion pieces** (`Support/Motion.swift`, app-only, 2026-11-28). Plan tab, Goals and Net worth use these instead of local animations; each stands still or crossfades under Reduce Motion, and the haptics stay.
- `rollingNumber(_:)` rolls a figure's digits when it changes (`.contentTransition(.numericText())`); under Reduce Motion the figure swaps at once.
- `pocketInsert` (`AnyTransition`, with `pocketInsert(delay:)` and `.pocketInsertReduced`; `View.pocketInsertTransition()` and `pocketInsertTransition(index:step:)`) is for a section or row that appears after a change: it fades in and rises 8 pt over 0.25 s ease-out and leaves in 0.15 s ease-in. The stagger stops at the 7th row. Under Reduce Motion it is a crossfade.
- `PressableRowStyle` dips a tapped row, as `PressableCardStyle` (`Theme.swift`, now only the Plan tab's main goal card) does for a card. Home's goal figures and its tappable summary cells use the row style. The pill styles (`PillButtonStyle`, `AccentPillStyle`) animate their press dim over 0.12 s.
- `Animation.settle` (`Theme.swift`) is `motionAwareAnimation`'s default: a critically damped spring (response 0.3, damping 1) that arrives in about 0.3 s with no overshoot. It replaced a bare `.snappy` for state changes (a value swapping, a row appearing, a toggle's content), which bounced and took twice as long. `.snappy` stays for the 0.12 s press feedback, the deliberate pill bounces (`.snappy(duration: 0.22, extraBounce: 0.1)` on the Add tab's mode switch and `PocketSegmented`), the achievement icon's landing and two onboarding scene elements.
- `selectionSquash(trigger:)` is the chip squash (220 ms: wide and low, then tall and narrow, then settled). It goes on the chip's background shape only, never on the label, so text does not squash (`AddChoiceChip`, the goal editor's preset pills). Bump the trigger on a selection, not a deselection.
- `zoomDestination(sourceID:in:)` grows a card into its screen (`navigationTransition(.zoom)`; the card carries `matchedTransitionSource` with the same id and namespace, and both share one `NavigationStack`). Used by the Plan tab's goal cards (the main goal card and the other goals' rows) into `GoalDetailView`, and by the Spending hub's Bills card into Bills (the hub's other cards are sources with no zoom destination). Under Reduce Motion the destination keeps the system's plain push.
- `GoalCrossing.crossedGoal(from:to:)` says whether a fraction went from under 1 to 1 or more. `goalReachedTracking(fraction:pulse:)` and `goalReachedPop(trigger:)` use it: a success haptic, a pop of the seam's coin and of the badge to 1.15. They fire only while the view is on screen and its tab is selected, and nothing moves under Reduce Motion. `Haptics.success()` ignores a second call within about a second, because a save that reaches a goal used to fire two.
- `validationShake(trigger:)` is the Add tab's 300 ms shake with a warning haptic, for any new screen that refuses an input (`ContributionSheet`'s Save).

**Reduce Motion fades** (Ignacy, 2026-11-26). Under Reduce Motion nothing moves, but five changes of colour or opacity crossfade over 0.2 s (`Animation.reducedFade`, passed as `motionAwareAnimation`'s `reduced`
argument or used directly) instead of blinking: the toast's arrival (it leaves in 0.13 s), the empty-amount red flash, the green Record and its check, the Achievements badges (all together, no rise or stagger) and the
fill and inks of the checklist's next step. `reduced` is only for colour and opacity: a change that moves or resizes anything keeps the default `nil`.

**Five small motions** (Ignacy, 2026-11-25), each standing still under Reduce Motion. A Record tap with no amount (with nothing picked the toast still says "Choose a category", and the amount shakes too) shakes the amount three times in 300 ms and
flashes it `pocketDanger` for 0.4 s (`rejectEmptyAmount`; the flash is a colour change, not motion, so under Reduce Motion it stays and fades in and out; typing clears it at once). A save that lands turns Record
`pocketSuccess` for 0.9 s with a check that draws in (`RecordCheckmark`, `symbolEffect(.drawOn)`; under Reduce Motion it fades in with the button's colour), and `finish()` animates only the
clearing of the amount (`contentTransition(.numericText())`), so typed digits stay instant. A chip that becomes selected squashes for 220 ms (`selectionSquash` on `AddChoiceChip`'s background shape, so its text stays put; keyed on selection, never on deselection).
Home's four numbers and the hero's amount roll their digits when the figure changes (`HomeSummaryCell` and `GoalHeroCard`, not `AmountText`, which the widget and every row also use). An achievement toast
(`ToastCenter.Toast.celebrates`, set by `AchievementToast`) pops its icon to 1.18x and bursts a ring of eight dots from it (`ToastIcon`, an overlay hidden from VoiceOver).

**Four more motions** (Ignacy, 2026-11-25), none of which moves under Reduce Motion. The toast's drag follows a pull up one to one and stretches like a rubber band on a pull down (mirrored for a low toast; `ToastCard.cardOffset`,
`(1 - 1 / (d * 0.55 / 120 + 1)) * 120`, so it never passes 120 pt), and a release that is not a flick springs it back (`.spring(duration: 0.4, bounce: 0.2)`, started when the finger lifts or the system cancels the drag); under Reduce Motion a pull
the wrong way moves nothing and the release snaps. `dragOffset` is a plain `@State` rather than a `GestureState`, because a flick has to carry on from where the finger let go. A flick is decided
by `predictedEndTranslation`, not by distance: at least 10 pt of travel toward the edge and a predicted end more than 50 pt toward it, so a short quick flick counts and a slow drag that stops short does not
(up at the top, down for a low toast). It leaves at the finger's speed (`interpolatingSpring` seeded with the release velocity, about 0.2 s, to roughly 240 pt from its resting place) and is dismissed when it
lands; the entry is the host's `.settle` (about 0.3 s) and any other dismissal fades out in 0.13 s. A second flick during the exit does nothing (`isLeaving`). Under Reduce Motion the flick dismisses at once and the host
fades the toast where it stands. The Achievements badges come in once, when the screen first appears: each fades and rises 10 pt over 260 ms ease-out, 40 ms
after the one before it, the index stopping at 7 (`BadgeEntrance`, keyed on the screen's `hasRevealed` flag, so cells that `LazyVGrid` builds later while scrolling are plain). A goal's seam
(`GoalSeam`, on Home, the Plan tab, onboarding and the goal screen) fills with `Animation.goalFill`, a spring (response 0.5, damping 0.8) that overshoots a little and settles; the coin stops at the seam's end (`SeamGeometry.coinCenterX`) and the fill never passes it, and the progress math is untouched. On Home's setup checklist the first open row is filled with `pocketAccent` (`pocketOnAccent` text and icon) and carries the caption "Next step" above its
title, so the standout is in words as well as colour, and VoiceOver reads it as part of the row; it is a row fill at the row's own size, so the goal hero stays the dominant element.

**Coin to the Plan tab.** After a savings save (`finishContribution`, so also the "Add money" sheet's, 600 ms later, once the sheet has left) a drawn coin
flies from Record's centre to the Plan item of the tab bar in 450 ms (across ease-out, down ease-in with a rise of about 70 pt, shrinking to 0.7, fading in the
last 8%), then a faint ring pulses where it landed. `AddEntryView` calls `AppRouter.throwCoin(from:)`; `CoinFlightOverlay` (`App/RootView.swift`, on the `TabView`
so it is above the bar) listens on an `AsyncStream`, keeps the flight in its own `@State`, draws it and clears it. Not an observed router
property: SwiftUI counted the overlay's read of one as `RootView`'s, so each coin rebuilt every tab in the frame of Record's green check. The system bar exposes no item frame, so `CoinPath.planTab` estimates it from the window: five equal slots
inside 25 pt side insets, 59 pt above the bottom edge. A change to the tabs or their order must change it. The overlay takes no taps and is hidden from
VoiceOver, and nothing is drawn under Reduce Motion or VoiceOver. The Plan item itself doesn't bounce.

**Three modes.** `AppRouter.EntryKind` is `.expense`, `.income` or `.save`, and the switch reads Expense | Income | Save money (the key "Save" is
the form button and translates as one, so the mode has its own). `QuickAddKind`, which the widget compiles, stays Expense and Income. `AppRouter.swift`
is compiled by the widget, so the router holds only plain state: `selectEntryKind(_:)` (the switch), `presentNewEntry(_:)` (links and buttons, which set
`entryCameFromLink`) and `finishEntry()`.

**Staying on the tab (Step 14).** A save no longer goes to Home. `finishEntry()` keeps `selectedTab = .add`, clears the link's category key and puts
the mode back to Expense only when a link or button chose it (`entryCameFromLink`); a mode picked on the switch is kept, so three savings in a row need
one switch. The view empties the amount and note and the picks (so a run of entries doesn't quietly reuse one category) and keeps the day. The
`SaveLatch` is handed back on appear, when the tab is selected, and **when the amount goes from nothing to something** (`SaveLatch.handBack`), because the tab
now outlives each save; the claimed check still comes before the pick and amount checks, so the second tap of a double tap is silent and never replaces
the "Added · Undo" toast. Each save ends with `try? context.save()`, so the widget refreshes.

**Undo for all three.** Expense and contribution Undo is `EntrySaver.undoExpense` (the row goes, and with it the goal's progress and the item's value,
which are derived from it; a contribution's Undo also re-records the day's net-worth snapshot). Income Undo is new: `saveIncome` also moves
`plan.nextExpectedIncomeDate` for an irregular earner, so the view keeps the old date and whether the save moved it, `EntrySaver.undoIncome` restores it,
and the toast closure reschedules the payday reminder. The closures capture the context and plain values, never the view. The achievement check
runs about a second after every `didSave`, so its unlock toast goes through `ToastCenter.presentWhenFree`: while the toast up carries an action it waits, and it shows
when that toast is dismissed, performed or expires (one held toast per clear). Saving leaves the Add tab's day as picked until the tab is left (`day = .today` in its `selectedTab` hook).

**Save mode** (`Features/Add/SaveGrid.swift`, `SaveTargets.swift`). The grid lists the main goal, the other goals, own items (`GoalDestinations.isManual`, not
debts) and debts with something left ("Pay off: %@"), each as icon, name and either a thin bar (a goal with a target: `GoalProgress.status`, the same inputs
as the Plan tab) or its balance (an item has no target, so no bar is invented; a goal with no target yet shows its kind). A tap picks a `SaveTarget`
(`.goal(id)` or `.item(id)`); **Record** looks it up again (`SaveTargets.resolve`) and calls `EntrySaver.saveContribution`, so the expense is tagged with `goalID` and
`netWorthItemID` like "Add money" on a goal (the plan's "one tap saves" became select-then-Record, like every other chip). The toast is "Saved %@ · %@" with Undo.
The cells are built from plain values in `.task(id:)`, keyed on the goals, items and moved-money rows, because a goal's progress reads every expense and
the tab redraws on each key press. The empty state is "Add a goal or a savings account first" with a "New goal" button.
**A goal with no destination** (`GoalDestinations.needsChoice`: a destination is required, `isRequired`, and none is preselected, `preselected`, which are
the rules `ContributionSheet` already used) opens that sheet from Record, with the typed amount and note; it hands its expense back through `onSaved` for the
toast and the reset. A save-for goal with no item of its own saves against the goal alone. No latch is claimed when the sheet opens.

**Repeat chips and ranking.** In Expense mode `QuickRepeat.suggestions(expenses:today:calendar:)` (pure) returns up to 3 (folded note, amount, category)
combinations from the last 60 days that occur at least twice, most frequent first and most recent among equals. It skips bill payments, empty notes, rows
with `goalID` or `netWorthItemID`, and rows with no live category; the view also drops other currencies. A tap fills the amount, note and category (it
doesn't save; Record does). The row only fades while an amount is typed and keeps its height, so the keypad doesn't slide under the finger that pressed the
first digit. `QuickCategories.ranked` also leaves out moved-money rows, and its result and the repeat chips live in `@State`, rebuilt by `.task(id:)` keyed on
the 60 days' expense count, the pinned category id and the live categories; until the first run the chips are computed inline. The note suggester runs in
`.onChange(of: note)` and keeps only the category id.

### Accessibility conventions

`docs/accessibility-nutrition-labels.md` says which Accessibility Nutrition Labels the app claims and why; keep it true
when a screen changes. Animations go through `motionAwareAnimation(_:value:)` (Theme.swift) or check
`accessibilityReduceMotion` themselves, because every animation in the app is decoration. `RoundIcon` is hidden from
VoiceOver, and so is any symbol whose meaning the text next to it already carries; rows combine into one element.
Side-by-side layouts switch to a stack when `dynamicTypeSize.isAccessibilitySize` (`AnyLayout`, or `CardHeaderRow` for a
card title with a pill button), so an amount never wraps mid-number. `AmountText`, `RoundIcon` and
`CircleIconButtonStyle` scale with `@ScaledMetric`, capped; `minimumScaleFactor` is for the big numbers only. Amounts
on bill rows and Coming up cards are capped at `accessibility3`, and the Mark as paid circle at `xxxLarge`, with
`.dynamicTypeSize(...)`. Colour never carries meaning alone: overdue gets an icon, and the donut prints its percentages
under Differentiate Without Color.
