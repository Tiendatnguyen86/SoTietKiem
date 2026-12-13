import Foundation

public enum CurrencyFormatter {
    public static func format(_ amountVND: Int64, mode: CurrencyDisplayMode, signed: Bool = false) -> String {
        let prefix: String
        if signed {
            if amountVND > 0 {
                prefix = "+"
            } else if amountVND < 0 {
                prefix = "-"
            } else {
                prefix = ""
            }
        } else {
            prefix = amountVND < 0 ? "-" : ""
        }

        let absValue = amountVND == Int64.min ? Int64.max : abs(amountVND)

        switch mode {
        case .compactK:
            return prefix + formatCompactK(absValue)
        case .fullVND:
            let grouped = formatGroupedInteger(absValue)
            return "\(prefix)\(grouped) ₫"
        }
    }

    private static func formatCompactK(_ absValue: Int64) -> String {
        if absValue == 0 {
            return "0k"
        }
        if absValue < 1_000 {
            return "\(absValue) ₫"
        }
        let thousands = absValue / 1_000
        let remainder = absValue % 1_000
        if remainder == 0 {
            return "\(formatGroupedInteger(thousands))k"
        }
        let decimalDigit = (remainder + 50) / 100
        if decimalDigit >= 10 {
            return "\(formatGroupedInteger(thousands + 1))k"
        }
        if decimalDigit == 0 {
            return "\(formatGroupedInteger(thousands))k"
        }
        return "\(formatGroupedInteger(thousands)),\(decimalDigit)k"
    }

    private static func formatGroupedInteger(_ value: Int64) -> String {
        let digits = String(value)
        guard digits.count > 3 else { return digits }

        var result = ""
        var count = 0
        for char in digits.reversed() {
            if count > 0 && count % 3 == 0 {
                result.append(".")
            }
            result.append(char)
            count += 1
        }
        return String(result.reversed())
    }

    /// Parses user input such as "50", "50k", "1.5tr", "125,000", or "125.000".
    /// When `defaultThousands` is true and no unit suffix is provided, values under 10_000 are interpreted as thousands ("50" -> 50_000).
    public static func parseUserInput(_ raw: String, defaultThousands: Bool = true) -> Int64? {
        let cleaned = raw
            .trimmingCharacters(in: .whitespacesAndNewlines)
            .lowercased()
            .replacingOccurrences(of: "đ", with: "")
            .replacingOccurrences(of: "₫", with: "")
            .replacingOccurrences(of: "vnd", with: "")
            .replacingOccurrences(of: "vnđ", with: "")
            .replacingOccurrences(of: " ", with: "")

        guard !cleaned.isEmpty else { return nil }

        var multiplier: Double = 1
        var numericString = cleaned

        if numericString.hasSuffix("tr") || numericString.hasSuffix("m") {
            multiplier = 1_000_000
            numericString = numericString
                .replacingOccurrences(of: "tr", with: "")
                .replacingOccurrences(of: "m", with: "")
        } else if numericString.hasSuffix("k") || numericString.hasSuffix("ng") {
            multiplier = 1_000
            numericString = numericString
                .replacingOccurrences(of: "ng", with: "")
                .replacingOccurrences(of: "k", with: "")
        }

        if multiplier > 1 {
            let normalized = numericString.replacingOccurrences(of: ",", with: ".")
            guard let decimalValue = Double(normalized), decimalValue >= 0 else { return nil }
            return Int64((decimalValue * multiplier).rounded())
        }

        let digitsOnly = numericString.filter(\.isNumber)
        guard !digitsOnly.isEmpty, let integerValue = Int64(digitsOnly) else { return nil }

        if defaultThousands && integerValue < 10_000 && !numericString.contains(".") && !numericString.contains(",") {
            return integerValue * 1_000
        }
        return integerValue
    }
}
