//
//  SmartSplitTests.swift
//  Budget by S2GTests
//
//  Step 6 of the goals-first plan: the split built from real needs.
//

import Foundation
import SwiftData
import Testing
@testable import Budget_by_S2G

@Suite("Smart split")
@MainActor
struct SmartSplitTests {
    private func dec(_ text: String) -> Decimal { Decimal(string: text)! }

    /// Built directly: the estimate's own rules are pinned in SpendingEstimateTests.
    private func estimate(
        needs: Decimal, _ confidence: SpendingEstimate.Confidence = .high
    ) -> SpendingEstimate {
        SpendingEstimate(
            everydayNeeds: needs, everydayWants: 0, billsNeeds: 0, billsWants: 0,
            daysOfData: 90, confidence: confidence
        )
    }

    private func split(
        income: Decimal, needs: Decimal, share: Int = 50, _ confidence: SpendingEstimate.Confidence = .high
    ) -> SmartSplit? {
        SmartSplit.suggest(income: income, estimate: estimate(needs: needs, confidence), goalSharePercent: share)
    }

    private func percents(_ split: SmartSplit?) -> [Int]? {
        split.map { [$0.needsPercent, $0.wantsPercent, $0.savingsPercent] }
    }

    @Test("5,000 income and 2,000 needs at a 50 % share is 40 / 30 / 30")
    func ignacysExample() throws {
        let result = try #require(split(income: 5_000, needs: 2_000))
        #expect(result.needsPercent == 40)
        #expect(result.wantsPercent == 30)
        #expect(result.savingsPercent == 30)
        #expect(result.toGoals == 1_500)
        #expect(result.needs == 2_000)
        #expect(result.income == 5_000)
        #expect(!result.needsExceedIncome)
    }

    @Test("4,100 of 5,000 needs 85, leaves 15, and 7.5 for goals rounds half up to 10")
    func halfUpRounding() throws {
        let result = try #require(split(income: 5_000, needs: 4_100))
        #expect(percents(result) == [85, 5, 10])
        #expect(result.toGoals == 500)
    }

    @Test("Needs are rounded up to the next step of 5")
    func needsRoundUp() throws {
        #expect(try #require(split(income: 5_000, needs: 2_050)).needsPercent == 45)   // 41 %
        #expect(try #require(split(income: 5_000, needs: 1)).needsPercent == 5)        // 0.02 %
    }

    @Test("Decimal noise past the second decimal doesn't push needs up a step")
    func noiseIsRoundedAway() throws {
        // 40.000008 % is 40.00 after rounding; 40.01 % is a real step up.
        #expect(try #require(split(income: 5_000, needs: dec("2000.0004"))).needsPercent == 40)
        #expect(try #require(split(income: 5_000, needs: dec("2000.5"))).needsPercent == 45)
    }

    @Test("Needs of the whole income or more give 100 / 0 / 0")
    func needsExceedIncome() throws {
        let over = try #require(split(income: 5_000, needs: 6_000))
        #expect(percents(over) == [100, 0, 0])
        #expect(over.needsExceedIncome)
        #expect(over.toGoals == 0)

        let equal = try #require(split(income: 5_000, needs: 5_000))
        #expect(percents(equal) == [100, 0, 0])
        #expect(equal.needsExceedIncome)

        let justUnder = try #require(split(income: 5_000, needs: 4_999))
        #expect(!justUnder.needsExceedIncome)
        #expect(justUnder.needsPercent == 100)   // 99.98 % rounds up to a step of 5
    }

    @Test("No needs, no income or too little data gives no suggestion")
    func nothingToSuggest() {
        #expect(split(income: 5_000, needs: 0) == nil)
        #expect(split(income: 0, needs: 2_000) == nil)
        #expect(split(income: -100, needs: 2_000) == nil)
        #expect(split(income: 5_000, needs: 2_000, .low) == nil)
        #expect(split(income: 5_000, needs: 2_000, .none) == nil)
    }

    @Test("Medium confidence is enough")
    func mediumIsEnough() {
        #expect(split(income: 5_000, needs: 2_000, .medium) != nil)
        #expect(split(income: 5_000, needs: 2_000, .high) != nil)
    }

    @Test("Needs come from both everyday spending and bills")
    func needsAddEverydayAndBills() throws {
        let estimate = SpendingEstimate(
            everydayNeeds: 800, everydayWants: 900, billsNeeds: 1_200, billsWants: 50,
            daysOfData: 90, confidence: .high
        )
        let result = try #require(SmartSplit.suggest(income: 5_000, estimate: estimate, goalSharePercent: 50))
        #expect(result.needs == 2_000)
        #expect(percents(result) == [40, 30, 30])
    }

    @Test("The goal share divides what is left: all, none, and a share outside 0...100 is clamped")
    func goalShare() throws {
        // 2,000 of 5,000 leaves 60 %.
        #expect(percents(split(income: 5_000, needs: 2_000, share: 100)) == [40, 0, 60])
        #expect(percents(split(income: 5_000, needs: 2_000, share: 0)) == [40, 60, 0])
        #expect(percents(split(income: 5_000, needs: 2_000, share: 150)) == [40, 0, 60])
        #expect(percents(split(income: 5_000, needs: 2_000, share: -20)) == [40, 60, 0])
        #expect(percents(split(income: 5_000, needs: 2_000, share: 25)) == [40, 45, 15])   // 15 exactly
        #expect(percents(split(income: 5_000, needs: 2_000, share: 33)) == [40, 40, 20])   // 19.8 to 20
        #expect(percents(split(income: 5_000, needs: 2_000, share: 40)) == [40, 35, 25])   // 24 to 25
    }

    @Test("Every suggestion totals 100 with no negative bucket, in steps of 5")
    func alwaysTotals100() throws {
        for needs in stride(from: 1, through: 6_500, by: 137) {
            for share in stride(from: 0, through: 100, by: 7) {
                let result = try #require(split(income: 5_000, needs: Decimal(needs), share: share))
                let all = [result.needsPercent, result.wantsPercent, result.savingsPercent]
                #expect(all.reduce(0, +) == 100, "needs \(needs), share \(share)")
                #expect(all.allSatisfy { $0 >= 0 && $0 % 5 == 0 }, "needs \(needs), share \(share)")
            }
        }
    }

    // MARK: - Plan

    private func makePlan(_ needs: Int, _ wants: Int, _ savings: Int) throws -> (ModelContainer, AllocationPlan) {
        let container = try ModelContainer(
            for: AppSchema.schema, configurations: [ModelConfiguration(isStoredInMemoryOnly: true)]
        )
        let context = ModelContext(container)
        let plan = AllocationPlan(currencyCode: "PLN")
        plan.needsPercent = needs
        plan.wantsPercent = wants
        plan.savingsPercent = savings
        context.insert(plan)
        return (container, plan)
    }

    @Test("It differs from the plan when any bucket is 5 points off or more")
    func differs() throws {
        let result = try #require(split(income: 5_000, needs: 2_000))   // 40 / 30 / 30
        let (container, same) = try makePlan(40, 30, 30)
        #expect(!result.differs(from: same))
        withExtendedLifetime(container) {}

        let (c1, fourOff) = try makePlan(44, 30, 26)
        #expect(!result.differs(from: fourOff), "4 points is a slider wobble")
        withExtendedLifetime(c1) {}

        let (c2, fiveOff) = try makePlan(45, 30, 25)
        #expect(result.differs(from: fiveOff), "exactly 5 points counts")
        withExtendedLifetime(c2) {}

        let (c3, defaults) = try makePlan(50, 30, 20)
        #expect(result.differs(from: defaults))
        withExtendedLifetime(c3) {}

        let (c4, wantsOff) = try makePlan(40, 20, 40)
        #expect(result.differs(from: wantsOff))
        withExtendedLifetime(c4) {}
    }

    @Test("Applying writes all three percentages")
    func apply() throws {
        let result = try #require(split(income: 5_000, needs: 4_100))   // 85 / 5 / 10
        let (container, plan) = try makePlan(50, 30, 20)
        result.apply(to: plan)
        #expect(plan.needsPercent == 85)
        #expect(plan.wantsPercent == 5)
        #expect(plan.savingsPercent == 10)
        #expect(plan.needsPercent + plan.wantsPercent + plan.savingsPercent == 100)
        #expect(!result.differs(from: plan))
        withExtendedLifetime(container) {}
    }
}
