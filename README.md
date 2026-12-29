# Pocket

Aplikacja na iPhone'a do budżetu dla osób w wieku 18–26 lat. Na ekranie głównym jest cel, na który zbierasz, a obok niego
kwota wolna do wydania dziennie aż do wypłaty. Działa bez konta i bez serwera Pocket: dane zostają na telefonie.

*An iPhone budgeting app for 18–26 year olds: goals first, with a daily "free to spend until payday" figure. No account,
no Pocket server, data stays on the phone. Summary in English; the technical documents below are written in English.*

| Home | Plan | Wydatki |
|---|---|---|
| <img src="screenshots/home.jpg" width="240"> | <img src="screenshots/plan.jpg" width="240"> | <img src="screenshots/expenses.jpg" width="240"> |

Zrzuty pokazują przykładowe dane.

## Co potrafi

- cele: poduszka finansowa, wartość netto, wyjście z długów, odkładanie na konkretną rzecz
- rachunki z przypomnieniami, plan 50/30/20 z podziałem wyliczanym z wydatków
- majątek i długi z cenami na żywo, opcjonalne połączenia z brokerami tylko do odczytu
- widżety, logowanie płatności Apple Pay przez Skróty, cztery języki (en, pl, ru, uk)

## Technika

Swift, SwiftUI, SwiftData, WidgetKit, Swift Testing, iOS 26+. Kwoty liczone są na liczbach całkowitych w groszach.

## Jak pracuję

Kod powstaje z pomocą Claude Code. Projekt prowadzą spisane zasady i plan podzielony na kroki, a agenci mają osobne role:
budowanie, przegląd zmian, testy.

- [CLAUDE.md](CLAUDE.md): zasady projektu
- [.claude/](.claude/): definicje agentów
- [docs/plan-goals-first.md](docs/plan-goals-first.md): plan krok po kroku
- [docs/architecture.md](docs/architecture.md): architektura
- [docs/design/pocket-and-coin.md](docs/design/pocket-and-coin.md): styl wizualny

## Wybrane fragmenty kodu

- [Money.swift](code/Money.swift): pieniądze jako liczby całkowite
- [BudgetCycle.swift](code/BudgetCycle.swift): daty od wypłaty do wypłaty
- [SmartSplit.swift](code/SmartSplit.swift) i [testy](code/SmartSplitTests.swift)
- [GoalHeroCard.swift](code/GoalHeroCard.swift): widok SwiftUI

To wizytówka, nie pełne repozytorium: z tych plików nie da się zbudować aplikacji, a część odnośników w dokumentach
prowadzi do plików, których tu nie ma. Pełny kod pokażę na prośbę. Wszelkie prawa zastrzeżone.
