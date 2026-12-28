# Pocket, goals first: the rethink, step by step

## Progress

Each session ticks its step here when the step is verified and handed off (`session-handoff`). A line below is
the step's heading without its `[model]` tag, and its box agrees with the step's **Status** line. Done steps come
first, then the open ones in the order to do them. Release 1 ships without bank sync, so Steps 17–20 and what
depends on them come last.

**Done**

- [x] Step 0 · Before the first session
- [x] Step 1 · Settings: remove the DEBUG section
- [x] Step 2 · Five tabs and the Spending hub
- [x] Step 3 · Schema for goals, net worth, achievements and connections
- [x] Step 4 · CSV backup carries the new data
- [x] Step 5 · Spending estimate: learns real monthly needs and wants
- [x] Step 6 · Net worth, goal progress, projections and the smart split
- [x] Step 7 · Net worth screens for typed items and debts
- [x] Step 8 · Holdings with live prices
- [x] Step 9 · Goals: create, edit, add money
- [x] Step 10 · The Plan tab
- [x] Step 11 · Home: goal hero and the money summary
- [x] Step 12 · Setup checklist on Home
- [x] Step 13 · Achievements and streaks
  - [x] 13a · Streaks
  - [x] 13b · Catalog and engine
  - [x] 13c · Unlocking and screens
- [x] Step 14 · Add tab: Save mode and faster logging
- [x] Step 15 · Onboarding, four screens: three problem scenes, then the currency with the privacy points
- [x] Step 16 · Profile for freelancers and business owners, and income reminders
- [x] Step 21 · Brokers and exchanges with read-only keys
- [x] Step 22 · Optional: Apple Pay taps logged instantly
- [x] Step 27a · Docs pass, privacy sync and sample data
- [x] Step 13.5 · Extra: the Neo-Tactile design across the app

**Open, Release 1 (no bank sync), in this order**

- [x] Step 13.6 · Audit fixes: the R6 triage, then the open P2 findings
- [x] Step 26 · Optional: Goal widget
- [x] Step 24 · Optional: insights that work on every iPhone
- [x] Step 25 · Optional: Apple Intelligence wording on supported iPhones (needs Step 24)
- [ ] Step 27b · Screenshots and sample CSV after the design (deferred until a paid account; see "Friends build")
- [ ] Step 27.5 · Release 1 (no bank sync) (only "On a real iPhone" is in scope now; the rest waits for a paid account)
- [ ] Step 28a · Regression for release 1 (the device items are in scope now)

**Friends build (Ignacy's decision, 2026-11-13).** For now Pocket is installed from Ignacy's Mac onto a few phones with
a free Apple account: no paid Developer Program, no TestFlight, no App Store. Everything that exists only for the store
(screenshots, the listing, the privacy label, version numbers, export compliance, enrolment, submission, the price-source
and organization-account questions) is deferred until a paid account. What stays in scope is that the app works on a real
iPhone: the "On a real iPhone" list of Step 27.5 and the device items of Step 28a. How to install is in "Friends build:
installing with a free account", after Step 28a.

**Open, bank sync (deferred to the end, Ignacy's decision)**

- [ ] Step 17 · Bank sync groundwork
- [ ] Step 18 · Bank relay server
- [ ] Step 19 · Connect a bank in the app
- [ ] Step 20 · Bank sync engine: import, de-duplicate, pay bills, review
- [ ] Step 23 · Optional: bank statement import, a fallback for banks not covered (needs Step 20)
- [ ] Step 27c · Privacy policy and App Privacy label after bank sync
- [ ] Step 28b · Regression with bank sync


## Context

Today Pocket answers one question: "how much can I safely spend per day until payday?" Ignacy wants it built
around **the goal the person is working toward**:
- a safety net of N months of spending;
- a net-worth target (2,000 / 20,000 / 200,000 zł, or the same in the chosen currency);
- paying off debts;
- saving for something (a holiday, a big yearly bill).

The daily number stays, but as one tile, not the hero. The app should also **fill itself in**: from the bank,
from brokers and from live prices, so typing becomes the exception. The bank part comes last: Release 1 ships
without bank sync.

Decisions made with Ignacy in this session:

1. **Five tabs:** Home · Plan · + (expense or income) · **Spending** · Profile.
   - Spending is one calm hub: a History card (the latest expenses, then the full list), a Bills card and a
     Subscriptions card, each opening its own screen.
2. **Home** shows the main goal and a highly visual summary:
   - upcoming bills and subscriptions;
   - spent in the last 7 days;
   - saved;
   - free to spend on wants;
   - what's left to pay, which falls as bills are paid. Paying a 200 zł electricity bill lowers "to pay" by 200.
3. **The app learns.** It averages real spending (needs vs wants) and suggests a split. Ignacy's example:
   income 5,000, needs 2,000, so of the 3,000 left, 1,500 goes to fun and 1,500 to the goal.
4. **Plan tab:** goals (holiday, a bill to save for, …), what to do each month to reach them, and net worth.
5. **Net worth with live prices:**
   - Add gold, silver, stocks, ETFs and crypto with quantity, price paid and date bought.
   - Prices refresh on an interval: default 4 h; Settings offers 15 min, 1 h, 4 h, 1 day or only by hand.
   - **The last price is always kept and shown** when offline or when the source is down.
   - Stock and ETF prices come from **Yahoo Finance for now**. Ignacy accepted the terms risk for a small user
     base; Appendix B has the details.
6. **Achievements, like a game, collected in Profile:**
   - safety-net months (1, 3, 6, 12, 24, …);
   - logging streaks (7, 14, 30, 60, 100, 200, 365, 730 days);
   - more with real financial meaning (Appendix C).
7. **Irregular income:** Profile asks "How do you get your money?", and optional reminders come the day before
   and the day after the usual income day, if it isn't logged yet.
8. **Onboarding: four screens at most.** Three problem scenes (spending, bills, saving), then the currency with the
   privacy points; it asks for no numbers. Everything else becomes a checklist on Home.
9. **Bank sync, automatic and opt-in** (deferred to the end, Steps 17–20; Release 1 ships without it).
   - Through a licensed open-banking provider and a tiny Pocket relay that stores nothing.
   - Users who connect a bank accept a reworded promise: "calculated on your iPhone, never stored by us".
   - Users who don't connect keep "nothing leaves your iPhone".
   - Law (PSD2) requires a consent in the bank's app every 180 days; nothing else needs the user.
10. **Brokers and exchanges** connect with read-only API keys (Trading 212, Binance, Kraken, Coinbase), with
    an Apple-simple setup. XTB closed its API in March 2025, so XTB holdings are added by hand and priced live.
11. **Settings:** the DEBUG section goes. **The Add tab** gets faster and Apple-quality.
12. **On-device AI:** an assessment only (Appendix A). **The look:** the app first kept its design, then Ignacy
    supplied reference designs, and Step 13.5 brings the Neo-Tactile design into the whole app.
13. Execution by **Haiku 5.5 or Sonnet 5.5**, so every step is self-contained and ends with tests.

---

## How to run this plan (read before every step)

1. **One step per session.** Read CLAUDE.md, CLAUDE.local.md, the `docs/architecture.md` sections the step
   names, and the step itself. Build nothing from a later step.
2. **Model per step.** Each step is tagged **[Haiku]**, **[Sonnet]** or **[Sonnet, high effort]**.
   - CLAUDE.md sends schema work and money math to the `architect` agent, which runs Opus. To avoid Opus, run
     those steps in the main Sonnet session at high effort; the step text is written to be enough.
   - **[Ignacy]** steps are business work, not code.
3. **Inside a step:**
   1. Code.
   2. Tests.
   3. `reviewer` on the diff.
   4. One `verifier`: build, then the step's suites, then the full suite.
   5. Fix what they found.
   6. Update `docs/architecture.md`, and `docs/accessibility-nutrition-labels.md` if a screen changed.
   7. Propose a commit message.
   8. Mark the step done in `docs/plan-goals-first.md`: tick its line in Progress, set its **Status** line to Done,
      and shrink its text to a short entry like the finished steps (the heading, the commit, the architecture.md
      section).
   9. **Run the `session-handoff` skill. Every step ends this way, with no exceptions, Step 0 and Step 1
      included.** Its "Pick up here" line names the next step (each step's **Handoff** line says which). Then
      tell Ignacy to open a new session for it.

   Ignacy makes every commit, push and deploy.
4. **The app builds and every test passes at the end of every step.** Never leave a schema half done.
5. **Commands** (quote the path; never use parallel testing):

```bash
xcodebuild -scheme "Budget by S2G" -destination 'platform=iOS Simulator,name=iPhone 17' build
xcodebuild -scheme "Budget by S2G" -destination 'platform=iOS Simulator,name=iPhone 17' -parallel-testing-enabled NO test
xcodebuild -scheme "Budget by S2G" -destination 'platform=iOS Simulator,name=iPhone 17' -parallel-testing-enabled NO test -only-testing:"Budget by S2GTests/SpendingEstimateTests"
```

   - A passing run ends with `Test run with N tests in M suites passed`.
   - A single test needs the trailing `()`.
   - If a run stalls before any test reports, kill it, run `xcrun simctl shutdown all`, and retry.
   - Prefer the `xcode-tools` MCP commands when the session has them.
6. **Simulator check.** Every UI step ends with a screenshot through the iOS Simulator tool, compared with the
   step's "Check in the simulator" list.
   - Launch with `-PocketOpenTab <tab>`. It's DEBUG only. After Step 2 the values are `home`, `plan`, `add`,
     `spending`, `bills`, `subscriptions`, `profile`, `settings`.
   - Use Polish data with diacritics ("Prąd", "Pizza") as well as English.
7. **Ignore `.claude/worktrees/`** in every grep. It's an old copy of the repo.

### Rules that cause bugs when missed (CLAUDE.md, plus the ones this plan adds)

- **Money:** `Int` minor units plus `currencyCode`, with a `Decimal` accessor through `Money`.
  - Display with `Decimal.currencyText(_:)`, never `.formatted(.currency…)`.
  - The only exceptions, both on `NetWorthItem`: unit prices are stored as `…E6` (millionths of the major unit,
    because a coin can cost under one grosz) and quantities as `…E8`. Both go through `Money.scaledInt` /
    `Money.decimal(fromScaled:decimals:)` (Step 3).
  - Never store `Double` or `Decimal`.
- **Schema:** CloudKit-compatible. Every stored property has a default, relationships are optional, and enums
  are stored as raw `String`.
  - Never rename or remove a stored property or a model class.
  - Every `@Model` goes in `Models/AppSchema.swift` **and** the widget's file list in `project.pbxproj`
    (`PBXFileSystemSynchronizedBuildFileExceptionSet`, ~lines 50–82).
- **The widget compiles `Models/`.** Model files carry no user-facing strings. Display names of new enums go in
  app-only files, the way `SubscriptionReminders` keeps its labels in Settings.
- **Secrets never go in SwiftData or CSV.** Bank connection tokens and broker API keys live only in the
  Keychain (`Support/Keychain.swift`, built in Step 21), as this-device-only items.
- **One source per number:**

  | Number | Comes only from |
  |---|---|
  | Safe-to-spend, the cycle | `BudgetSnapshot.make` (`bucket(of:)`, `countsAsSpending`) |
  | Net worth | `NetWorthMath` |
  | Goal progress | `GoalProgress` |
  | The spending average | `SpendingEstimate` |
  | Income baseline | `IncomeEstimate` |
  | Prices | `PriceRefresher` |
  | Bank imports | `BankSyncEngine` |

- **Bills become spending only through `BillPayment`** (`markPaid`, `pay`, and Step 20's `adopt`). "Varies"
  bills are never logged as 0.
- **No amounts on the lock screen:**
  - notification text carries none;
  - every widget amount is `.privacySensitive()`;
  - Shortcuts dialogs carry none.
- **One `AllocationPlan`.** Budget flags live on the plan. `UserDefaults` holds only Theme, Language, the
  onboarding draft and the record of sent reminders (bill ids and due days).
- **Seeded categories by key** (`SeedData.category(forKey:in:)`). Money moved to goals uses
  `"savingsTransfer"`.
- **Views:**
  - No view models, no Combine.
  - A runtime-predicate `@Query` is built in `init`.
  - Styling comes from `Support/Theme.swift`.
  - `motionAwareAnimation`.
  - **No red/green judgement colours**, and colour never carries meaning alone.
  - Dynamic Type works up to the AX sizes.
  - VoiceOver labels are combined per row.
- **One-shot saves** claim a `SaveLatch` (no `.disabled`). Toast actions capture the `ModelContext` and plain
  values only.
- **Previews:** `.modelContainer(PreviewData.container)`, plus `.environment(AppRouter())` and
  `.environment(ToastCenter())` when the view reads them.
- **Tests:** Swift Testing. Build your own container, never `mainContext`:
  `let container = try ModelContainer(for: AppSchema.schema, configurations: ModelConfiguration(isStoredInMemoryOnly: true)); let context = ModelContext(container)`.
  Pass a fixed `today` and a Gregorian `Calendar` with a fixed time zone to every date function.

### Localization recipe (every new user-facing string)

- **Every new key needs `pl`, `ru` and `uk`**, state `translated`.
- **Gender-neutral:** the informal second person (ty / ты / ти), present tense or imperative, never a gendered
  past tense ("zapisałeś" ✗). Bills are «Rachunki» / «Платежи» / «Платежі».
- **Plurals** need one/few/many/other for pl, ru and uk. Copy the structure of `"%lld bills"`.
- **Reuse existing keys:** "See All" already exists.
- **Brand and attribution text** ("Powered by CoinGecko", provider names) uses `Text(verbatim:)`, so it needs no
  translation; NBP's credit is the localized "Source: NBP" (Ignacy, 2026-11-13: it read Polish in English).
- **`xcodebuild` doesn't sync catalogs.** Edit the JSON with this script, run from the repo root:

```python
import json
path = "Budget by S2G/Resources/Localizable.xcstrings"
data = json.load(open(path, encoding="utf-8"))
def unit(v): return {"stringUnit": {"state": "translated", "value": v}}
new = {  # English key: (pl, ru, uk)
    "Spending": ("Wydatki", "Расходы", "Витрати"),
}
for key, (pl, ru, uk) in new.items():
    assert key not in data["strings"], key
    data["strings"][key] = {"localizations": {"pl": unit(pl), "ru": unit(ru), "uk": unit(uk)}}
open(path, "w", encoding="utf-8").write(json.dumps(data, indent=2, separators=(",", " : "), ensure_ascii=False))
```

- **No trailing newline.** Key order doesn't matter, because Xcode re-sorts on its next IDE build.
- **Add a bundle test for new keys.** The catalog tests only check keys already *in* the catalog. Pattern:
  `AppSectionStringTests`, `AppLanguageTests.swift:158`, which resolves the step's keys in the `pl`, `ru` and
  `uk` bundles. Without it, a literal that never reached the catalog ships in English with every test green.
- **Remove what nothing uses any more:** grep `"<key>"` under `Budget by S2G/` first.
- A string in a file the widget compiles also goes in `Budget Widgets/Localizable.xcstrings`.

### Glossary (keep these words the same everywhere)

| English | Polish | Russian | Ukrainian |
|---|---|---|---|
| Plan (tab) | Plan | План | План |
| Spending (tab) | Wydatki | Расходы | Витрати |
| History (card on Spending) | Historia | История | Історія |
| Bills / Subscriptions | Rachunki / Subskrypcje | Платежи / Подписки | Платежі / Підписки |
| To pay | Do zapłaty | К оплате | До сплати |
| Goal / Main goal | Cel / Główny cel | Цель / Главная цель | Ціль / Головна ціль |
| Safety net | Poduszka finansowa | Финансовая подушка | Фінансова подушка |
| Net worth | Majątek netto | Чистый капитал | Чистий капітал |
| What you own / What you owe | Co masz / Twoje długi | Что у тебя есть / Твои долги | Що в тебе є / Твої борги |
| Debt-free | Bez długów | Без долгов | Без боргів |
| Add money / Take money out | Dodaj pieniądze / Wypłać | Добавить деньги / Снять | Додати гроші / Зняти |
| Free to spend | Wolne do wydania | Можно потратить | Можна витратити |
| Saved | Odłożone | Отложено | Відкладено |
| Finish setting up | Dokończ konfigurację | Заверши настройку | Заверши налаштування |
| I don't have any | Nie mam | У меня нет | У мене немає |
| Achievements / Streak | Osiągnięcia / Seria | Достижения / Серия | Досягнення / Серія |
| Nothing to log today | Dziś nic do zapisania | Сегодня нечего записывать | Сьогодні нічого записувати |
| How do you get your money? | Jak zarabiasz? | Как ты получаешь деньги? | Як ти отримуєш гроші? |
| Salary / Freelance / Own business / Both | Pensja / Zlecenia i freelance / Własna firma / Jedno i drugie | Зарплата / Фриланс / Свой бизнес / И то, и другое | Зарплата / Фриланс / Власний бізнес / І те, і те |
| Usual income day | Zwykły dzień wpływu | Обычный день поступления | Звичайний день надходження |
| Price updates | Aktualizacja cen | Обновление цен | Оновлення цін |
| Gold / Silver / Stocks and ETFs / Crypto | Złoto / Srebro / Akcje i ETF-y / Kryptowaluty | Золото / Серебро / Акции и ETF / Криптовалюта | Золото / Срібло / Акції та ETF / Криптовалюта |
| Connect your bank / Connected banks | Połącz bank / Połączone banki | Подключи банк / Подключённые банки | Підключи банк / Підключені банки |
| To review | Do sprawdzenia | На проверку | На перевірку |

---

## Target product (what the steps add up to)

**Tabs** (`AppRouter.Tab`): `.home`, `.plan`, `.add`, `.spending`, `.profile`.

**Home**, top to bottom:
1. **Greeting**, with a streak pill.
2. **Goal hero:** the main goal's ring, current and target, one line per kind, and a projection. It opens the
   Plan tab.
3. **"N new transactions to check"**, after bank sync.
4. **Setup checklist** (while incomplete).
5. **2×2 summary tiles:**
   - Free to spend, with "X a day for N days". It opens "How it's calculated".
   - Saved this period.
   - Last 7 days.
   - **To pay:** bills and subscriptions left, with "paid X of Y".
6. **Coming up** strip.
7. **Smart suggestion** card.
8. **Recent** (5 rows, plus "See All").

**Plan tab:**
- The main goal in detail: ring, milestone ladder, projection, "Add money".
- "Your monthly plan", the smart split, with a slider.
- This period's Needs/Wants cards.
- Other goals.
- **Net worth:** own, owe and a chart. It opens the Net worth screen, which has typed items, live-priced
  holdings, bank balances, broker holdings and debts.

**+ (Add):** Expense | Income | Save. It stays open after saving, has repeat chips, and Undo.

**Spending:**
- **History:** the period's total and the 3 latest expenses, with "See All" for the full list and a "To review"
  section.
- **Bills.**
- **Subscriptions.**

**Profile:**
- How you get your money.
- Pay schedule or usual income day, and the income reminders.
- Income history.
- The 50/30/20 sliders (the manual split of the plan; the smart split's slider is a different control, on the Plan tab).
- **Achievements.**
- Redo Setup, and the Settings gear.

**Settings** adds: Price updates, Connected brokers and Log Apple Pay automatically, and, with the deferred bank
steps, Connected banks, plus the existing App, Security and Your data sections. A release build has no Debug
section; a DEBUG-only Developer section with sample data came back later.

**Onboarding**, four screens (`OnboardingView.Step`: spending, bills, saving, currency; never more):
1. Three problem scenes, each a pain statement in the user's voice with a short before → after scene: "I never know
   how much I can spend", "I forgot a bill again", "I never manage to save anything".
2. The currency, the only input, with the region's currency preselected and the four privacy points under it.

Onboarding asks for no numbers. The goal, income, bills, debts and savings come from Home's setup checklist.
"Get started" lands on Home, where the goal hero animates in once and the checklist sits below it. The checklist
starts with the goal row; "Connect your bank" only arrives with the deferred bank steps (Step 19) and then goes
first.

---

## Data model (all of it lands in Step 3; later steps only use it)

Every property has a default; class names stay. What Step 3 added to the existing models (`SavingsGoal`,
`Expense`, `IncomeEntry`, `RecurringBill`, `AllocationPlan`) is described field by field in
`docs/architecture.md`, "Goals, net worth and connections: the data" (**Added to existing models**), and the
Swift files in `Models/` hold the types and defaults. The enums behind those fields are `GoalKind`
(`safetyNet`, `netWorth`, `debtFree`, `saveFor`), `IncomeType` (`salary`, `freelance`, `business`, `mixed`) and
`EntrySource` (`typed` = "", `bank`, `applePay`, `statement`).

The seven new models are listed here because architecture.md only names them. `Models/NetWorthItem.swift`,
`Models/BankAccount.swift`, `Models/BankConnection.swift` and the other model files are the source for field types
and defaults (this listing was checked against them on 2026-11-10). Steps 19 and 20 use the bank fields
(`validUntil`, `maskedIBAN`, `isEnabled`, `syncedThrough`, `balanceAt`).

New models (each in its own file in `Models/`):

```swift
@Model final class NetWorthItem {            // an asset or a debt
    var id: UUID = UUID()
    var name: String = ""
    var kindRaw: String = NetWorthKind.savings.rawValue
    var currencyCode: String = "USD"
    var valueMinorUnits: Int = 0             // typed balance, a bank balance, or cached market value
    var valueDate: Date = Date()             // when that value was set (the anchor)
    var symbol: String = ""                  // priced holding: Yahoo symbol ("PKN.WA"), CoinGecko id ("bitcoin"), "XAU"/"XAG"
    var quoteSourceRaw: String = ""          // QuoteSource
    var quantityE8: Int = 0
    var unitRaw: String = ""                 // HoldingUnit
    var costBasisMinorUnits: Int = 0         // total paid, plan currency
    var purchaseDate: Date?
    var lastUnitPriceE6: Int = 0             // one unit in the plan currency × 1,000,000; kept when offline
    var lastPriceAt: Date?                   // nil = no usable price yet (show cost basis)
    var monthlyPaymentMinorUnits: Int = 0    // debts
    var interestBasisPoints: Int = 0         // debts: 899 = 8.99 %
    var bankAccountID: UUID?                 // balance comes from this bank account (read-only value)
    var brokerConnectionID: UUID?            // holding comes from this broker (read-only quantity)
    var externalHoldingID: String = ""       // the broker's instrument id
    var isArchived: Bool = false
    var sortIndex: Int = 0
    var createdAt: Date = Date()
}
enum NetWorthKind: String, CaseIterable, Identifiable, Codable {
    case cash, savings, investment, crypto, preciousMetal, retirement, property, otherAsset   // own
    case loan, creditCard, installments, personalDebt, otherDebt                               // owe
    // isDebt; isLiquid (cash, savings); canBePriced (investment, crypto, preciousMetal)
}
enum HoldingUnit: String, CaseIterable, Codable { case share, coin, gram, troyOunce }
enum QuoteSource: String, CaseIterable, Codable { case stock, crypto, metal }

@Model final class NetWorthSnapshot  { id, day: Date (start of day), assetsMinorUnits: Int, debtsMinorUnits: Int, currencyCode }   // one per day
@Model final class Achievement       { id, key: String, unlockedAt: Date }                                                      // earned forever
@Model final class CheckInDay        { id, dayKey: String, createdAt: Date }                                                    // "Nothing to log today"
@Model final class BankConnection    { id, aggregatorRaw: String, bankID: String, bankName: String, statusRaw: String, validUntil: Date?, lastSyncAt: Date?, createdAt: Date }
@Model final class BankAccount       { id, connectionID: UUID?, externalID: String, name: String, maskedIBAN: String, currencyCode: String, isEnabled: Bool = true, syncedThrough: Date?, balanceMinorUnits: Int, balanceAt: Date? }
@Model final class BrokerConnection  { id, brokerRaw: String, label: String, statusRaw: String, lastSyncAt: Date?, createdAt: Date }
```

Write them in the project's style: one stored property per line with explicit type and default, an `init`, and
`Decimal` accessors.

How a manual item's value moves (the anchored value, plus or minus every linked expense dated after `valueDate`) is
in the same architecture.md section, "How a manual item's value moves".

---

## Steps

A finished step is one short entry: its heading, "Done", the commit that shipped it and the section of
`docs/architecture.md` that now describes it. An open step keeps its full text. The finished steps come first, in
number order; the open ones follow in the order to do them, Release 1 first and the bank steps last. The numbers
stay the same as in old commit messages (`Step 13.5`, `Step 21`, …); new steps are 13.6, 27.5 and the 27 and 28 splits.

Milestones:

| Milestone | Steps | State |
|---|---|---|
| A. Foundation | 1–6 | Done |
| B. Net worth and goals | 7–10 | Done |
| C. Home and habits | 11–14 | Done, 13.5 (the design) included |
| D. Onboarding and profile | 15–16 | Done |
| E. Brokers and Apple Pay | 21–22 | Done |
| F. Release 1 (no bank sync) | 26, 24, 25, 27b, 27.5, 28a | Open, in this order (13.5, 13.6 and 27a are done) |
| G. Bank sync (last) | 17–20, 23, 27c, 28b | Open, deferred to the end; Step 17's paperwork may start earlier |

**Done steps**

### Step 0 · Before the first session

**Status:** Done · **Commit:** `c7a3035` (the plan file first appears there) · **Described in:** this file, "How to run this plan".

The plan was copied into the repo as `docs/plan-goals-first.md` and the work runs on the branch
`young-adult-pivot`. The Step 17 paperwork moved to Step 17.

### Step 1 · Settings: remove the DEBUG section

**Status:** Done · **Commit:** `c7a3035` (Steps 1–8 in one commit) · **Described in:** docs/architecture.md, "Settings: App, App Lock, export, delete, privacy".

The release build has no Debug section. A DEBUG-only Developer section with sample data was added back later
(`5e3e4e6`).

### Step 2 · Five tabs and the Spending hub

**Status:** Done · **Commit:** `c7a3035` (Steps 1–8 in one commit) · **Described in:** docs/architecture.md, "Views read the store directly" (the router and the Spending hub) and "Root navigation: the custom tab bar".

### Step 3 · Schema for goals, net worth, achievements and connections

**Status:** Done · **Commit:** `c7a3035` (Steps 1–8 in one commit) · **Described in:** docs/architecture.md, "Goals, net worth and connections: the data".

### Step 4 · CSV backup carries the new data

**Status:** Done · **Commit:** `c7a3035` (Steps 1–8 in one commit) · **Described in:** docs/architecture.md, "Settings: App, App Lock, export, delete, privacy" (the CSV paragraphs).

### Step 5 · Spending estimate: learns real monthly needs and wants

**Status:** Done · **Commit:** `c7a3035` (Steps 1–8 in one commit) · **Described in:** docs/architecture.md, "The spending estimate is computed in one place".

### Step 6 · Net worth, goal progress, projections and the smart split

**Status:** Done · **Commit:** `c7a3035` (Steps 1–8 in one commit) · **Described in:** docs/architecture.md, "Goals, net worth and connections: the data" (**The math**).

### Step 7 · Net worth screens for typed items and debts

**Status:** Done · **Commit:** `c7a3035` (Steps 1–8 in one commit) · **Described in:** docs/architecture.md, "Net worth: the screens".

### Step 8 · Holdings with live prices

**Status:** Done · **Commit:** `c7a3035` (Steps 1–8 in one commit) · **Described in:** docs/architecture.md, "Prices: the data layer" and "Holdings: screens and refresh".

8a (data) and 8b (screens) both landed there; the verifier passed with 598 tests and 7 known issues. What was
left open is under "Carried over from finished steps".

### Step 9 · Goals: create, edit, add money

**Status:** Done · **Commit:** `3f56501` (Steps 9–13b in one commit) · **Described in:** docs/architecture.md, "Goals: screens".

### Step 10 · The Plan tab

**Status:** Done · **Commit:** `3f56501` · **Described in:** docs/architecture.md, "The Plan tab".

### Step 11 · Home: goal hero and the money summary

**Status:** Done · **Commit:** `3f56501` · **Described in:** docs/architecture.md, "Home".

### Step 12 · Setup checklist on Home

**Status:** Done · **Commit:** `3f56501` · **Described in:** docs/architecture.md, "Home" › "Setup checklist".

### Step 13 · Achievements and streaks

**Status:** Done · **Commit:** `3f56501` (13a, 13b) and `35e6033` (13c) · **Described in:** docs/architecture.md, "Home" › "Streak" and "Achievements".

- 13a · Streaks: `3f56501`.
- 13b · Catalog and engine: `3f56501`.
- 13c · Unlocking and screens: `35e6033`.

### Step 14 · Add tab: Save mode and faster logging

**Status:** Done · **Commit:** `f69d420` · **Described in:** docs/architecture.md, "Add: type, pick, then Record".

### Step 15 · Onboarding, four screens: three problem scenes, then the currency with the privacy points

**Status:** Done · **Commit:** `b97391e` (the four intro screens; the looping scenes are `b56aa5b`) · **Described in:** docs/architecture.md, "Onboarding".

Redesigned after the plan was written: no goal or income questions, no restore button. `OnboardingView.Step` has
four cases and `OnboardingDraftTests` checks `allCases.count <= 4`.

### Step 16 · Profile for freelancers and business owners, and income reminders

**Status:** Done · **Commit:** `0937503` · **Described in:** docs/architecture.md, "Profile: how you earn" and "Bills and reminders" (the income-day reminders).

### Step 21 · Brokers and exchanges with read-only keys

**Status:** Done · **Commit:** `8bc3dc6` (follow-ups `b4b7106`, `0fcba84`, `76391c6`) · **Described in:** docs/architecture.md, "Brokers and exchanges".

The two security findings its first commit left open (orphaned Keychain keys, the pasteboard) were fixed in
`b4b7106`. Tested against recorded answers only; a real key per broker is under "Carried over from finished steps".

### Step 22 · Optional: Apple Pay taps logged instantly

**Status:** Done · **Commit:** `434394a` (privacy follow-up `b4b7106`) · **Described in:** docs/architecture.md, "Apple Pay taps logged by a Shortcuts automation".

What the step left open (the visual guide, two device checks) is under "Carried over from finished steps".

### Step 27a · Docs pass, privacy sync and sample data

**Status:** Done · **Commit:** `a78967e` · **Described in:** `CLAUDE.md`, docs/architecture.md, `docs/accessibility-nutrition-labels.md`, `docs/app-store/app-privacy-answers.md`, `docs/app-store/sample-data.csv`, `docs/app-store/screenshots.md` and `docs/security/incident-response.md`.

The first half of the old Step 27: the consistency pass over the docs, the privacy policy sync, the App Privacy
answers, the incident-response file and the sample CSV. The rest is 27b and 27c.

**Carried over from finished steps**

Everything a finished step's text still left open, moved here before the text was removed. Nothing else was open.

- **Apple Pay visual guide** (Step 22; asked for by Ignacy, not built). Optional, and not a Release 1 blocker; best
  after Step 13.5 so the stills show the final design. [Sonnet, with Ignacy recording the phone steps.] The guide
  sheet is text only (five steps). Ignacy wants it to show the real Shortcuts screens, one step per screen, as GIFs or
  short clips, with Next/Back. Open points when picking this up:
  - The "When I tap [card]" trigger needs a Wallet card, which the simulator doesn't have: record that step on a
    phone (or mock it). The "Log card payment in Pocket" action step can be recorded in the simulator.
  - The app has no GIF support: use looping HEVC/MP4 in a `VideoPlayer`, or one still per step. Recommended:
    stills for steps 1-3 from a real phone, a clip for step 4.
  - Shortcuts' own UI follows the phone language: record English only, pl/ru/uk see English screens (say so).
  - Keep the captions as catalog keys with pl/ru/uk; no emoji; respect Reduce Motion (no autoplay loop then).
- **Step 22, never checked on a device:** the intent in a real background launch, and the Shortcuts and Wallet wording
  on a phone. Now Step 27.5 (device checks) and Step 28a, item 8.
- **Step 22, a styling nit:** the "Log Apple Pay automatically" row had no chevron, unlike its neighbours. Fixed in Step 13.5.
- **Step 22, a question for Ignacy:** he asked for a Yahoo rate feed for card payments in another currency; the
  existing NBP then Frankfurter chain was used instead (`434394a`). Confirm that is fine, or ask for the swap.
- **Step 8, from its commit message (`c7a3035`):** the offline badge was never checked with the network off; whether to
  exclude the store from the iCloud backup (`isExcludedFromBackup`, unused today, and it changes what a restore
  brings back); whether to send cover price requests so the symbols asked for don't reveal what is tracked; a
  native-speaker read of the new pl, ru and uk strings (also runbook D19 in `docs/release-readiness-2026-09.md`);
  Ignacy re-uploads the Carrd privacy page after every policy change. All now in Step 27.5.
- **Step 21:** a real read-only key per broker. Now Step 27.5.

**Open steps, in the order to do them**

### Step 13.5 · Extra: the Neo-Tactile design across the app

**Status:** Done (2026-11-11) · **Commit:** `ca7fb58` (the merge) and the `Neo-Tactile design: …` commits after it ·
**Described in:** `docs/design/neo-tactile/SPEC.md`, and docs/architecture.md, "Typography", "Root navigation: the
custom tab bar" and "Add: type, pick, then Record".

The Stitch design "Neo-Tactile Dieter" across the app: the screens built after the `neo-tactile` branch (goals, the
Plan tab, the Home cards, the streak, achievements, Profile, App Lock, store recovery, quick bills, the net pay helper)
are on `Support/Theme.swift` and `Font.pocket`. Icon sizes on `Image(systemName:)` stay system fonts on purpose.

- **Decided (Ignacy, 2026-11-11):** Income mode with no source picked toasts "Choose an income source". The app icon
  stays `Budget by S2G/Pocket.icon`; the candidate `Pocket-coin-stitch.icon` was not found anywhere and is dropped.
- **Checked on the simulator (iPhone 17):** the five tabs, Settings and Bills in Polish (light) and Russian (dark),
  Achievements in Russian (dark), the goal screen in Polish, the streak sheet in Russian, and Home and Plan in English
  at the largest text size.
- **Not checked, carried to Step 28a:** the widget's colours on the simulator; Polish in dark mode and Russian in
  light mode; the iPhone SE.
- **Not built, on purpose:** the Stitch-only content ("Pocket Engine v2.4", virtual cards, APY, "SYS.OK").
- **Seen in passing:** `-PocketOpenTab settings` once showed Profile without pushing Settings on a slow launch
  (a just-booted simulator, about 10 s to the first frame). Not reproduced; watch for it in Step 27b.

### Step 13.6 · Audit fixes: the R6 triage, then the open P2 findings

**Status:** Done (2026-11-11) · **Commit:** the `Fix CR…` and `Fix T26` commits ·
**Described in:** `docs/code-review-2026-10.md`, "R6: Triage" (every finding's decision and its "Fixed" note), A4 of
`docs/audit-2026-09.md`, and docs/architecture.md ("Bills and reminders", the pay cycle, day-only dates, the CSV
backup, the currency change).

The R6 triage is written, and every open P2 is fixed with a regression test: CR2, CR3, CR4, CR10, CR11, CR21, CR22,
CR23 and T26, plus four P3 in the same lines (CR14, CR26, CR28, CR30). CR13, CR15 and S4 were found already fixed, and
CR25 half fixed. T19 and T20 are closed without code. Eleven P3 are in the backlog (the table in R6).

- **Decided (Ignacy, 2026-11-11):** D11 an unpaid bill stays overdue and reserved until paid or skipped (Skip is new);
  D12 a reminder's "Mark as paid" pays the oldest open occurrence; D13 irregular pay with no next-income date spreads
  the money over the next 30 days; D14 no close button inside the setup re-run.
- **Found by the review of the fixes, and fixed:** resuming a paused bill no longer brings back the paused months; the
  bill editor shows the next due date, not the oldest overdue one; the import accepts every amount a currency switch
  can produce; net worth history days follow `DayOnly` (writer, charts, CSV).
- **Left open on purpose:** a day-only date written at UTC+12 or further east (New Zealand, Fiji) still reads a day
  early further west; fixing it needs a new stored form. `NetWorthItem.purchaseDate` is a raw picker moment and can
  shift a day abroad. A bill never marked paid shows up to 12 overdue rows, skipped one by one.
- **Not checked on screen:** Skip (the sample data has no overdue bill; unit tests only) and the circular lock-screen
  widget with a long amount. Both go to Step 28a.
- **`withKnownIssue` wrappers left in `AuditTests.swift`:** A2-04 (T36), A2-05 (T33), A2-11 (T31), A2-12 (T29), all
  P3 in the backlog.

### Step 26 · Optional: Goal widget

**Status:** Done (2026-11-12) · **Commit:** `Goal widget: the main goal's ring, small and medium` ·
**Described in:** docs/architecture.md, "Store and widget" (the Main goal widget and the linked-rows fetch).

The Main goal widget (`GoalWidget`, kind `MainGoal`, small and medium) shows the same `GoalProgress.status` as Home's
hero and links to `budgetbys2g://plan`. `WidgetSummary.load` adds an unbounded fetch of linked rows (`goalID`,
`netWorthItemID` or `paidBillID` set) and the single oldest expense (it sizes the spending estimate's window); both
feed only the goal math, and safe-to-spend still reads the windowed fetch alone.

- **Not checked on screen:** the widget on a home screen or in the gallery (previews and unit tests only), and
  VoiceOver on it. Both go to Step 28a.
- **Left open:** the linked-rows fetch loads every paid-bill row ever written, although only the last year of a
  "Varies" bill is read; narrow it if the widget runs short on memory.

### Step 24 · Optional: insights that work on every iPhone

**Status:** Done (2026-11-12) · **Commit:** `Insights: five computed cards, one on Home and all on the Plan tab` ·
**Described in:** docs/architecture.md, "Insights".

`Support/Insights.swift` (pure, app-only) computes five insights, in this order: a category 25 % or more and at least
50 above its 3-month average (calendar month to date against the same days of the three months before), the streak at
risk, the main goal's date moving, the savings rate, and the subscriptions total. Home shows the first as an
`InsightCard`; the Plan tab lists them all (`InsightsSection`).

- **Decided by Ignacy:** the savings rate is money moved to savings (`AchievementStats.isSavingsMove`) divided by the
  income of the last finished pay period, worded against the plan's savings share. The goal date is today's reach date
  against a replay of 30 days ago, shown when it moved 45 days or more; a safety-net goal gets none, because past
  liquid money isn't stored.
- **Decided by Ignacy:** the goal-date threshold is 45 days, above the 30-day look-back, so a plain stall (30 days of
  drift) and an on-track goal the day before a monthly contribution no longer show "1 month later"; 45 days reads
  as 1 month, 59 as 2.
- **Left open:** for irregular pay the starting balance counts as income in the savings rate.
- **Not checked on screen:** the cards on Home and the Plan tab (unit tests only), Larger Text and VoiceOver on them,
  and the pl, ru and uk wording. All go to Step 28a.

**Handoff:** `session-handoff`, "Pick up here: Step 25".

### Step 25 · Optional: Apple Intelligence wording on supported iPhones

**Status:** Done (2026-11-12) · **Commit:** `Insights: Apple Intelligence may reword a card's line, the template is the fallback` ·
**Described in:** docs/architecture.md, "Insights" (Wording).

`InsightWording` sits between `InsightText.make` and the card. The fallback criterion: whenever the on-device model
isn't `.available`, doesn't support the language the template is written in, throws, or gives an answer
`InsightWordingGuard` refuses, the card is the Step 24 template, byte for byte, with the same layout. That is every
simulator and all of pl, ru and uk. Only the line is reworded, never the title. Tests run the template path and a stub
of the model path (`InsightWordingTests`).

- **Not checked:** the real model. It needs an Apple Intelligence iPhone in English: whether the answers pass the guard
  often enough to be worth it, how long the swap takes, and how it reads with VoiceOver on the card. Goes to Step 28a.
- **Known limit:** the guard checks numbers, their order, percent signs, amounts and dates. It can't see a reversed
  meaning, a changed unit ("6-day" as "6-week") or a number spelled out.
- **Left open:** no setting turns the rewording off; if the device pass reads badly, make `TemplateInsightWording` the
  environment's default (one line).

**Handoff:** `session-handoff`, "Pick up here: Step 27b".

### Step 27b · Screenshots and sample CSV after the design [Sonnet for the CSV, Ignacy for the screenshots]

**Status:** Open · after Step 13.5, so the screenshots show the final design.

The second part of the old Step 27 (27a, the docs pass, is done).
- **Done (not on a simulator):** `docs/app-store/sample-data.csv` was checked against the current importer and the
  restyled screens' math. It now has the current 80-column header and two savings moves in the September pay period,
  so the insight cards read "20% went to savings" instead of "0%" and "Your goal moved further away"; the `Sample data
  file` suite (`SampleDataFileTests`) imports the file and pins its counts, links and screen numbers. Rows 1 to 4 and 6
  of the shot list were rewritten from the views' code. Left for the shoot: the file on a simulator, and shot-list rows
  5, 7, 8 and 9.
- Retake the App Store screenshots from a store loaded from that file, and update `docs/app-store/screenshots.md` (the
  shot list, and the files in `docs/app-store/screenshots/`). That file's current plan is a Polish and an English
  set; see Step 27.5 for whether ru and uk get sets.

**Handoff:** `session-handoff`, "Pick up here: Step 27.5 (Release 1)".

### Step 27.5 · Release 1 (no bank sync) [Ignacy for the account, signing and App Store Connect; Sonnet for fixes the checks turn up]

**Status:** Open · after Steps 13.5, 13.6 and 27b. The build and device parts come first; submission waits for Step 28a.

Release 1 ships goals, net worth with live prices, read-only broker connections, Apple Pay logging, the widgets and
the achievements, and no bank sync. Nothing has been signed or run on a device so far (CLAUDE.md, "Known gaps").
`docs/release-readiness-2026-09.md` has a C8c runbook (section A simulator, B a physical iPhone, C the paid program)
with the detail of enrolment, signing and the device pass: use it for the detail and keep this list as the summary, so
the two don't drift apart. Tick an item when it is done; **[Ignacy]** marks what only he can do.

**Account and signing**
- [ ] [Ignacy] **A question to settle: organization or individual account?** App Review guideline 5.1.1(ix), as
  Appendix D reads it, wants financial-data apps to come from a legal entity (an individual developer's
  broker-token app was rejected in 2023). The plan filed this under bank sync, but broker keys already ship in
  Release 1, so it may apply now. Does a read-only broker key count? If yes: move to an organization account
  (D-U-N-S) before submitting. If no: stay as is, and accept that App Review may ask.
- [ ] [Ignacy] Enrolment in the paid Apple Developer Program under team `X99TA28NYJ`.
- [ ] [Ignacy] Register the App Group under team `X99TA28NYJ`, sign the app and the widget, and make the first device
  build.
- [ ] Version and build numbers: both targets are at `MARKETING_VERSION` 1.0 and `CURRENT_PROJECT_VERSION` 1 today.
  Set them for the first TestFlight build.
- [ ] Export compliance and age rating: the answers are in `docs/app-store/app-privacy.md`; enter them in App Store
  Connect.

**On a real iPhone** (record the results in the C8c runbook)
- [ ] Haptics: the Add tab save, Undo, import, achievement unlock.
- [ ] VoiceOver on the common tasks and the widgets (`docs/accessibility-nutrition-labels.md`, "Left for C8").
- [ ] Increase Contrast, and the Accessibility Inspector audit per tab.
- [ ] Differentiate Without Color.
- [ ] App Lock with real Face ID (only the simulator's has been tried).
- [ ] The Apple Pay intent in a real background launch (`@AppDependency` traps outside the intent runtime, so the unit
  tests can't run `perform()`), and the Shortcuts and Wallet wording of the guide.
- [ ] Background price refresh (best effort: check that the app-refresh task actually runs).
- [ ] The offline badge with the network off (never checked).
- [ ] Reminders delivered, with no amount on the lock screen; the widgets on the Home Screen, with amounts hidden
  while the phone is locked.

**Brokers**
- [ ] [Ignacy] A real read-only key per broker (Trading 212, Binance, Kraken, Coinbase). Today they are tested only
  against recorded answers (`BrokerTests`). Check: connect, "Connected · N holdings", the holdings priced in Net
  worth, a key that can trade refused where the API reports permissions, Disconnect removes the key. Trading 212
  reports no permissions, and Coinbase and Kraken may not, so for those the setup screen's plain words are all the
  check there is.

**Security and privacy**
- [x] The security pass on the broker files, `Keychain`, price and rate code, CSV import and export, the Apple Pay
  action and the on-device wording (2026-11-12, by hand, read-only). Nothing above Low in the code written since
  October; the October review's S1 and S2 (Medium, App Lock) were still open. All fixed with tests:
  S1, S2 and N1 to N8, recorded in `docs/security-review-2026-10.md`. Left for a device: the scene-disconnect case
  of S1, and Coinbase's 404 permissions fallback (Step 28a, item 7).
- [ ] **The price source.** Yahoo Finance's terms forbid automated and commercial use, and App Review 5.2.2 can ask
  for proof of permission (Appendix B). Ignacy accepted the risk for a small user base on 2026-10-24. Before a wide
  public launch, decide whether to replace it (EODHD, or Twelve Data Venture, behind a proxy; `QuoteFeed` keeps the
  swap to one file). [Ignacy]
- [ ] [Ignacy] Two decisions left over from Step 8: whether the store is excluded from the iCloud backup
  (`isExcludedFromBackup`, unused today; it changes what a restore brings back), and whether to send cover price
  requests so the symbols asked for don't reveal what is tracked.
- [ ] [Ignacy] Confirm the Yahoo-versus-NBP/Frankfurter rate feed for foreign card payments (see "Carried over").

**Store and legal**
- [ ] [Ignacy] The store listing in en, pl, ru and uk (`docs/app-store/listing-*.md` exist), and a native-speaker read
  of the ru and uk app and listing text (runbook D19, which also covers the strings added since).
- [ ] [Ignacy] Screenshots from Step 27b. `docs/app-store/screenshots.md` decided that ru and uk get no set in 1.0 and
  fall back to the English one. Confirm that, or add ru and uk sets.
- [ ] [Ignacy] Privacy policy hosting: the in-app policy and `docs/app-store/privacy-policy.html` must match; the Carrd
  page (`https://pocket.solve2grow.com/#privacy`) is a hand-uploaded copy, so re-upload it after every change, and
  check the support URL.
- [ ] [Ignacy] The App Privacy answers from `docs/app-store/app-privacy-answers.md` ("Data Not Collected").
- [ ] [Ignacy] TestFlight: an internal build first, then an external one if wanted.
- [ ] [Ignacy] Submit for review, after Step 28a passes.

**Handoff:** `session-handoff`, "Pick up here: Step 28a".

### Step 28a · Regression for release 1 [verifier, plus a manual pass]

**Status:** Open · after the device checks of Step 27.5. Release 1 is submitted when this passes.

**Simulator pass, 2026-11-12 (iPhone 17 in English, iPhone SE 3rd gen in Polish at the largest size, `accessibility-extra-extra-extra-large` (AX5, past the AX3 the criterion
names); suite: 1153 tests in 137 suites
passed, 5 known issues).** Data: `sample-data.csv` shifted to that day, then the plan typed by hand.
- 1 Onboarding: pass (four screens, only the currency asked; the chips now read "CZK", not "CZK · CZK").
- 2 Checklist: pass for adding a bill (+1) and "I don't have any"; the income row opened Settings when Settings was left
  pushed on Profile, fixed (`AppRouter.showProfileRoot`, which also pops Achievements and Income history). The criterion's
  last part doesn't match the code: Profile's "Setup checklist" row brings back a card that was hidden with "Hide", not a
  finished one, which has nothing left to show. Hide was not tried.
- 3 Expenses and repeat chips: pass, except "one tap saves it": a chip fills the amount, note and category and Record
  saves (two taps, by design in `AddEntryView.repeatChips`). A ringed suggestion doesn't save without a tap on it either.
- 4 Save to a goal: pass (+100 to the goal and to the savings account; deleting the contribution took both back).
- 5 Linked loan: pass (paying the 250 zł loan bill took the debt from 3000 to 2750; deleting the payment restored it). The
  net worth change chip stayed at the paid value after the delete, fixed (`PlanTabView` records the snapshot on change).
- 6 Prices: online pass for gold (live price replaced the placeholder) and PKN.WA (search, then priced); BTC not added.
  Offline not tried: a simulator shares the Mac's network. Stays a device item.
- 11 CSV round trip: pass (export 60/5/8/2/5/8/12 = the import's confirmation after Delete all data; goal progress the
  same; net worth moved only by live prices). Re-import says "Nothing new to add".
- 12 Delete all data: pass for reminders (0 pending after) and the landing on onboarding; no broker was connected.
- SE at AX5 in Polish, first screens only (no taps on that simulator): Home and Plan pass. Three failed and are fixed: the
  Spending hub's History total was cut ("624,9…"), now it scales down; Profile's achievements row broke its words letter
  by letter ("Od/blo/kow/ano"), now it stacks; the Bills reminders banner broke "Przypomnie/nia", now capped at
  accessibility1.
- 2026-11-13, iPhone 17 in Polish (fresh install): 1 passes in Polish (the chips read "USD", "GBP"; "dochód" and a
  lowercase "twoim" on the currency screen; Home says "Dodaj swój dochód" and "Dodaj dochód"). 2: "Ukryj" hides the card
  with a toast pointing to Profile, and Profile's "Lista konfiguracji" brings it back. 9: the first expense raised
  "Nowe osiągnięcie: Pierwszy wpis" once and the streak pill read 1; the streak sheet says "Na dziś wszystko gotowe". The
  check-in carrying the streak to the next day needs a day change, not tried. 13: the small Safe to Spend widget showed
  71,72 zł for Home's 1291,00 zł over 18 days, then 70,61 zł after a 20 zł wants expense; reinstalled and not yet
  launched, it read "Open the app". The amounts hidden while locked need a Lock Screen widget on a device.
- 2026-11-13, iPhone SE in Polish at AX3 (`accessibility-extra-large`), every tab scrolled through: Home, Plan, Net worth,
  Spending, Bills, Subscriptions, Profile, Settings and Add. One failure against the criterion, now fixed: the Net worth
  change chip interleaved its label and figures ("Z 2107,(26, / YSK 84 zł 9%)"); it now stacks "ZYSK" over one unbroken
  "2140,81 zł (27,3%)", capped at accessibility3. Words broken mid-word, also fixed: the checklist title and rows
  ("konfiguracj/ę", "przypomnien/ia"), the Bills and Subscriptions section counts ("SUBSKRYPCJ/E") and Mark as Paid pills
  ("ZAPŁACO/NE"), and the Settings rows ("Powiadomieni/a"). All six re-checked on the SE after the fix.
- 10 Income reminders: covered by the suite ("A usual income day plans the pair: 18:00 the day before and 10:00 the day
  after, with no amount", "The day-after reminder is dropped once an income is logged since the day before"); the requests
  themselves can't be listed on a simulator, so their delivery is a device check.
- Not done: 7 and 8 (device), the lock-screen redaction of 13 (device), prices offline (device), and the streak check-in
  carried into the next day (needs a date change).

The full test suite, then iPhone SE (3rd gen) and iPhone 17, in Polish and in English. A passing suite run ends with
`Test run with N tests in M suites passed`. Each manual item passes only when its criterion is met; record the result
of each in the handoff. No item needs a bank.
1. **Onboarding.** Pass: exactly four screens (three problem scenes, then the currency); nothing but the currency is
   asked; Home follows with the goal hero animating once and the checklist below it, in under 60 seconds from launch.
2. **The checklist.** Pass: every row opens its screen; adding a bill from the card raises the count by one; "I don't
   have any" counts the row as done; a finished checklist hides the card; "Hide" hides an unfinished one, and Profile's
   "Setup checklist" row brings that back (a finished one has nothing left to show; Ignacy, 2026-11-13).
3. **Typed expenses and repeat chips.** Pass: three expenses in a row without leaving the Add tab; Undo on the last
   removes that expense and nothing else; once the same note and amount have been saved twice, a repeat chip appears,
   one tap fills the amount, note and category, and Record saves it (two taps on purpose; Ignacy, 2026-11-13). With a
   note that matches a category and nothing tapped, Record files under the ringed category.
4. **Save to a goal.** Pass: saving 100 zł to a goal raises its progress by 100 zł and the item the money went into by
   100 zł; Undo (or deleting the contribution) takes both back.
5. **A linked loan.** Pass: savings 3,000 and a card debt 800 show a net worth of 2,200; paying a loan bill linked to
   the debt lowers the debt by the payment; Undo restores it.
6. **Live prices, then offline.** Pass: 0.01 BTC, 10 g of gold and 2 PKN.WA get prices and net worth includes them;
   with the network off and the app relaunched, the same values show with "as of" and the Offline badge, and none
   falls to 0.
7. **A broker.** Pass: a real read-only key connects and shows "Connected · N holdings"; the holdings are priced rows
   in Net worth; a key that can trade is refused where the broker reports permissions; Disconnect removes the key and
   archives the holdings. (The keys come from Step 27.5.)
8. **Apple Pay.** On a real iPhone, with a Shortcuts automation "When I tap [card]" set to Run Immediately that runs
   "Log card payment in Pocket". Pass: after a real tap the expense appears at once on Home with source Apple Pay and
   either a suggested category or the review flag; the action answers "Logged in Pocket" with no amount; nothing on the
   lock screen shows an amount.
9. **An achievement and the streak.** Pass: the first entry raises the "First entry" toast once; the streak pill shows
   1; "Nothing to log today" adds a check-in and keeps the streak alive the next day.
10. **Income reminders.** For an irregular earner with a usual income day. Pass: the day-before reminder is planned
    for 18:00 and the day-after one for 10:00, neither text holds an amount, and logging the income removes the
    day-after reminder.
11. **A CSV round trip.** Pass: export, Delete all data, then import gives the same counts, net worth and goal progress
    as before; importing the file again says "Nothing new to add".
12. **Delete all data.** Pass: the broker connections and their Keychain keys are gone, reminders are cleared, and the
    app lands on onboarding with App Lock off.
13. **The widget.** Pass: the Safe to Spend widget shows Home's number; a logged expense updates it; every amount is
    hidden while the phone is locked; before the app's first launch it reads "Open the app", not sample numbers.

On the iPhone SE at the AX3 text size no number may be cut or wrapped mid-number (Step 11).

**Handoff:** `session-handoff`, "Pick up here: submit Release 1 (the last item of Step 27.5). After that, Step 17 (bank
sync)."

### Step 28c · Budgeting methods: preset splits, Amounts mode, envelopes [architect for the maths, builder for the screens]

**Status:** Built, not yet checked on a device · written 2026-11-13 after Ignacy asked for the most popular budgeting methods.

Three parts, each small, and none of them changes where safe-to-spend comes from (`BudgetSnapshot.make`).
- **A. Preset splits** (`Support/BudgetMethod.swift`): method cards above the sliders in Profile's plan section, Classic 50/30/20,
  Tight budget 70/20/10 and Pay yourself first 80/0/20, plus Custom. The method is read back from the three percentages, not
  stored. A 0% wants share is a real split: no wants row, and the daily number is the income less savings, spending and unpaid bills.
- **B. Envelopes** (`Support/CategoryEnvelopes.swift`, `Features/Spending/EnvelopesCard`, `CategoryLimitsView`): a limit per
  category for the pay period (`SpendingCategory.limitMinorUnits` with its own `limitCurrencyCode`), shown on the Spending hub as
  "X left" or "Over by X". Informs only; no notification and no widget in v1. There is no category editor in the app, so
  `CategoryLimitsView` lists the categories to set the limit (it edits nothing else). Included in the CSV backup (`category_limit`).
- **C. Amounts mode** (`AllocationPlan.splitMode`, `wantsFixedMinorUnits`): needs are the pay period's bills and subscriptions,
  wants are a fixed monthly amount, savings are what is left; the smart split is off in this mode.

**Check:** the suite; in the simulator `-PocketOpenTab spending` with a limit on Groceries, one expense below and one above it
(both states readable without colour, the daily number on Home unchanged by the limit alone), and `-PocketOpenTab profile` for
the cards; AX3 on the iPhone SE.

**Later, not built: debt snowball and avalanche.** Pay the smallest debt first (snowball) or the most expensive first
(avalanche) as an order for "Debt-free" goals. The rate already exists as `NetWorthItem.interestBasisPoints`; what is missing is the
ordering, a suggestion on the goal card and the extra-payment maths.

### Friends build: installing with a free account

Not a step: the way Pocket reaches a phone until there is a paid account (Ignacy, 2026-11-13).

- **Each phone:** iOS 26 or later, plugged into Ignacy's Mac, Developer Mode on (Settings → Privacy & Security), and
  after the first install the developer trusted in Settings → General → VPN & Device Management.
- **Install the Release configuration**, not a debug run, so every phone gets the build that was tested:
  `xcodebuild -scheme "Budget by S2G" -configuration Release -destination 'id=<device id>' -allowProvisioningUpdates build`,
  then `xcrun devicectl device install app --device <device id> <path to Pocket's .app>`
  (`xcrun devicectl list devices` gives the id).
- **The app stops opening after 7 days.** A free account's signature lasts a week. Installing again over the top brings
  the app back with its data. Deleting the app first loses the data, so export a CSV (Settings) before anything risky.
- **Limits of a free account:** at most 3 such apps on a phone, and a small number of new phones and app ids per week.
- **Nothing in the app needs the paid program:** the App Group shared by the app and the widgets is its only
  entitlement, and a free account can sign it. Reminders are local notifications, and the Apple Pay logging is a
  Shortcuts action, not a Wallet entitlement.

**2026-11-13.** The suite passed (1153 tests in 137 suites, 5 known issues), the Release configuration built and signed
for a device with the free account (App Group included), and the build installed on Ignacy's iPhone 15 Pro. The phone was
locked, so the first launch and the device checks are Ignacy's. The build leaves 16 compiler warnings, all Swift 6
main-actor isolation notes on default arguments and notification keys (`BrokerSync`, `PriceRefreshStatus`,
`PriceRefresher`, `QuoteClient`, `CardPaymentLogger`, `DataReset`, `BudgetSnapshot`, `ReminderScheduler`, `CSVImport`):
none is an error in the Swift 5 mode the project builds in, and they were left alone.

### Step 17 · Bank sync groundwork [Ignacy]

**Status:** Open · deferred to the end (Ignacy's decision).

> **Deferred (Ignacy's decision):** Steps 17–20, the whole bank-integration group, are done last, after Release 1
> (Steps 27.5 and 28a) has shipped. Steps 21 and 22 are already built. Steps 23, 27c and 28b depend on 17–20 and come
> after them; nothing in Release 1 does.
>
> **The paperwork may start earlier.** The organization account, the aggregator quotes and the legal items have long
> lead times (bank-sync contracts take weeks, and the code in Steps 18–20 needs the provider's developer access), so
> Ignacy can work through the list below in parallel with Release 1. The code in Steps 18–20 stays last.

The checklist is in **Appendix D**:
1. Confirm the developer account is an **organization**. (The same question already bears on Release 1, because
   broker keys ship in it: see Step 27.5.)
2. Get developer access and quotes from **Enable Banking** (recommended) and Kontomatik.
3. Choose relay hosting.
4. Complete the legal items: policy, App Privacy label, DPA.

Engineering can start Steps 18–20 with Enable Banking's free restricted mode on Ignacy's own accounts, before any
contract. Also turn on two-factor sign-in for the hosting account, GitHub and the provider's console (Appendix E).

**Handoff:** if a Claude session helps with this (drafting the emails to providers, say), it ends with
`session-handoff` too, naming the next code step (Step 18).

### Step 18 · Bank relay server [Sonnet]

**Status:** Open · deferred to the end.

**Code:** `server/bank-relay/` (TypeScript), one `fetch(request, env)` handler, so the same code runs on Vercel
(Edge) and Cloudflare Workers. Tests with `vitest` and a mocked aggregator. The design is in **Appendix D**:
- endpoints `/v1/banks`, `/v1/connections`, `/v1/callback`, `/v1/connections/complete`, `/v1/sync` and
  `DELETE /v1/connections`;
- an `Aggregator` interface with `EnableBankingAggregator` first (an RS256 JWT through Web Crypto);
- sealed connection tokens (AES-GCM, key from env);
- no storage, no body logging;
- PSU headers forwarded only when the request is user-present;
- a per-IP rate limit.

**Security, required before the first production deploy** (Appendix E):
- **Read-only access only.** Request account information (balances, transactions), never payment initiation.
  The relay has no endpoint that could move money.
- **PKCE-style binding.** The app makes a random verifier for each attempt. `/v1/connections` takes its SHA-256
  and seals it into `state`, and `/complete` requires the verifier. An intercepted callback code is useless.
- **App Attest.** Every call carries an App Attest assertion, which the relay verifies; anything else gets a
  401. The only state the relay keeps is a small KV store of anonymous App Attest public keys and counters
  (Cloudflare KV or Vercel KV). It never holds financial data.
- **Device-bound tokens.** The App Attest key id is the AES-GCM associated data, so a copied token fails on any
  other device. Tokens carry a key version, so the sealing key can rotate.
- **Data minimization.** Strip counterparty account numbers and full IBANs. Send only what the app uses: date,
  amount, currency, direction, status, counterparty name, description, and the masked IBAN of the user's own
  account.
- **Kill switch.** With env `BANK_SYNC_ENABLED=false`, every bank endpoint answers 503 `paused`, and the app
  shows "Bank sync is paused".
- **Secrets.** The provider's private key and the sealing key live only in the host's encrypted environment
  variables, separate for sandbox and production. Never in the repo, never in the app.
- **Hygiene:** HTTPS only, no CORS (native app only), pinned dependency versions, no bodies in logs, and generic
  error texts.
- **Incident response.** `docs/security/incident-response.md` exists since Step 27a: part 1 covers what is built, and
  part 2 is the bank and relay playbook, marked not yet applicable. Check part 2 against the relay as built, remove
  that marker, and make sure it covers the kill switch, key rotation, provider session revocation, and the GDPR
  72-hour notice to UODO and users.

**Deploys:** preview and production are deployed by Ignacy (an outward-facing action).

**Tests:**
- Token seal and open, and tamper rejection.
- Mapping the aggregator's transactions to the relay's normalized shape (fixtures).
- Error mapping (consent expired → 401 `consent_expired`).
- The callback redirect.
- A wrong verifier gives 401.
- A missing or invalid assertion gives 401.
- A token sealed for another key id gives 401.
- The kill switch gives 503.
- The response contains no counterparty account numbers.

**Commit:** `Bank relay: Stateless token exchange and transaction proxy`
**Handoff:** `session-handoff`, "Pick up here: Step 19 (Sonnet, high effort)".

### Step 19 · Connect a bank in the app [Sonnet, high effort]

**Status:** Open · deferred to the end.

1. **Bank tokens in the Keychain.** `Budget by S2G/Support/Keychain.swift` already exists (Step 21 built it):
   `Keychain.set(_:account:service:)`, `data(account:service:)`, `remove` and `removeAll(service:)`, generic-password
   items with `kSecAttrAccessibleAfterFirstUnlockThisDeviceOnly`, not synchronizable. Reuse it; do not write a second
   one. Add a small store for bank tokens modelled on `BrokerCredentialStore` (`Support/Brokers/BrokerCredentials.swift`):
   its own service string, and one item per connection id (the account is the connection's UUID). Broker keys are
   already handled that way, as one JSON `{key, secret}` item per connection; there are no `broker.<id>.key` or
   `.secret` items.
2. **`Support/BankSync/BankRelayClient.swift`:** `URLSession`, `Codable` models matching Step 18, and a typed
   error.
3. **The flow, Apple-simple, one decision per screen:**
   1. **Pick a bank:** the 8 most common Polish banks as big tiles, then search.
   2. **One sheet:** "Pocket reads your transactions and balance to fill in your spending. You confirm in your
      bank's app. Pocket never sees your login. Access lasts 180 days."
   3. `ASWebAuthenticationSession` (callback scheme `budgetbys2g`).
   4. **Choose accounts.** Only accounts in the plan's currency can be turned on; the others are listed with
      "Pocket works in %@ for now".
   5. **Done:** each account becomes a cash or savings `NetWorthItem` with `bankAccountID`, whose value is the
      bank balance (read-only in the editor), and the first sync (Step 20) starts.
4. **Settings → "Connected banks"**:
   - Each bank's accounts, with toggles, "Last synced %@", and "Access until %@" ("Renew" within 14 days).
   - Disconnect calls `DELETE`, removes the Keychain item, and keeps imported entries.
   - Delete all data also disconnects every bank and clears the Keychain (`DataReset` already clears the broker keys;
     add the bank tokens).
5. **Checklist:** `SetupChecklist.Item.bank`, "Connect your bank / Your spending fills in by itself", goes first.
   It can be skipped.
6. **Renewal reminder** (`ReminderPlanner`, `bank-renew-<id>`): 7 days before `validUntil`, "Your bank
   connection ends soon" / "Renew it in Pocket to keep your spending up to date." No amounts.
7. **Privacy wording**, in the privacy points on onboarding's currency screen, the Settings privacy card, `PrivacyPolicyView`, the HTML policy
   and the listings: "If you connect a bank, your transactions come from your bank through <provider> to your
   iPhone. Pocket's server only passes them along and never stores them. Without a bank connection, nothing
   leaves your iPhone except the names of what you track to get prices."
8. **Security** (Appendix E):
   - **Sign-in.** It happens only in `ASWebAuthenticationSession` (the system sheet that shows the bank's
     address) or in the bank's own app, never in a `WKWebView`. Pocket never asks for a bank login or password,
     and the connect sheet says so: "Pocket never asks for your bank password."
   - **App Attest.** Create the key once (`DCAppAttestService`), attest it with the relay, and sign every relay
     call with an assertion. Wrap it in a protocol so tests can stub it. A device without App Attest can't
     connect a bank, and is told why.
   - **The verifier.** Step 18's PKCE-style verifier is made for each attempt and held in memory only.
   - **App Lock.** When a bank is connected and App Lock is off, offer it once: "Lock Pocket with Face ID?"
   - **Storage.** Keep only the masked IBAN. Tokens live only in the Keychain, this device only, so a backup
     restored to another phone needs a fresh connection.
   - **Revoking.** Disconnect and Delete all data revoke the consent at the provider first, then delete the
     token.
   - **CLAUDE.md rules to add:**
     - read-only bank access only, never payment initiation;
     - no bank credentials in the app;
     - no `WKWebView` for sign-in;
     - secrets only in the Keychain.

**Tests:**
- The Keychain round trip.
- The relay client decodes fixtures.
- Renewal reminder planning.
- The checklist's bank item.
- Currency filtering of accounts.

**Commit:** `Bank sync: Connect a bank, accounts, renewal`
**Handoff:** `session-handoff`, "Pick up here: Step 20 (Sonnet, high effort)".

### Step 20 · Bank sync engine: import, de-duplicate, pay bills, review [Sonnet, high effort]

**Status:** Open · deferred to the end.

1. **`Support/BankSync/BankImportMapper.swift`** (pure), `RelayTransaction` → a planned change:
   - **Booked only;** pending is skipped until it books.
   - **Debits** become expenses and **credits** become incomes, with `source = .bank`, `externalID` (the
     provider's id, else a SHA-256 of account, booking date, amount, currency and description) and
     `bankAccountID`.
   - **De-duplication:**
     - an equal `externalID` changes nothing;
     - else an existing **typed or Apple Pay** entry with the same amount, within ±2 days and with no
       `externalID` is **merged**: it takes the `externalID` and source, and no row is added.
   - **Own-account transfers:** a debit and a credit of equal amount within 2 days, both in connected
     accounts, are ignored.
   - **Bills:** an unpaid occurrence due within ±5 days whose name (folded) or preset keyword appears in the
     counterparty or description, with the amount equal within 1 % (any amount for "Varies"). It becomes
     `BillPayment.adopt(expense, bill:, dueDate:)`.
   - **Categories:** `KeywordCategorySuggester` on the folded counterparty and description. No match → no
     category (Wants) and `needsReview = true`.
   - **Salary:** an income within ±15 % of `plan.monthlyIncome` for salary cadences gets `needsReview` with a
     "This is my salary" action (sets `isSalary`). Never set it automatically, because it changes the cycle's
     income (CR18).
2. **`BillPayment.adopt(_ expense: Expense, bill:dueDate:calendar:)`** (new, next to `markPaid`, the same
   invariants):
   - sets `isBillPayment`, `paidBillID`, `paidDueDayKey`, the category and `netWorthItemID = bill.linkedDebtID`;
   - calls `bill.setPaid`;
   - Undo and delete through the existing `BillPayment.delete` reopen it.
   - Update CLAUDE.md's rule: "only through `BillPayment.markPaid` / `pay` / `adopt`".
3. **`BankSyncEngine`** (`@MainActor`):
   1. For each enabled account: `/v1/sync` since `syncedThrough − 5 days` (90 days on the first sync).
   2. Apply the mapper.
   3. Update balances through the linked item's `setValue(balance, now: balanceAt)`.
   4. Advance `syncedThrough`.
   5. Save once.
   6. Reschedule reminders, record the snapshot, unlock achievements.

   A 401 `consent_expired` marks the connection expired, and Home shows "Reconnect %@".
4. **When it syncs:** on `.active` when more than 60 minutes have passed, pull to refresh (History, Connected
   banks), and the background refresh shared with prices.
5. **Review:**
   - Spending › History gets a "To review (%lld)" section on top. Each row has its suggested category as a
     chip; tap to confirm or change. "Confirm all".
   - Home shows "%lld new transactions to check" while there are any.
   - Imported entries count in the budget immediately; review only fixes categories.
6. **Never trust the relay blindly.** Check every transaction before using it:
   - the currency equals the account's;
   - the amount is above 0 and below a sanity cap of 10,000,000 in major units;
   - the booking date is at most 1 day in the future.

   Drop the rest and count them. Sync only ever adds or merges: it never deletes or edits typed entries, so a
   compromised relay can't wipe or rewrite anyone's history.

**Tests** (fixtures):
- mapping;
- exact and fuzzy de-duplication;
- transfer pairs;
- bill adoption, with Undo and delete reopening it;
- Varies by name;
- salary review;
- balance anchoring;
- **a second sync of the same data changes nothing**;
- a pending transaction booking later.

**Commit:** `Bank sync: Import, de-duplicate, pay bills, review`
**Handoff:** `session-handoff`, "Pick up here: Step 23 (statement import, which reuses this step's mapper)", then 27c
and 28b.

### Step 23 · Optional: bank statement import, a fallback for banks not covered (needs Step 20) [Sonnet]

**Status:** Open · optional; it depends on Step 20's `BankImportMapper`, so it can't start before Step 20.

- CSV and MT940 parsers for PKO, mBank, ING, Santander, Millennium, Alior and Revolut, detecting
  Windows-1250 / ISO-8859-2 / UTF-8. Formats are in Appendix D. Pekao is listed there as unverified (no format
  found), so it stays out until someone has checked a real export.
- A preview, then the same `BankImportMapper` as Step 20 (source `.statement`), so a statement and a synced account
  de-duplicate against each other and a bill in a statement is adopted the same way.

**Handoff:** `session-handoff`, "Pick up here: Step 27c".

### Step 27c · Privacy policy and App Privacy label after bank sync [Haiku for docs; Ignacy for the App Privacy answers]

**Status:** Open · after Step 20. The third part of the old Step 27.

Bank sync changes what Pocket tells people, so the privacy documents are redone once it exists:
- The privacy policy (`PrivacyPolicyView`, `docs/app-store/privacy-policy.html`, the listings and the Carrd copy)
  names the provider, the data (transactions, balances, IBAN, name), the purpose, that nothing is kept on our side, the
  180-day consent, and how to revoke it (Appendix D, item 4). Step 19 item 7 words the promise; check the final text.
- **The App Privacy label changes** to Financial Info → Other Financial Info, App Functionality, Linked to You
  (conservative; ask a lawyer). Update `docs/app-store/app-privacy.md` and `docs/app-store/app-privacy-answers.md`,
  which both say bank sync is not built. Ignacy re-enters the answers in App Store Connect.
- A DPA with the provider is signed; a DPIA is written (recommended).
- `docs/security/incident-response.md` part 2 matches what Step 18 built.
- A last consistency pass over `docs/architecture.md` and `CLAUDE.md` for the bank steps (the "Project" paragraph and
  "Known gaps" still say bank sync is not built).

**Handoff:** `session-handoff`, "Pick up here: Step 28b".

### Step 28b · Regression with bank sync [verifier, plus a manual pass]

**Status:** Open · after Steps 20, 23 and 27c.

Run Step 28a again, then, on iPhone SE (3rd gen) and iPhone 17, in Polish and in English:
1. **Connect a sandbox bank.** Pass: the bank is picked, consent is given in the bank's own app or page (no login is typed
   into Pocket), accounts in the plan's currency can be turned on and the others read "Pocket works in %@ for now",
   and the first sync fills History.
2. **Review.** Pass: imported entries with a guessed category sit in "To review (N)" and Home says "N new transactions to
   check"; "Confirm all" clears both; imported entries counted in the budget before they were reviewed.
3. **A bill paid automatically.** Pass: a synced debit that matches an unpaid bill (its name or preset keyword, the
   amount within 1 %, due within 5 days) marks that occurrence paid with no second expense; Undo reopens it.
4. **A second sync.** Pass: syncing the same data again changes nothing.
5. **De-duplication.** Pass: a typed or Apple Pay entry with the same amount within 2 days is merged, not doubled, and a
   transfer between two connected accounts is ignored.
6. **Consent.** Pass: after a `consent_expired` answer Home shows "Reconnect %@"; the renewal reminder is planned 7 days
   before `validUntil` and holds no amount.
7. **Statement import (Step 23).** Pass: a real export from each covered bank previews and imports; importing it again
   adds nothing; a statement and a synced account don't double each other.
8. **Disconnect and Delete all data.** Pass: the consent is revoked at the provider first and then the Keychain token
   is removed; Disconnect keeps the imported entries; Delete all data leaves no bank and no broker key.
9. **The kill switch.** Pass: with `BANK_SYNC_ENABLED=false` the app shows "Bank sync is paused" and nothing else breaks.

**Before a public release with bank sync:**
- Run the `security-review` skill on the relay and on every bank and broker file.
- Fix what it finds.
- Consider an external penetration test of the relay.

**Handoff:** `session-handoff`, "Pick up here: ship the bank-sync release (the Release 1 checklist in Step 27.5 applies
again)".

---

## Verification (end to end)

- **Every step:** build, then its suites, then the full suite, then the simulator check.
- **Milestone checkpoints:** after Step 13.5, Step 13.6 and Step 27.5, and for the bank release after Step 20. The
  plan also asked for one after Steps 6, 10, 14 and 16, and nothing records that those were run, so the one after
  Step 13.5 covers their screens too. Each is the full suite, plus 10 minutes by hand on iPhone SE (3rd gen) at
  default and AX3 text sizes, in Polish.
- **Store safety:** the fixture-store test (Step 3), the CSV round trip (Step 4), and for the bank release a second
  bank sync that changes nothing (Step 20).
- **Release 1 (no bank sync)** is ready to submit when Step 28a passes on a device and, specifically:
  - **Brokers:** all four connect with a real read-only key, a key that can trade is refused where the API reports
    permissions, and `BrokerTests` (recorded answers) pass (Steps 21, 27.5, 28a).
  - **Apple Pay:** the parser and logger tests pass, and the Shortcuts automation runs the intent in a real
    background launch (Steps 22, 27.5, 28a).
  - **The widget:** it shows Home's number, every amount is `.privacySensitive()`, it reads "Open the app" before the
    first launch, and the `WidgetSummary` suite passes (Steps 3, 28a; Step 26 adds the goal widget if built).
  - **Prices:** live, then offline with the last price kept (Steps 8, 28a).
  - **Delete all data** leaves no Keychain key (Step 28a).
- **The bank release:** Step 28b.

---

## Appendix A: On-device AI, and how it looks for every iPhone

Researched October 2026.

- **Apple's on-device model** (Foundation Models) runs only on Apple Intelligence iPhones: 15 Pro and newer,
  the 16 and 17 families, and Air. iPhone 11–15 (non-Pro) and SE 2/3 report `.deviceNotEligible`. iOS 27
  supports the same iPhones as iOS 26, so the gap stays.
- **No Polish, Russian or Ukrainian yet.** Prompts throw `unsupportedLanguageOrLocale`; check
  `supportsLocale()`. For Pocket's main market, Apple's model is English-only today, even on a 17 Pro.
- **iOS 27** lets a Foundation Models session run other models (Core AI or MLX) through the `LanguageModel`
  protocol, explicitly for devices without Apple Intelligence. It needs iOS 27 as the minimum.
- **Private Cloud Compute** is open to third-party apps (free under 2M downloads), but the data leaves the
  phone, and it only works on Apple Intelligence devices anyway.
- **Small open models on older iPhones:**
  - 4 GB phones (11, 12, 12 mini, 13, 13 mini, SE 3) kill the app at about 2 GB, so at most a ~1B model at
    4-bit.
  - 6 GB phones (12 Pro, 13 Pro, 14, 15) fit ~1.7–2B.
  - The download is 250 MB to 1.1 GB, through Apple-hosted Background Assets (one report says ~68 % of
    on-demand downloads complete).
  - ~20–40 tokens/s.
  - Polish quality under 2B is weak (Bielik-1.5B scores ~41 on the Open PL leaderboard).
  - Prefer Apache-2.0 licences (Qwen3, Bielik).
- **Classic ML** runs everywhere: a Create ML text classifier, retrainable on-device. `NLEmbedding` doesn't
  cover PL, RU or UK; `NLContextualEmbedding` may (verify).

**Recommendation:**
1. **Now, on every iPhone, in all four languages:** the "learning" is statistics:
   - `SpendingEstimate`, `IncomeEstimate`
   - the smart split
   - the usual income day
   - repeat chips
   - keyword rules
   - the bank import's categorizer
   - deterministic insights (Step 24)

   It's private, testable and instant.
2. **Optional:** Apple Intelligence rephrasing where it's supported (Step 25).
3. **Later:** a bundled Create ML categorizer, and natural-language entry ("kawa 12 zł wczoraj") parsed by
   code, on every device.
4. **Once the minimum is iOS 27:** an opt-in downloadable Apache-2.0 model for 6 GB+ iPhones, for structured
   tasks only, behind the same `LanguageModel` interface.
5. **Avoid:** any LLM on 3–4 GB phones; free-form PL/RU/UK text from models under 2B; Private Cloud Compute;
   weights inside the app.

## Appendix B: Price data (Step 8)

Researched 2026-10-24, with endpoints tested live.
- **No key** is needed for any of these; calls go straight from the phone.
- Only the symbol or coin id is sent, **never quantities or amounts**, so the App Privacy label can stay "Data
  Not Collected" for price lookups (an IP used only to serve the request isn't "collected").
- Name every provider in the privacy policy, because an IP is personal data under GDPR.
- **The last price is always stored** (`lastUnitPriceE6`, `lastPriceAt`) and shown, with "as of" and an offline
  badge, whenever a fetch fails.

**Stocks and ETFs: Yahoo Finance** (Ignacy's choice, 2026-10-24, for a small user base)
- Symbols: GPW `PKN.WA`, XETRA `VWCE.DE`, London `.L` (pence, so divide by 100), US bare.
- Prices: `GET https://query1.finance.yahoo.com/v7/finance/spark?symbols=PKN.WA,AAPL&range=1d&interval=1d` →
  `spark.result[].response[0].meta.{regularMarketPrice,currency,regularMarketTime}`.
- Search: `GET https://query2.finance.yahoo.com/v1/finance/search?q=Orlen&quotesCount=10&newsCount=0` →
  `quotes[].{symbol,shortname,longname,exchDisp,quoteType}`. Rank `.WA` first.
- **Risk Ignacy accepted:**
  - Yahoo's terms forbid automated and commercial use.
  - App Review 5.2.2 can ask for proof of permission.
  - It can throttle (429) or change without notice.
- **Before a wide public launch, revisit:** EODHD (GPW coverage, B2B contract) or Twelve Data Venture
  ($499/mo), behind a proxy. `QuoteFeed` keeps that swap to one file. (Tracked in Step 27.5.)

**Crypto: CoinGecko** ("Powered by CoinGecko" shown)
- `GET https://api.coingecko.com/api/v3/simple/price?ids=bitcoin,ethereum&vs_currencies=pln&include_last_updated_at=true`
  → `{"bitcoin":{"pln":317216,"last_updated_at":1792846790}}`.
- Store the coin **id**.
- For an unsupported plan currency, ask for `usd` and convert.
- Search: `/api/v3/search?query=sol` → `coins[].{id,name,symbol,market_cap_rank}`.

**Gold and silver: gold-api.com** (commercial use allowed since 2026-09-10; don't send several requests a
second)
- `GET https://api.gold-api.com/price/XAU` (and `/XAG`) → `{price (USD per troy oz), currency, symbol, updatedAt}`.
- Grams: divide by 31.1034768.
- Gold fallback: NBP `GET https://api.nbp.pl/api/cenyzlota?format=json` → `[{"data":"2026-10-23","cena":510.42}]`,
  PLN per gram.

**Currency rates: NBP** ("Źródło: NBP")
- `GET https://api.nbp.pl/api/exchangerates/tables/A/?format=json`, plus `/tables/B/` weekly →
  `[{effectiveDate, rates:[{code, mid}]}]`.
- X → Y = `mid_X / mid_Y`, with PLN = 1.
- A 404 means no publication that day, so step back a day.
- Fallback: `GET https://api.frankfurter.dev/v1/latest?base=USD&symbols=PLN,EUR`.

**Refresh, honestly:**
- iOS may give no background time at all.
- Prices refresh on opening the app and on a timer while it's open; background refresh is a bonus.
- The setting reads "Update prices when older than …".

## Appendix C: Achievement catalog (Step 13)

Earned once, kept forever. Everything is computed from the store, except the "Nothing to log today" check-in.

| Family | Keys | Earned when |
|---|---|---|
| Safety net | `safetyNet.1`, `.3`, `.6`, `.12`, `.24`, `.36`, `.60` | liquid ÷ `SpendingEstimate.monthlyTotal` ≥ N months. Needs confidence ≥ `.medium`. `.6` = "Financially secure" |
| Logging streak | `streak.7`, `.14`, `.30`, `.60`, `.100`, `.200`, `.365`, `.730` | `Streak.longest` ≥ N |
| First steps | `start.firstEntry`, `start.goal`, `start.firstSave`, `start.netWorth`, `start.setupDone` | an entry; a goal; a contribution; an own item and (a debt or debts skipped); checklist complete |
| Goals | `goal.halfway`, `goal.reached.1`, `.3`, `.5` | main goal ≥ 50 %; N goals with `completedAt` |
| Debt | `debt.firstGone`, `debt.half`, `debt.free` | a debt that had a balance is at 0; a debt-free goal ≥ 50 %; there were debts and all are 0 |
| Below your means | `belowMeans.1`, `.3`, `.6`, `.12` | N consecutive complete months with income (per `IncomeEstimate` rules) above spending |
| Saving habit | `saver.3`, `.6`, `.12`, `saver.rate20` | N consecutive complete months with savings moved > 0; a month with savings ≥ 20 % of income |
| Net worth | `netWorth.aboveZero`, `.10k`, `.50k`, `.100k`, `.250k`, `.500k`, `.1m` | was below 0 (snapshot) and is now ≥ 0; net ≥ threshold × `GoalPresets.multiplier` |
| Investing | `invest.first`, `invest.three` | a priced, investment or retirement item; own items of 3 or more kinds |
| Connected | `connect.bank`, `connect.broker` | a bank connected; a broker connected |
| Bills on time (cuttable) | `bills.onTime.3`, `.6`, `.12` | N complete months where every due date has a linked payment ≤ due + 1 day |

**Titles:**
- **Safety net:** "First month covered", "Three months covered", "Financially secure", "A year of freedom",
  "Two years covered", "Three years covered", "Five years covered".
- **Streaks:** "%lld-day streak".
- **First steps:** "First entry", "Goal set", "First money saved", "Know your worth", "Clear picture".
- **Goals:** "Halfway there", "Goal reached", "Three goals reached", "Five goals reached".
- **Debt:** "One debt gone", "Half paid off", "Debt-free".
- **Below your means:** "Spent less than you earned: %lld months".
- **Saving:** "Saved every month: %lld months", "Saved a fifth".
- **Net worth:** "Above zero", "Net worth %@".
- **Investing:** "First investment", "Spread out".
- **Connected:** "Autopilot on", "Portfolio linked".
- **Bills:** "Bills on time: %lld months".

Each one also gets a one-line meaning ("You could live a month without income").

**Later, "financial wisdom":** short lessons on the Plan tab (why a safety net, 50/30/20, compound interest,
avalanche vs snowball, inflation, IKE/IKZE/PPK) → `learn.1`, `learn.5`, `learn.all`. They need content in four
languages.

## Appendix D: Bank sync, explained (Steps 17–23)

**Why it can't be fully on-device:**
- **Licence:** in Poland, reading bank accounts requires a licensed account-information provider (a KNF entry,
  or an EU licence used in Poland).
- **Aggregator:** an app can work under an aggregator's licence, but every route needs a server that holds the
  aggregator's secret key, and the aggregator itself receives the data.
- **FinanceKit:** Apple's private route (bank → Wallet → app) exists only in the US and UK, and isn't announced
  for the EU. Watch for it: it would remove the server.
- **Consent:** PSD2 requires the user's consent in the bank's app every **180 days**. Pocket reminds them
  (Step 19).
- **XTB:** closed its API on 2025-03-14, so it can't be connected. Its xStation exports exist (CSV/HTML), if a
  file import is ever wanted.

**Step 17 checklist (Ignacy):**
1. **The App Store account must be an organization:** guideline 5.1.1(ix) says financial-data apps come from a
   legal entity, and an individual developer's broker-token app was rejected in 2023. If it's individual, move
   to an organization account (D-U-N-S). This also bears on Release 1, because broker keys already ship: see the
   question in Step 27.5.
2. **Aggregator.**
   - **Enable Banking (recommended):**
     - covers PKO (approval in IKO), Pekao, Santander, mBank, ING, Millennium and Alior;
     - RS256 JWT, which works from serverless code;
     - a free restricted mode on your own accounts for development;
     - a production review.
   - **Kontomatik (alternative):**
     - Polish and licensed, with 24 institutions including Revolut, Nest and VeloBank;
     - deletes data after 24 h;
     - needs an **IP whitelist**, so a static-IP host.
   - Salt Edge Partners is a third option.
   - All price by quote: ask for the price per connected user, minimums, coverage, who is controller, and the
     DPA.
   - GoCardless Bank Account Data is closed to new signups.
3. **Relay hosting:**
   - Vercel **Pro** ($20/mo; Hobby is non-commercial only; the Vercel connector is set up in Claude), or
     Cloudflare Workers (the free tier allows commercial use).
   - Kontomatik would need a static egress IP instead.
4. **Legal:**
   - The privacy policy names the provider, the data (transactions, balances, IBAN, name), the purpose, no
     retention on our side, 180-day consent, and how to revoke.
   - **The App Privacy label changes** to Financial Info → Other Financial Info, App Functionality, Linked to
     You (conservative; ask a lawyer).
   - A DPA with the provider. A DPIA is recommended.
   - Salt Edge requires folding its end-user terms into ours.
5. **The promise:** "Calculated on your iPhone. If you connect a bank, your transactions come through <provider>
   to your iPhone; our server only passes them along and never stores them. Without a bank connection, nothing
   leaves your iPhone except the names of what you track to get prices."

**Relay design (Step 18).** Stateless; secrets in env; no database.

| Endpoint | Does |
|---|---|
| `GET /v1/banks?country=PL` | The provider's bank list (cached 1 day) → `[{id, name, logoURL}]` |
| `POST /v1/connections` `{bankId}` | Starts consent (valid_until = +180 days, redirect = `/v1/callback`) → `{authURL, state}` |
| `GET /v1/callback` | 302 → `budgetbys2g://bank-callback?code=…&state=…` (providers need an https redirect) |
| `POST /v1/connections/complete` `{code, state}` | Opens the session → `{connectionToken, validUntil, accounts:[{id, name, maskedIBAN, currency}]}` |
| `POST /v1/sync` `{connectionToken, accountId, since}` | → `{transactions:[{id, bookingDate, amount, currency, direction, status, counterparty, description}], balance:{amount, currency, asOf}}` |
| `DELETE /v1/connections` `{connectionToken}` | Revokes |

- `connectionToken` = the provider's session id plus the account ids, sealed with AES-GCM under the relay's key.
  Only the phone holds it, in the Keychain, so the relay needs no database.
- With the app in the foreground, the relay forwards the PSU IP and user agent, so banks' 4-a-day limits for
  background access don't apply.
- Enable Banking calls to map (**confirm the field names in their docs during Step 18**):
  - `GET /aspsps`
  - `POST /auth`
  - `POST /sessions`
  - `GET /accounts/{id}/transactions` (with `continuation_key` paging)
  - `GET /accounts/{id}/balances`
  - `DELETE /sessions/{id}`
- App Attest, device-bound tokens and the PKCE-style verifier are **required from the first production deploy**
  (Step 18, Appendix E).

**Statement formats (Step 23 fallback, from third-party import guides):**

| Bank | Format |
|---|---|
| PKO BP | CSV with ";", often Windows-1250, up to 12 months per export |
| mBank | CSV with "," or ";", headers vary by account type, full export on the web |
| ING | CSV (Data transakcji, Data waluty, Dane kontrahenta, Tytuł, Nr rachunku, Kwota transakcji, Waluta, Saldo po transakcji) or MT940 |
| Santander | CSV or MT940, up to 3 months per export |
| Millennium | CSV, UTF-8 or Windows-1250 |
| Alior | CSV, up to 3 months per export |
| Revolut | CSV per currency, from the app |
| Pekao | unverified |

**Brokers (Step 21):**
- **Trading 212:** API in beta, Invest and ISA accounts; key and secret as HTTP Basic; read scopes.
- **Interactive Brokers:** Flex Web Service, with a token valid up to 1 year, renewed yearly. Later.
- **Kraken:** granular read permissions.
- **Coinbase:** CDP "view" keys.
- **Binance:** read-only keys.
- **Revolut X:** read-only keys with an IP whitelist. Later.
- **Revolut personal:** no API; it's reachable through bank sync.
- **Zonda:** collapsed in 2026; never integrate it.

## Appendix E: Security and privacy of bank and broker connections

**Money can't be moved, by design:**
- Bank access is the EU's read-only account-information access (PSD2 AIS): balances and transactions. Pocket
  never asks for payment initiation, and neither the relay nor the provider can move money with this consent.
- The user signs in and confirms only in their bank's own app or website. Pocket never sees, stores or sends a
  bank login.
- Broker keys are read-only, never leave the phone, and keys that can trade or withdraw are refused wherever the
  API reports permissions.
- **The indirect risk:** leaked transaction history makes phishing more convincing. Hence data minimization and
  the in-app line "Pocket never asks for your bank password."

**Who could see what:**

| Place | Sees | For how long | Main threat | Protection |
|---|---|---|---|---|
| The bank | everything | (already does) | – | – |
| Licensed provider (Enable Banking / Kontomatik) | balances, transactions, IBAN, name | the consent's life (Kontomatik deletes after 24 h) | a breach at the provider | EU licence and supervision, contract and DPA, least retention |
| Pocket's relay | one sync's data, in transit | seconds; no database, no body logs | a takeover of the relay or its secrets exposes live traffic | App Attest, device-bound tokens, PKCE-style binding, secrets in the host's vault, 2FA, kill switch, minimization |
| The iPhone | the imported history | until deleted | a lost unlocked phone; backups | iOS data protection; App Lock offered on connect; tokens in the Keychain, this device only |
| Pocket's makers | nothing stored | – | an insider changing the relay to keep data | code review, the deploy audit log, 2FA, the published promise |
| A broker | already has the data | – | a key with too many rights | read-only keys; the phone talks to the broker directly |

**What changes compared with today:**
- Today a breach of Pocket exposes nothing, because there is no server. With bank sync there is a small,
  stateless server and a provider that holds data. That is the privacy cost, and only users who connect a bank
  carry it.
- **New attack surface:** the relay, and the consent callback. `ASWebAuthenticationSession` and the PKCE-style
  verifier protect the callback.
- **Legal duties:**
  - GDPR: a DPIA, and a breach notice to UODO and to users within 72 hours.
  - The privacy policy, and the App Privacy label (Financial Info).
  - An organization App Store account.
- **A trade-off kept from today** (D1): the store stays readable after the first unlock, so widgets and
  reminders work while the phone is locked. App Lock protects the app's screens, not its files, and a phone
  without a passcode protects nothing.

**Residual risk:**
- Very low for money.
- Moderate but managed for data. That's comparable to established budgeting apps with bank sync, and far below
  apps that ask for bank passwords (screen scraping), which Pocket never does.

**Incident response** (`docs/security/incident-response.md`; part 2 is the bank and relay playbook, finished in
Step 18):
1. Flip the kill switch.
2. Rotate the provider key and the sealing key. Old tokens stop working, and users reconnect.
3. Revoke sessions at the provider if needed.
4. Within 72 hours, notify UODO and the affected users.
5. Fix, review with the `security-review` skill, and re-enable.
