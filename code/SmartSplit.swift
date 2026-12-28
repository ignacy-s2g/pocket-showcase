import Foundation

/// A 50/30/20 split built from what the person really spends on needs, so the
/// plan's percentages follow their life instead of a template. Pure: no SwiftUI
/// and no strings.
struct SmartSplit: Equatable {
    let income: Decimal, needs: Decimal
    let needsPercent: Int, wantsPercent: Int, savingsPercent: Int

    var toGoals: Decimal { income * Decimal(savingsPercent) / 100 }
    /// Needs alone use the whole income: the screen says so instead of
    /// suggesting a split with nothing to split.
    var needsExceedIncome: Bool { needs >= income }

    /// Nil unless there is income and a needs figure to trust: below medium
    /// confidence the needs number is a guess about a few days, and a split
    /// built on it would be advice built on noise.
    ///
    /// Needs are rounded up to a step of 5, so the plan never promises less than
    /// the person spends; what is left is shared between goals and fun by
    /// `goalSharePercent`, goals rounding half up.
    static func suggest(income: Decimal, estimate: SpendingEstimate, goalSharePercent: Int) -> SmartSplit? {
        guard income > 0, estimate.monthlyNeeds > 0, estimate.confidence >= .medium else { return nil }
        let needs = estimate.monthlyNeeds

        // Two decimals first: Decimal division leaves tails like 40.0000…1, which
        // a plain ceiling would turn into 45.
        let exactPercent = (needs * 100 / income).roundedTo(scale: 2, mode: .plain)
        let needsPercent = min(100, multipleOf5(exactPercent, mode: .up))
        let rest = 100 - needsPercent

        let share = Decimal(min(100, max(0, goalSharePercent)))
        let savingsPercent = min(rest, max(0, multipleOf5(Decimal(rest) * share / 100, mode: .plain)))
        return SmartSplit(
            income: income, needs: needs,
            needsPercent: needsPercent, wantsPercent: rest - savingsPercent, savingsPercent: savingsPercent
        )
    }

    /// Whether the plan is far enough from the suggestion to be worth
    /// mentioning: one bucket 5 points off is a slider step, not a mismatch.
    func differs(from plan: AllocationPlan) -> Bool {
        abs(needsPercent - plan.needsPercent) >= 5
            || abs(wantsPercent - plan.wantsPercent) >= 5
            || abs(savingsPercent - plan.savingsPercent) >= 5
    }

    /// Writes the three percentages directly: they already total 100, so the
    /// plan's `rebalance` (which moves one bucket and shares the difference)
    /// has nothing to add.
    func apply(to plan: AllocationPlan) {
        plan.needsPercent = needsPercent
        plan.wantsPercent = wantsPercent
        plan.savingsPercent = savingsPercent
    }

    /// `mode` is `.up` for a ceiling and `.plain` for round half up; both for
    /// non-negative values, which is all the split has.
    private static func multipleOf5(_ value: Decimal, mode: NSDecimalNumber.RoundingMode) -> Int {
        let steps = (value / 5).roundedTo(scale: 0, mode: mode)
        return NSDecimalNumber(decimal: steps * 5).intValue
    }
}

/// When the Plan tab offers "Use this split". A pure rule so it is testable
/// without a view. `AllocationPlan.smartSplitDismissedMonth` is deliberately
/// not read here: only Home's "Not now" writes it (`HomeSuggestion`), and the
/// Plan tab, where the person asks for the split, always shows it.
enum PlanSplitRules {
    /// The smart split proposes percentages, which a plan split by amounts doesn't use, so neither
    /// the Plan tab's card nor Home's suggestion (through `showsUseThisSplit`) shows then.
    static func showsSmartSplit(plan: AllocationPlan?) -> Bool {
        plan?.splitMode != .amounts
    }

    /// Needs exceeding the income is a warning, not a split to apply: its
    /// 100 / 0 / 0 would zero out the person's fun and goal money. A percent plan with no wants share
    /// (Pay yourself first, 80/0/20) is a choice not to have a wants budget, so the suggestion
    /// doesn't offer one back; the Plan tab's card stays, without its button.
    static func showsUseThisSplit(suggestion: SmartSplit?, plan: AllocationPlan?) -> Bool {
        guard let suggestion, let plan, showsSmartSplit(plan: plan), !suggestion.needsExceedIncome,
              plan.hasWantsBudget else { return false }
        return suggestion.differs(from: plan)
    }
}

/// When Home offers the smart split. Unlike the Plan tab, Home is the screen people
/// open every day, so it is stricter: it waits until the bills are set up (the needs
/// figure leans on them) and stays quiet for the rest of the month after "Not now".
enum HomeSuggestion {
    static func shouldShow(
        suggestion: SmartSplit?, plan: AllocationPlan?, billsStepResolved: Bool, month: String
    ) -> Bool {
        guard billsStepResolved, let plan, plan.smartSplitDismissedMonth != month else { return false }
        return PlanSplitRules.showsUseThisSplit(suggestion: suggestion, plan: plan)
    }

    /// "yyyy-MM", the key `AllocationPlan.smartSplitDismissedMonth` holds.
    static func monthKey(for date: Date, calendar: Calendar = .current) -> String {
        let parts = calendar.dateComponents([.year, .month], from: date)
        return String(format: "%04d-%02d", parts.year ?? 0, parts.month ?? 0)
    }
}
