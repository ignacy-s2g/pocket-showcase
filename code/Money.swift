import Foundation

/// Converts between the integer minor-unit storage SwiftData/CloudKit require
/// and the `Decimal` values the rest of the app computes and displays with.
///
/// Money is never stored as `Decimal` directly: CloudKit has no decimal field
/// type, and Core Data's CloudKit bridge round-trips decimals through `Double`,
/// which can silently corrupt amounts. Integer minor units are exact.
enum Money {
    static func decimal(fromMinorUnits minorUnits: Int, currencyCode: String) -> Decimal {
        let fractionDigits = fractionDigits(for: currencyCode)
        let scale = Decimal(sign: .plus, exponent: -fractionDigits, significand: 1)
        return Decimal(minorUnits) * scale
    }

    static func minorUnits(fromDecimal amount: Decimal, currencyCode: String) -> Int {
        let fractionDigits = fractionDigits(for: currencyCode)
        let scale = Decimal(sign: .plus, exponent: fractionDigits, significand: 1)
        let scaled = (amount * scale).rounded()
        return NSDecimalNumber(decimal: scaled).intValue
    }

    /// Minor units of a currency with `fromDigits` decimals, re-read with `toDigits` so the number
    /// stays (D2: no exchange rates, 4333.33 PLN is 4333 JPY). Integer math, rounding half away
    /// from zero like `minorUnits(fromDecimal:currencyCode:)`. A non-zero amount never becomes 0:
    /// a 0 bill is "Varies" and a 0 expense is no expense, so 0.49 PLN in JPY is 1, the smallest
    /// unit, not 0. Saturates instead of overflowing; the keypad's 11 digits are far below that.
    static func rescaled(_ minorUnits: Int, fromDigits: Int, toDigits: Int) -> Int {
        guard minorUnits != 0, fromDigits != toDigits else { return minorUnits }
        var factor: UInt = 1
        for _ in 0..<abs(toDigits - fromDigits) { factor *= 10 }
        let magnitude: Int
        if toDigits > fromDigits {
            let (scaled, overflow) = minorUnits.magnitude.multipliedReportingOverflow(by: factor)
            magnitude = overflow || scaled > UInt(Int.max) ? Int.max : Int(scaled)
        } else {
            let (quotient, remainder) = minorUnits.magnitude.quotientAndRemainder(dividingBy: factor)
            let rounded = remainder * 2 >= factor ? quotient + 1 : quotient
            magnitude = max(1, Int(min(rounded, UInt(Int.max))))
        }
        return minorUnits < 0 ? -magnitude : magnitude
    }

    static func rescaled(_ minorUnits: Int, from currencyCode: String, to newCode: String) -> Int {
        rescaled(minorUnits, fromDigits: fractionDigits(for: currencyCode), toDigits: fractionDigits(for: newCode))
    }

    /// For the two stored values that are finer than a minor unit: a unit price
    /// (millionths of the major unit, because a coin can cost under one
    /// grosz) and a holding's quantity (hundred-millionths, a satoshi). Rounds
    /// half away from zero like `minorUnits(fromDecimal:currencyCode:)`, so
    /// 0.00012345 at 8 decimals is 12345 and 0.0000005 at 6 decimals is 1.
    static func scaledInt(_ value: Decimal, decimals: Int) -> Int {
        let scale = Decimal(sign: .plus, exponent: decimals, significand: 1)
        let scaled = (value * scale).rounded()
        return NSDecimalNumber(decimal: scaled).intValue
    }

    /// Largest scaled magnitude (exclusive) the checked conversions accept. `NSDecimalNumber.intValue` doesn't trap
    /// on a value outside `Int`, it hands back some other number, and an amount that arrives from a broker or a
    /// file must not become a wrong one silently. 10^15 sits well inside `Int` (about 9.2e18) and below 2^53
    /// (about 9.0e15), where a `Double` still holds every integer, so charts and sums that pass through one stay exact.
    static let checkedMagnitudeLimit: Decimal = 1_000_000_000_000_000

    /// `minorUnits(fromDecimal:currencyCode:)` for input that isn't trusted: nil for NaN, or for an amount whose
    /// minor units reach `checkedMagnitudeLimit`, instead of a wrong number.
    static func checkedMinorUnits(fromDecimal amount: Decimal, currencyCode: String) -> Int? {
        checkedScaled(amount, decimals: fractionDigits(for: currencyCode), below: checkedMagnitudeLimit)
    }

    /// `scaledInt(_:decimals:)` for input that isn't trusted: nil for NaN, or when the scaled value reaches `limit`.
    /// The bound is the caller's own, for a stored value that may legitimately be larger than `checkedMagnitudeLimit`: a
    /// holding's quantity at 8 decimals is bounded by what `Int` holds, and 10^15 would refuse anyone with more than
    /// ten million coins. `limit` must not exceed `Int.max`.
    static func checkedScaledInt(_ value: Decimal, decimals: Int, below limit: Decimal) -> Int? {
        checkedScaled(value, decimals: decimals, below: limit)
    }

    /// Most units a holding may hold: `Int.max` at 8 decimals is about 9.2e10, so this keeps a margin under it. The
    /// broker sync and the CSV import share it, so a holding one of them stores the other can read back.
    static let maxHoldingQuantity: Decimal = 90_000_000_000
    /// `maxHoldingQuantity` as the stored E8 integer (9e18, under `Int.max`).
    static let maxHoldingQuantityE8: Decimal = maxHoldingQuantity * 100_000_000
    /// Bound for a stored unit price at E6, exclusive: 2e18 admits 1e12 major units (the price feed's own ceiling)
    /// and stays under `Int.max`, where the default 10^15 would refuse BTC priced in IDR or VND.
    static let maxUnitPriceE6: Decimal = 2_000_000_000_000_000_000

    private static func checkedScaled(_ value: Decimal, decimals: Int, below limit: Decimal) -> Int? {
        guard !value.isNaN else { return nil }
        let scale = Decimal(sign: .plus, exponent: decimals, significand: 1)
        // A product too large for `Decimal` comes back NaN rather than trapping.
        let product = value * scale
        guard !product.isNaN else { return nil }
        let scaled = product.rounded()
        guard !scaled.isNaN, scaled.magnitude < limit else { return nil }
        return NSDecimalNumber(decimal: scaled).intValue
    }

    static func decimal(fromScaled value: Int, decimals: Int) -> Decimal {
        let scale = Decimal(sign: .plus, exponent: -decimals, significand: 1)
        return Decimal(value) * scale
    }

    static func formatted(minorUnits: Int, currencyCode: String) -> String {
        decimal(fromMinorUnits: minorUnits, currencyCode: currencyCode).currencyText(currencyCode)
    }

    /// The symbol shown beside an amount field. PLN reads "zł" in every app
    /// language (decision C7b): to a Polish user "PLN" looks like a bank
    /// statement, and English formatting would print the code. Other
    /// currencies take the locale's own symbol.
    static func displaySymbol(for currencyCode: String, locale: Locale = .current) -> String {
        if currencyCode == "PLN" { return "zł" }
        let formatter = NumberFormatter()
        formatter.numberStyle = .currency
        formatter.locale = locale
        formatter.currencyCode = currencyCode
        return formatter.currencySymbol ?? currencyCode
    }

    static func fractionDigits(for currencyCode: String) -> Int {
        Locale.current.currencyFractionDigits(forCurrencyCode: currencyCode) ?? 2
    }

    /// How many fraction digits a headline amount (Home's goal hero and its four numbers) prints: 0 when the
    /// amount, rounded to the currency's own minor units, is a whole number (always for a currency without
    /// minor units, such as JPY), else the currency's full number of digits (3 for KWD). Row amounts never
    /// come through here; they always show them.
    static func headlineFractionLength(for amount: Decimal, currencyCode: String) -> Int {
        let digits = fractionDigits(for: currencyCode)
        guard digits > 0 else { return 0 }
        // Rounded the way the number formatter rounds (half to even), so 2 340,004, which would print as
        // "2 340,00", counts as whole.
        var value = amount
        var rounded = Decimal()
        NSDecimalRound(&rounded, &value, digits, .bankers)
        var whole = Decimal()
        NSDecimalRound(&whole, &rounded, 0, .down)
        return rounded == whole ? 0 : digits
    }
}

extension Decimal {
    /// Every amount the app displays goes through here, so PLN reads "zł" in
    /// fields and formatted amounts alike, whatever the app language. The number
    /// keeps the locale's separators ("4,500.00 zł" in English, "4500,00 zł" in
    /// Polish, which is what `.currency` prints there anyway). `locale` is for
    /// the widget, whose environment locale is the only one a preview carries.
    func currencyText(_ currencyCode: String, fractionLength: Int? = nil, locale: Locale = .current) -> String {
        if currencyCode == "PLN" {
            let digits = fractionLength ?? Money.fractionDigits(for: currencyCode)
            return formatted(.number.precision(.fractionLength(digits)).locale(locale)) + "\u{00A0}zł"
        }
        let style = Decimal.FormatStyle.Currency(code: currencyCode, locale: locale)
        if let fractionLength {
            return formatted(style.precision(.fractionLength(fractionLength)))
        }
        return formatted(style)
    }

    /// A headline amount: `currencyText` with the minor units left out only when they are zero
    /// (`Money.headlineFractionLength`), so "2 340 zł" but "2 340,50 zł".
    func headlineText(_ currencyCode: String, locale: Locale = .current) -> String {
        currencyText(
            currencyCode,
            fractionLength: Money.headlineFractionLength(for: self, currencyCode: currencyCode),
            locale: locale
        )
    }

    /// For charts and progress views only, which take `Double`. Never store or
    /// add up money this way.
    var doubleValue: Double {
        NSDecimalNumber(decimal: self).doubleValue
    }
}

private extension Decimal {
    func rounded() -> Decimal {
        var result = Decimal()
        var value = self
        NSDecimalRound(&result, &value, 0, .plain)
        return result
    }
}

private extension Locale {
    /// `Locale.Currency` doesn't expose fraction digits directly; look them up
    /// through the currency's own formatting behavior instead.
    func currencyFractionDigits(forCurrencyCode code: String) -> Int? {
        Locale.commonCurrencyFractionDigits[code]
    }
}

private extension Locale {
    /// A small table for currencies without exactly 2 minor units. Everything
    /// not listed here defaults to 2, which covers the vast majority of currencies.
    /// The ISO 4217 zero-digit codes are here too: a store that held one at 2 digits is
    /// rescaled once by `StoreCurrency.migrateZeroDigitCodes`.
    static let commonCurrencyFractionDigits: [String: Int] = [
        "JPY": 0, "KRW": 0, "VND": 0, "HUF": 0, "ISK": 0,
        "BIF": 0, "CLP": 0, "DJF": 0, "PYG": 0, "UYI": 0, "UGX": 0, "XAF": 0, "XOF": 0, "XPF": 0, "VUV": 0, "KMF": 0, "RWF": 0, "GNF": 0,
        "BHD": 3, "IQD": 3, "JOD": 3, "KWD": 3, "OMR": 3, "TND": 3
    ]
}
