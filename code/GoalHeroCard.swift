import SwiftUI
import SwiftData

/// Home's lead card, on denim: the main goal as a figure and a seam that ends in a coin, then a row with its
/// percentage and when it would be reached on the left and a compact "Add money" capsule on the right. The
/// goal's name (with its chevron) and the figures open the Plan tab, where the goal and the plan behind it
/// live; the capsule opens the goal's "Add money" sheet, which `DashboardView` presents. With no goal it asks for one, and the setup checklist leaves its own goal row out.
///
/// Reads the same sources as `PlanTabView` (`GoalProgress` over `NetWorthMath`,
/// `SpendingEstimate` and `IncomeEstimate`), so the two screens always agree.
struct GoalHeroCard: View {
    let plan: AllocationPlan?
    let expenses: [Expense]
    let bills: [RecurringBill]
    let estimate: SpendingEstimate
    /// The monthly income estimate, as `PlanTabView` passes it to `GoalProgress`.
    let income: Decimal
    /// Where "Choose your goal" goes: the same goal editor the checklist's goal row opened.
    let onChooseGoal: () -> Void
    /// Where "Add money" goes, as on the goal's own screen.
    let onAddMoney: (SavingsGoal) -> Void
    /// Called once each time the goal is reached while the card is on screen (the same crossing that pops the
    /// coin), so Home can show the reached sheet. Not called for an estimate, which never completes a goal.
    var onReached: (SavingsGoal) -> Void = { _ in }

    @Query(sort: \SavingsGoal.sortIndex) private var allGoals: [SavingsGoal]
    @Query(sort: [SortDescriptor(\NetWorthItem.sortIndex), SortDescriptor(\NetWorthItem.createdAt)])
    private var items: [NetWorthItem]

    @Environment(AppRouter.self) private var router
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    /// Counts how often the goal was reached while the card was on screen; the badge and the coin key
    /// their one-time pop on it. A counter, not a stored flag: nothing remembers a goal as
    /// "already celebrated", so reaching it again after a withdrawal plays again.
    @State private var reachedPulse = 0

    private static let cornerRadius: CGFloat = 28
    /// Small text on denim: white at 86% or more, the contrast the palette tests pin.
    private static let secondaryInk = Color.pocketOnHero.opacity(0.86)

    /// A goal deleted from its detail screen is still in the query for a render or two,
    /// and reading a deleted model can trap (as in `PlanTabView.goals`).
    private var goals: [SavingsGoal] {
        allGoals.filter { !$0.isArchived && !$0.isDeleted && $0.modelContext != nil }
    }

    var body: some View {
        if let goal = GoalProgress.mainGoal(in: goals) {
            let totals = NetWorthMath.totals(items: items, expenses: expenses)
            let status = GoalProgress.status(
                of: goal, totals: totals, estimate: estimate, income: income, plan: plan, expenses: expenses
            )
            // One seen value for everything that moves, so the amount rolls and the seam fills together
            // when Home comes back after a save. The id starts over for another goal, so its figures
            // never roll from the old goal's.
            SeenValue(value: status) { content(goal, $0) }
                .id(goal.persistentModelID)
                .heroChrome(cornerRadius: Self.cornerRadius)
        } else {
            noGoal
        }
    }

    private func openPlan() { router.selectedTab = .plan }

    // MARK: Goal

    private func content(_ goal: SavingsGoal, _ status: GoalStatus) -> some View {
        VStack(alignment: .leading, spacing: 14) {
            Button(action: openPlan) { figures(goal, status) }
                .buttonStyle(PressableRowStyle())
            if status.hasTarget {
                bottomRow(goal, status)
                statusExtras(goal, status)
            } else {
                addMoneyButton(goal)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        // The seen fraction, so it crosses 1 when the seam does and never on the card's first appearance.
        .goalReachedTracking(fraction: status.fraction, pulse: $reachedPulse)
        .onChange(of: reachedPulse) { _, _ in
            if status.isReached { onReached(goal) }
        }
    }

    /// The name, the amount and the seam: one element for VoiceOver.
    private func figures(_ goal: SavingsGoal, _ status: GoalStatus) -> some View {
        VStack(alignment: .leading, spacing: 14) {
            titleRow(goal)
            if status.hasTarget {
                VStack(alignment: .leading, spacing: 6) {
                    AmountText(
                        amount: status.current, currencyCode: goal.currencyCode, size: 58,
                        symbolColor: Self.secondaryInk, hidesZeroFraction: true
                    )
                    .foregroundStyle(Color.pocketOnHero)
                    .lineLimit(1)
                    .minimumScaleFactor(0.5)
                    // The same roll as the four numbers; the Double only orders its direction.
                    .contentTransition(.numericText(value: status.current.doubleValue))
                    .motionAwareAnimation(.settle, value: status)

                    savedOfLine(goal, status)
                        .font(.pocket(.body))
                        .foregroundStyle(Self.secondaryInk)
                        .fixedSize(horizontal: false, vertical: true)
                }

                GoalSeam(fraction: status.fraction, style: .onDenim, coinSize: 24, reachedPulse: reachedPulse, holdsUntilSeen: false)
            } else {
                noTargetText
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .foregroundStyle(Color.pocketOnHero)
        .contentShape(.rect)
        .accessibilityElement(children: .combine)
    }

    private func titleRow(_ goal: SavingsGoal) -> some View {
        HStack(spacing: 10) {
            Text(goal.name)
                .font(.pocket(.cardTitle))
                .multilineTextAlignment(.leading)
                .fixedSize(horizontal: false, vertical: true)
                .frame(maxWidth: .infinity, alignment: .leading)
            Image(systemName: "chevron.right")
                .font(.footnote.weight(.semibold))
                .foregroundStyle(Self.secondaryInk)
                .accessibilityHidden(true)
        }
    }

    /// "saved of 5 000 zł", worded by what the goal measures. The figure above is the goal's current amount.
    private func savedOfLine(_ goal: SavingsGoal, _ status: GoalStatus) -> Text {
        let target = status.target.headlineText(goal.currencyCode)
        switch goal.kind {
        case .safetyNet, .saveFor: return Text("saved of \(target)")
        case .netWorth: return Text("net worth of \(target)")
        case .debtFree: return Text("paid off of \(target)")
        }
    }

    // MARK: Percentage and pace

    /// The percentage and the pace line on the left (one element for VoiceOver, which reads the percent) and the
    /// "Add money" capsule on the right. When the one-line row doesn't fit (a long status such as "Goal
    /// reached" in a narrow language, or a large text size), the status keeps its own line and the capsule
    /// goes below it, leading-aligned.
    private func bottomRow(_ goal: SavingsGoal, _ status: GoalStatus) -> some View {
        ViewThatFits(in: .horizontal) {
            HStack(alignment: .center, spacing: 12) {
                percentAndPace(goal, status, oneLine: true)
                    .frame(maxWidth: .infinity, alignment: .leading)
                addMoneyButton(goal)
            }
            VStack(alignment: .leading, spacing: 12) {
                percentAndPace(goal, status, oneLine: false)
                addMoneyButton(goal)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
    }

    /// The percentage in front of the pace line, since a seam cannot print it inside itself.
    private func percentAndPace(_ goal: SavingsGoal, _ status: GoalStatus, oneLine: Bool) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: 6) {
            Text(SeamGeometry.printed(SeamGeometry.clamped(status.fraction)), format: .percent.precision(.fractionLength(0)))
                .font(.pocket(.rowTitle))
                .fixedSize()
                .contentTransition(.numericText(value: status.fraction))
                .motionAwareAnimation(.goalFill, value: status.fraction)
            paceLine(goal, status)
                .font(.pocket(.body))
                .foregroundStyle(Self.secondaryInk)
                .lineLimit(oneLine ? 1 : nil)
                .fixedSize(horizontal: oneLine, vertical: !oneLine)
        }
        .foregroundStyle(Color.pocketOnHero)
        .accessibilityElement(children: .combine)
    }

    private func addMoneyButton(_ goal: SavingsGoal) -> some View {
        Button { onAddMoney(goal) } label: {
            Label("Add money", systemImage: "plus")
        }
        .buttonStyle(CoinButtonStyle())
        // Never squeezed to two lines by the status beside it: the row falls back instead.
        .fixedSize(horizontal: true, vertical: false)
    }

    /// The percentage in front of the pace line, since a seam cannot print it inside itself.
    private func percentAndPace(_ goal: SavingsGoal, _ status: GoalStatus) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: 6) {
            Text(SeamGeometry.printed(SeamGeometry.clamped(status.fraction)), format: .percent.precision(.fractionLength(0)))
                .font(.pocket(.rowTitle))
                .fixedSize()
                .contentTransition(.numericText(value: status.fraction))
                .motionAwareAnimation(.goalFill, value: status.fraction)
            paceLine(goal, status)
                .font(.pocket(.body))
                .foregroundStyle(Self.secondaryInk)
                .fixedSize(horizontal: false, vertical: true)
        }
        .foregroundStyle(Color.pocketOnHero)
        .accessibilityElement(children: .combine)
    }

    /// Words next to the colour: a reached goal says so, and a pace is a date. A debt-free goal with no debt
    /// payments has no pace to project, and says nothing.
    @ViewBuilder
    private func paceLine(_ goal: SavingsGoal, _ status: GoalStatus) -> some View {
        if status.isReached {
            Label {
                Text("Goal reached")
            } icon: {
                Image(systemName: "checkmark.seal.fill")
                    .goalReachedPop(trigger: reachedPulse)
            }
        } else if let months = monthsToReach(goal, status) {
            let date = GoalProgress.reachDate(months: months, from: .now, calendar: .current)
                .formatted(.dateTime.month(.wide).year())
            Text("On track: \(date)")
        } else if goal.kind != .debtFree, status.target > status.current {
            Text("Set aside money in your plan to see when you'll get there")
        }
    }

    /// When the goal would be reached at its current pace, as on the goal's own screen. Nil past the target on
    /// paper (an estimate), with no pace, or further out than 50 years.
    private func monthsToReach(_ goal: SavingsGoal, _ status: GoalStatus) -> Int? {
        let remaining = max(0, status.target - status.current)
        guard remaining > 0 else { return nil }
        let pace = GoalProgress.monthlyPace(
            goal: goal, plan: plan, income: income, items: items, bills: bills, expenses: expenses,
            estimate: estimate
        )
        guard let months = GoalProgress.monthsToReach(remaining: remaining, perMonth: pace), months <= 600 else { return nil }
        return months
    }

    /// The safety net's months covered and the estimate chip, under the percentage.
    @ViewBuilder
    private func statusExtras(_ goal: SavingsGoal, _ status: GoalStatus) -> some View {
        if goal.kind == .safetyNet || status.isEstimate {
            VStack(alignment: .leading, spacing: 6) {
                if goal.kind == .safetyNet {
                    let covered = (status.monthsCovered ?? 0).formatted(.number.precision(.fractionLength(0...1)))
                    Text("\(covered) of \(goal.safetyNetMonths) months covered")
                        .font(.pocket(.bodySmall))
                        .foregroundStyle(Self.secondaryInk)
                        .fixedSize(horizontal: false, vertical: true)
                }
                if status.isEstimate {
                    Text("Estimate")
                        .font(.pocket(.bodySmallStrong))
                        .padding(.horizontal, 8)
                        .padding(.vertical, 2)
                        .foregroundStyle(Color.pocketOnHero)
                        .background(Color.pocketOnHero.opacity(0.18), in: .capsule)
                }
            }
        }
    }

    /// A safety net with no income or spending yet: no number to show, only what it needs.
    private var noTargetText: some View {
        Text("Add your income or log a week of spending, and your target shows up here.")
            .font(.pocket(.body))
            .foregroundStyle(Self.secondaryInk)
            .fixedSize(horizontal: false, vertical: true)
    }

    // MARK: No goal

    private var noGoal: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("Pick what you're working toward and your progress shows up here.")
                .font(.pocket(.body))
                .foregroundStyle(Self.secondaryInk)
                .fixedSize(horizontal: false, vertical: true)
            Button(action: onChooseGoal) {
                Text("Choose your goal").frame(maxWidth: .infinity)
            }
            .buttonStyle(CoinButtonStyle())
        }
        .heroChrome(cornerRadius: Self.cornerRadius)
    }
}

// MARK: Denim chrome and the coin button

extension View {
    /// The denim goal card: padded clear of the two stitch rows (insets 7 and 11), white text, the rivets.
    func heroChrome(cornerRadius: CGFloat) -> some View {
        padding(EdgeInsets(top: 24, leading: 24, bottom: 22, trailing: 24))
            .frame(maxWidth: .infinity, alignment: .leading)
            .foregroundStyle(Color.pocketOnHero)
            .denimSurface(cornerRadius: cornerRadius)
            .stitchedEdge(cornerRadius: cornerRadius, insets: [7, 11], rivets: (10, 9))
            .rivets(size: 10, inset: 9)
    }
}

/// The gold capsule on the denim card: coin fill, 15 pt semibold ink label (`pocketOnCoin`), 40 pt tall at the
/// default text size and growing with it; the tap area reaches 44. A faint light along the top edge and a
/// short shadow lift it off the denim; pressed, the shadow tightens so it sinks rather than only shrinks.
struct CoinButtonStyle: ButtonStyle {
    @Environment(\.colorSchemeContrast) private var contrast

    func makeBody(configuration: Configuration) -> some View {
        let pressed = configuration.isPressed
        configuration.label
            .font(.pocket(.rowTitle))
            .foregroundStyle(Color.pocketOnCoin)
            .multilineTextAlignment(.center)
            .padding(.horizontal, 16)
            .padding(.vertical, 10)
            .frame(minHeight: 40)
            .background {
                // Increase Contrast keeps the plain gold: the sheen and the shadow are decoration.
                if contrast == .increased {
                    Capsule().fill(Color.pocketCoin)
                } else {
                    Capsule()
                        .fill(Color.pocketCoin)
                        // A touch darker towards the bottom, within the same gold.
                        .overlay(Capsule().fill(.linearGradient(colors: [.white.opacity(0.06), .black.opacity(0.05)],
                                                                startPoint: .top, endPoint: .bottom)))
                        .overlay(Capsule().strokeBorder(.linearGradient(colors: [.white.opacity(pressed ? 0.07 : 0.1), .clear],
                                                                        startPoint: .top, endPoint: .center), lineWidth: 1))
                        .shadow(color: .black.opacity(pressed ? 0.1 : 0.13), radius: pressed ? 1 : 3, y: pressed ? 0.5 : 1.5)
                }
            }
            .contentShape(.capsule.inset(by: -2))
            .buttonPress(pressed, dimmedTo: 0.85)
    }
}

#Preview {
    GoalHeroCard(
        plan: nil, expenses: [], bills: [], estimate: SpendingEstimate.make(expenses: [], bills: []), income: 0,
        onChooseGoal: {}, onAddMoney: { _ in }
    )
    .padding()
    .environment(AppRouter())
    .modelContainer(PreviewData.container)
}
