import Foundation

/// Paydays, bill due dates, goal dates and a net worth snapshot's day name a day, not an instant. They are
/// stored as the start of that day where they were entered, which is a different
/// instant from the start of the same day elsewhere: Oct 10 entered in Warsaw is
/// 18:00 on Oct 9 in New York, so `startOfDay` there moved every bill, payday and
/// reminder a day early (audit A2-03). Writers go through `store`, readers
/// through `day`.
///
/// The stored form stays a local start of day, rather than noon or a UTC
/// midnight: rows already stored need no rewrite (the widget and background
/// launches must not write), and a reader that skips `day`, like the CSV
/// export, reads a row at home exactly as before.
enum DayOnly {
    /// What a writer stores for the day `date` falls on in `calendar`.
    nonisolated static func store(_ date: Date, calendar: Calendar = .current) -> Date {
        calendar.startOfDay(for: date)
    }

    /// The start of the day a stored date names, in `calendar`.
    nonisolated static func day(_ stored: Date, calendar: Calendar = .current) -> Date {
        let local = calendar.startOfDay(for: stored)
        // Read in the zone it was written in (or one with the same offset).
        if local == stored { return local }
        // Written elsewhere: a start of day in a zone from UTC−12 to UTC+11:45 lies within 12 hours of
        // that day's UTC midnight, so the nearest UTC midnight names it. A tie (12:00 UTC) keeps the UTC
        // day: noon UTC was also how fixtures and older code wrote a day, and a UTC+12 writer abroad
        // only reads a day early, as before. Zone offsets are whole quarter hours; any other time
        // wasn't stored through `store`, and keeps its local day, as before.
        let seconds = stored.timeIntervalSinceReferenceDate
        guard seconds.truncatingRemainder(dividingBy: 900) == 0 else { return local }
        let utcMidnight = Date(timeIntervalSinceReferenceDate: ((seconds + 43_199) / 86_400).rounded(.down) * 86_400)
        // By Gregorian date in both zones: the phone's calendar may be another one, and the day is the same day in any.
        var utc = Calendar(identifier: .gregorian)
        utc.timeZone = TimeZone(identifier: "UTC") ?? .gmt
        var here = utc
        here.timeZone = calendar.timeZone
        let parts = utc.dateComponents([.year, .month, .day], from: utcMidnight)
        guard let date = here.date(from: parts) else { return local }
        return calendar.startOfDay(for: date)
    }
}

/// Due dates for anything that repeats every N months on a fixed day: a bill,
/// or a monthly payday.
///
/// Each occurrence is computed from the anchor's day of the month rather than
/// by stepping from the previous occurrence, so a bill due on the 31st falls on
/// Feb 28 (or 29) and is back on Mar 31, instead of drifting to the 28th for
/// good. Every returned date is the start of that day.
struct BillSchedule {
    /// The stored first due date read as a day here (`DayOnly.day`), once.
    let firstDue: Date
    let monthsBetween: Int
    let calendar: Calendar
    /// Bills don't exist before their first due date; a payday schedule
    /// anchored on some future payday does have earlier occurrences.
    let allowsEarlierOccurrences: Bool

    init(firstDue: Date, monthsBetween: Int, calendar: Calendar = .current, allowsEarlierOccurrences: Bool = false) {
        self.firstDue = DayOnly.day(firstDue, calendar: calendar)
        self.monthsBetween = monthsBetween
        self.calendar = calendar
        self.allowsEarlierOccurrences = allowsEarlierOccurrences
    }

    func occurrence(_ index: Int) -> Date {
        let anchor = calendar.dateComponents([.year, .month, .day], from: firstDue)
        let anchorMonth = calendar.date(from: DateComponents(year: anchor.year, month: anchor.month, day: 1)) ?? firstDue
        let month = calendar.date(byAdding: .month, value: index * max(1, monthsBetween), to: anchorMonth) ?? anchorMonth
        let daysInMonth = calendar.range(of: .day, in: .month, for: month)?.count ?? 28
        let day = min(anchor.day ?? 1, daysInMonth)
        return calendar.date(byAdding: .day, value: day - 1, to: month) ?? month
    }

    /// The first occurrence on or after `date`.
    func nextDue(onOrAfter date: Date) -> Date {
        occurrence(index(onOrAfter: date))
    }

    /// Whether `date` is the day of one of the occurrences.
    func isDue(on date: Date) -> Bool {
        calendar.isDate(nextDue(onOrAfter: date), inSameDayAs: date)
    }

    /// The index of the first occurrence on or after `date`.
    private func index(onOrAfter date: Date) -> Int {
        let target = calendar.startOfDay(for: date)
        var index = estimatedIndex(near: target)
        while index > minimumIndex, occurrence(index - 1) >= target { index -= 1 }
        while occurrence(index) < target { index += 1 }
        return index
    }

    /// The last occurrence strictly before `date`, if there is one.
    func previousDue(before date: Date) -> Date? {
        let target = calendar.startOfDay(for: date)
        var index = estimatedIndex(near: target)
        while occurrence(index) >= target {
            guard index > minimumIndex else { return nil }
            index -= 1
        }
        while occurrence(index + 1) < target { index += 1 }
        return occurrence(index)
    }

    /// The occurrence after a given one.
    func due(after date: Date) -> Date {
        nextDue(onOrAfter: calendar.date(byAdding: .day, value: 1, to: calendar.startOfDay(for: date)) ?? date)
    }

    /// Every occurrence in `[start, end)`.
    func dues(from start: Date, to end: Date) -> [Date] {
        var dates: [Date] = []
        var date = nextDue(onOrAfter: start)
        while date < end {
            dates.append(date)
            date = due(after: date)
        }
        return dates
    }

    /// How many occurrences before today an unpaid one is still owed. Every
    /// missed one stays due until it is paid or skipped (D11), so a year of
    /// rent nobody marked is a year of rent reserved; this only bounds the work
    /// per render and how far back a bill forgotten for years reaches.
    static let overdueLookBack = 12
    /// Paying further ahead than this isn't a thing anyone does.
    static let paidAheadLimit = 120

    /// The due date a bill is waiting to be paid for: its oldest occurrence
    /// that is neither paid nor skipped (`isClosed`), which may be long past.
    /// Never one from before the bill was added — entering "rent on the 10th"
    /// on the 20th doesn't mean this month's rent is late — nor more than
    /// `overdueLookBack` occurrences back.
    func outstandingDue(isClosed: (Date) -> Bool, createdAt: Date, today: Date) -> Date {
        var index = firstOwedIndex(createdAt: createdAt, today: today)
        // Stops at the first open one: at most the look-back plus one step for a bill paid on time (CR28).
        for _ in 0..<(Self.overdueLookBack + Self.paidAheadLimit) {
            let date = occurrence(index)
            if !isClosed(date) { return date }
            index += 1
        }
        return occurrence(index)
    }

    /// Every occurrence before `end` that is neither paid nor skipped, oldest
    /// first, from the same start as `outstandingDue`.
    func openDues(before end: Date, isClosed: (Date) -> Bool, createdAt: Date, today: Date) -> [Date] {
        var index = firstOwedIndex(createdAt: createdAt, today: today)
        var dates: [Date] = []
        for _ in 0..<(Self.overdueLookBack + Self.paidAheadLimit) {
            let date = occurrence(index)
            guard date < end else { break }
            if !isClosed(date) { dates.append(date) }
            index += 1
        }
        return dates
    }

    /// Where a bill's owed occurrences start: the creation day or
    /// `overdueLookBack` occurrences before today, whichever is later. The
    /// creation day only holds back past ones: a bill dated ahead of today's
    /// first due date is still due then.
    private func firstOwedIndex(createdAt: Date, today: Date) -> Int {
        let next = index(onOrAfter: today)
        let created = index(onOrAfter: createdAt)
        return min(next, max(created, next - Self.overdueLookBack))
    }

    static func reminderDate(forDue due: Date, daysBefore: Int, hour: Int, calendar: Calendar = .current) -> Date {
        let day = calendar.date(byAdding: .day, value: -daysBefore, to: calendar.startOfDay(for: due)) ?? due
        return calendar.date(bySettingHour: hour, minute: 0, second: 0, of: day) ?? day
    }

    private var minimumIndex: Int { allowsEarlierOccurrences ? Int.min / 2 : 0 }

    private func estimatedIndex(near date: Date) -> Int {
        let anchorMonth = calendar.dateComponents([.year, .month], from: firstDue)
        let targetMonth = calendar.dateComponents([.year, .month], from: date)
        let months = ((targetMonth.year ?? 0) - (anchorMonth.year ?? 0)) * 12
            + ((targetMonth.month ?? 0) - (anchorMonth.month ?? 0))
        return max(minimumIndex, months / max(1, monthsBetween))
    }
}

/// The stretch of time the current money has to last: from the last payday up
/// to (not including) the next one.
struct PayCycle: Equatable {
    let start: Date
    let end: Date
    /// False when there's no payday to count down to: the cycle is the calendar
    /// month (a salary with no payday set), or `isRolling`.
    let hasKnownPayday: Bool
    /// Irregular pay with no date for the next money (or one already past): the
    /// cycle ends `rollingDays` from today, whatever today is (D13, CR23). A
    /// month end would spread what's left over 3 days on Oct 29 and over 30
    /// on the 1st, though nothing renews then; this way the per-day number
    /// moves only when money is spent or earned.
    var isRolling = false

    /// Written as a literal "30" in the strings that name it, so they need no plural forms.
    static let rollingDays = 30

    /// Days from today until the cycle ends, counting today. Never below 1, so
    /// "per day" never divides by zero on the last day.
    func daysLeft(today: Date = .now, calendar: Calendar = .current) -> Int {
        let days = calendar.dateComponents([.day], from: calendar.startOfDay(for: today), to: end).day ?? 1
        return max(1, days)
    }

    func contains(_ date: Date) -> Bool {
        date >= start && date < end
    }

    /// A monthly amount (amounts mode's wants) as this cycle's share, by the rule `BudgetSnapshot.make`
    /// turns the monthly income into a paycheck: the whole of it for a monthly cycle (a calendar month
    /// too), 12/26 of it for two weeks. Irregular pay has no paycheck to follow, and 0 would leave a
    /// daily number of 0 for good, so it gets the cycle's days at a month's average length; however
    /// long the cycle runs, the per-day number stays capped by the money actually there. Rounded to the
    /// currency's minor units, like the paycheck `BudgetSnapshot.make` rounds.
    func share(ofMonthly amount: Decimal, cadence: PayCadence, currencyCode: String, calendar: Calendar = .current) -> Decimal {
        switch cadence {
        case .monthly: return amount
        case .biweekly: return NetWorthMath.rounded(amount * 12 / 26, currencyCode: currencyCode)
        case .irregular:
            let days = max(0, calendar.dateComponents([.day], from: start, to: end).day ?? 0)
            // 365.25 days a year over 12 months: the same month `SpendingEstimate.daysPerMonth` uses.
            return NetWorthMath.rounded(amount * Decimal(days) * 12 * 100 / 36_525, currencyCode: currencyCode)
        }
    }

    static func current(
        cadence: PayCadence,
        payAnchor: Date?,
        nextExpectedIncome: Date?,
        lastIncomeDate: Date?,
        today: Date = .now,
        calendar: Calendar = .current
    ) -> PayCycle {
        let todayStart = calendar.startOfDay(for: today)
        let month = MonthPeriod.current(calendar: calendar, referenceDate: today)
        let calendarMonth = PayCycle(start: month.start, end: month.end, hasKnownPayday: false)

        switch cadence {
        case .monthly:
            guard let payAnchor else { return calendarMonth }
            let schedule = BillSchedule(firstDue: payAnchor, monthsBetween: 1, calendar: calendar,
                                        allowsEarlierOccurrences: true)
            let next = schedule.due(after: todayStart)
            let start = schedule.previousDue(before: next) ?? todayStart
            return PayCycle(start: start, end: next, hasKnownPayday: true)

        case .biweekly:
            guard let payAnchor else { return calendarMonth }
            let anchor = DayOnly.day(payAnchor, calendar: calendar)
            let elapsed = calendar.dateComponents([.day], from: anchor, to: todayStart).day ?? 0
            let periods = Int((Double(elapsed) / 14).rounded(.down))
            let start = calendar.date(byAdding: .day, value: periods * 14, to: anchor) ?? todayStart
            let end = calendar.date(byAdding: .day, value: 14, to: start) ?? todayStart
            return PayCycle(start: start, end: end, hasKnownPayday: true)

        case .irregular:
            let start = lastIncomeDate.map { calendar.startOfDay(for: $0) }.map { min($0, todayStart) } ?? month.start
            if let expected = nextExpectedIncome.map({ DayOnly.day($0, calendar: calendar) }), expected > todayStart {
                return PayCycle(start: start, end: expected, hasKnownPayday: true)
            }
            // By calendar days, not seconds: a DST change in the window would make it 29 or 31.
            let end = calendar.date(byAdding: .day, value: rollingDays, to: todayStart) ?? month.end
            return PayCycle(start: start, end: end, hasKnownPayday: false, isRolling: true)
        }
    }

    /// The payday the current cycle counts down to, which Plan shows and a
    /// re-run of onboarding prefills. It goes by cadence: stepping a biweekly
    /// anchor by months moves it off its weekday, and saving that prefill
    /// would shift every later payday (audit A2-16).
    static func nextPayday(cadence: PayCadence, anchor: Date, today: Date = .now, calendar: Calendar = .current) -> Date {
        guard cadence != .irregular else { return DayOnly.day(anchor, calendar: calendar) }
        return current(cadence: cadence, payAnchor: anchor, nextExpectedIncome: nil, lastIncomeDate: nil,
                       today: today, calendar: calendar).end
    }
}

/// How much can be spent per day until payday. With a plan it's the wants
/// money (decision D8): the plan's share for spontaneous spending, less what
/// went on wants and the wants bills still due. Needs are the planned part,
/// paid through bills and the rest of the pay period's money. Without a usable
/// plan it's everything not already promised to bills or savings.
struct SafeToSpend: Equatable {
    /// The wants side of the pay period.
    struct Wants: Equatable {
        let budget: Decimal
        let spent: Decimal
        /// Unpaid bills filed under Wants (subscriptions), reserved from the
        /// budget like any bill so that paying one doesn't move the number.
        let unpaidBills: Decimal

        var left: Decimal { budget - spent - unpaidBills }
    }

    /// Why the pay period is short, so the message names the real cause
    /// instead of blaming bills when only the savings are missing (T15).
    enum ShortfallReason: Equatable {
        /// Bills and spending are over the income even with nothing saved.
        case overIncome
        /// Bills and spending fit the income, but not the savings on top.
        case savings
        /// The pay period is fine; wants spending has passed the wants budget.
        case wants
    }

    let savingsSetAside: Decimal
    /// What the pay period has left once savings, spending and every unpaid
    /// bill are covered. Negative when they exceed the income.
    let cycleLeft: Decimal
    /// Nil when there's no usable plan to split the income by.
    let wants: Wants?
    let daysLeft: Int

    /// The pool the per-day number is divided from. The wants money is capped
    /// by what the pay period has left: when rent takes more than the plan's
    /// needs share, following the plan's wants budget would eat into bills.
    var available: Decimal {
        guard let wants else { return cycleLeft }
        return min(wants.left, cycleLeft)
    }

    /// True when the pay period's leftover, not the wants budget, sets the number.
    var isLimitedByCycle: Bool {
        guard let wants else { return false }
        return cycleLeft < wants.left
    }

    var perDay: Decimal {
        guard available > 0 else { return 0 }
        return available / Decimal(daysLeft)
    }

    var shortfallReason: ShortfallReason? {
        if cycleLeft + savingsSetAside < 0 { return .overIncome }
        if cycleLeft < 0 { return .savings }
        if let wants, wants.left < 0 { return .wants }
        return nil
    }

    /// How far over the cause in `shortfallReason` is: the amount its message
    /// names, so Home and the widget quote the same figure.
    var shortfall: Decimal {
        switch shortfallReason {
        case .overIncome: -(cycleLeft + savingsSetAside)
        case .savings: -cycleLeft
        case .wants: -(wants?.left ?? 0)
        case nil: 0
        }
    }

    /// `shortfall` when the messages name it, else 0. Home's caption and the widget both print it in whole
    /// units, so one that rounds to 0 there isn't named: "You've spent 0 zł more" reads as a bug. Exactly half
    /// a unit prints as 0 too (the formatter rounds half to even), so it is hidden.
    var shownShortfall: Decimal {
        shortfall.roundedTo(scale: 0, mode: .bankers) > 0 ? shortfall : 0
    }

    /// `shortfallReason`, while `shownShortfall` is above 0.
    var shownShortfallReason: ShortfallReason? {
        shownShortfall > 0 ? shortfallReason : nil
    }

    static func compute(
        cycleIncome: Decimal,
        savingsSetAside: Decimal,
        spent: Decimal,
        unpaidBills: Decimal,
        wants: Wants? = nil,
        daysLeft: Int
    ) -> SafeToSpend {
        SafeToSpend(
            savingsSetAside: savingsSetAside,
            cycleLeft: cycleIncome - savingsSetAside - spent - unpaidBills,
            wants: wants,
            daysLeft: max(1, daysLeft)
        )
    }
}
