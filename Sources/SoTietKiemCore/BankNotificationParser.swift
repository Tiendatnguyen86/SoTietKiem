import Foundation

public enum BankNotificationParser {
    private struct BankPattern: Sendable {
        let code: String
        let keywords: [String]
    }

    private static let knownBanks: [BankPattern] = [
        BankPattern(code: "MB", keywords: ["mbbank", "mb bank", "mb:", "mb ", "tkmbb", "mb-"]),
        BankPattern(code: "TP", keywords: ["tpbank", "tp bank", "tienphong", "tp:", "tp "]),
        BankPattern(code: "VCB", keywords: ["vietcombank", "vcb"]),
        BankPattern(code: "TCB", keywords: ["techcombank", "tcb"]),
        BankPattern(code: "ACB", keywords: ["acb"]),
        BankPattern(code: "BIDV", keywords: ["bidv"]),
        BankPattern(code: "VTB", keywords: ["vietinbank", "ctg", "ipay"]),
        BankPattern(code: "VPB", keywords: ["vpbank", "vpb"]),
        BankPattern(code: "STB", keywords: ["sacombank", "stb"]),
        BankPattern(code: "MOMO", keywords: ["momo"]),
        BankPattern(code: "ZALO", keywords: ["zalopay"]),
    ]

    public static func parse(_ text: String, referenceDate: Date = Date()) -> ParsedBankAlert? {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return nil }

        let lowered = trimmed.lowercased()
        let bankCode = detectBankCode(in: lowered)
        let accountHint = extractAccountHint(from: trimmed)

        guard let (deltaSign, amountVND) = extractDeltaAmount(from: trimmed) else {
            return nil
        }

        let kind = inferKind(deltaSign: deltaSign, loweredText: lowered)
        let balanceAfterVND = extractBalanceAfter(from: trimmed)
        let parsedDate = extractDate(from: trimmed, fallback: referenceDate)
        let note = extractNote(from: trimmed, bankCode: bankCode, kind: kind)

        return ParsedBankAlert(
            bankCode: bankCode,
            accountHint: accountHint,
            kind: kind,
            amountVND: amountVND,
            balanceAfterVND: balanceAfterVND,
            note: note,
            date: parsedDate,
            rawText: trimmed
        )
    }

    public static func parseBatch(_ text: String, referenceDate: Date = Date()) -> [ParsedBankAlert] {
        let lines = text
            .components(separatedBy: .newlines)
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }

        if lines.count <= 1 {
            if let single = parse(text, referenceDate: referenceDate) {
                return [single]
            }
            return []
        }

        let lineResults = lines.compactMap { parse($0, referenceDate: referenceDate) }
        if !lineResults.isEmpty {
            return lineResults
        }

        if let whole = parse(text, referenceDate: referenceDate) {
            return [whole]
        }
        return []
    }

    private static func detectBankCode(in lowered: String) -> String {
        for bank in knownBanks {
            if bank.keywords.contains(where: { lowered.contains($0) }) {
                return bank.code
            }
        }
        if lowered.contains("|gd:") && lowered.contains("|sd:") {
            return "MB"
        }
        if lowered.contains("sd tk ") && (lowered.contains("ref") || lowered.contains("mbvcb")) {
            return "VCB"
        }
        return "NH"
    }

    private static func extractAccountHint(from text: String) -> String? {
        let pattern = #"(?i)(?:tai khoan|tài khoản|so tk|số tk|tk)\s*[:.]?\s*([0-9xX*•]{3,24})"#
        guard let token = firstCapture(pattern: pattern, in: text, group: 1) else {
            return nil
        }
        var trailing = ""
        for char in token.reversed() {
            if char.isNumber {
                trailing.append(char)
            } else {
                break
            }
        }
        let digits = String(trailing.reversed())
        guard digits.count >= 3 else { return nil }
        return String(digits.suffix(4))
    }

    private static func extractDeltaAmount(from text: String) -> (sign: String?, amount: Int64)? {
        // Priority 1: Explicit transaction delta label (GD:, PS:, So tien GD:, Biến động:)
        let labeledPatterns = [
            #"(?i)(?:gd|ps|phat sinh|phát sinh|so tien gd|số tiền gd|biến động|bien dong)\s*[:=]?\s*([+-])?\s*([0-9][0-9.,]*[0-9]|[0-9]+)\s*(k|tr|m|vnđ|vnd|đ|₫)?(?![0-9.,])"#,
            #"(?i)(?:cộng|cong|nhận|nhan|tăng|tang|trừ|tru|giảm|giam|thanh toán|thanh toan)\s+([+-])?\s*([0-9][0-9.,]*[0-9]|[0-9]+)\s*(k|tr|m|vnđ|vnd|đ|₫)(?![0-9.,])"#,
        ]

        for pattern in labeledPatterns {
            if let match = firstMatch(pattern: pattern, in: text) {
                let sign = match.group(1)
                let numberRaw = match.group(2) ?? ""
                let unit = match.group(3) ?? ""
                if let amount = parseCurrencyToken(numberRaw, unit: unit), amount > 0 {
                    return (sign, amount)
                }
            }
        }

        // Priority 2: Explicit signed currency anywhere outside balance markers
        let strippedOfBalance = removeBalanceSegments(from: text)
        let signedPattern = #"(?i)([+-])\s*([0-9][0-9.,]*[0-9]|[0-9]+)\s*(k|tr|m|vnđ|vnd|đ|₫)?(?![0-9.,])"#
        if let match = firstMatch(pattern: signedPattern, in: strippedOfBalance) {
            let sign = match.group(1)
            let numberRaw = match.group(2) ?? ""
            let unit = match.group(3) ?? ""
            if let amount = parseCurrencyToken(numberRaw, unit: unit), amount > 0 {
                return (sign, amount)
            }
        }

        // Priority 3: Currency with explicit suffix outside balance segments
        let unitPattern = #"(?i)\b([0-9][0-9.,]*[0-9]|[0-9]+)\s*(k|tr|m|vnđ|vnd|đ|₫)(?![0-9.,])"#
        if let match = firstMatch(pattern: unitPattern, in: strippedOfBalance) {
            let numberRaw = match.group(1) ?? ""
            let unit = match.group(2) ?? ""
            if let amount = parseCurrencyToken(numberRaw, unit: unit), amount > 0 {
                return (nil, amount)
            }
        }

        return nil
    }

    private static func extractBalanceAfter(from text: String) -> Int64? {
        let patterns = [
            #"(?i)(?:sd|so du|số dư|sodu|balance)\s*(?:hiện tại|hien tai|mới|moi|cuối|cuoi)?\s*[:=]?\s*([0-9][0-9.,]*[0-9]|[0-9]+)\s*(k|tr|m|vnđ|vnd|đ|₫)?(?![0-9.,])"#,
        ]
        for pattern in patterns {
            if let match = firstMatch(pattern: pattern, in: text) {
                let raw = match.group(1) ?? ""
                let unit = match.group(2) ?? ""
                if let amount = parseCurrencyToken(raw, unit: unit) {
                    return amount
                }
            }
        }
        return nil
    }

    private static func removeBalanceSegments(from text: String) -> String {
        let pattern = #"(?i)(?:sd|so du|số dư|sodu|balance)\s*(?:hiện tại|hien tai|mới|moi|cuối|cuoi)?\s*[:=]?\s*(?:[0-9][0-9.,]*[0-9]|[0-9]+)\s*(?:k|tr|m|vnđ|vnd|đ|₫)?(?![0-9.,])"#
        guard let regex = try? NSRegularExpression(pattern: pattern) else { return text }
        let range = NSRange(text.startIndex..<text.endIndex, in: text)
        return regex.stringByReplacingMatches(in: text, range: range, withTemplate: " ")
    }

    private static func inferKind(deltaSign: String?, loweredText: String) -> TransactionKind {
        if deltaSign == "+" {
            return .income
        }
        if deltaSign == "-" {
            return .expense
        }

        let expenseKeywords = [
            "trừ", "tru ", "giảm", "giam ", "thanh toán", "thanh toan",
            "rút", "rut ", "chuyển đi", "chuyen di", "mua ", "phí ", "phi ",
            "ghi nợ", "ghi no", "dr ",
        ]
        if expenseKeywords.contains(where: { loweredText.contains($0) }) {
            return .expense
        }

        let incomeKeywords = [
            "cộng", "cong ", "tăng", "tang ", "nhận", "nhan ",
            "chuyển đến", "chuyen den", "hoàn tiền", "hoan tien",
            "nạp", "nap ", "lương", "luong", "ghi có", "ghi co", "cr ",
        ]
        if incomeKeywords.contains(where: { loweredText.contains($0) }) {
            return .income
        }

        return .expense
    }

    private static func extractDate(from text: String, fallback: Date) -> Date {
        let pattern = #"(\d{1,2})[/-](\d{1,2})[/-](\d{2,4})(?:\s+(\d{1,2}):(\d{2}))?"#
        guard let match = firstMatch(pattern: pattern, in: text),
              let day = Int(match.group(1) ?? ""),
              let month = Int(match.group(2) ?? ""),
              var year = Int(match.group(3) ?? ""),
              (1...31).contains(day),
              (1...12).contains(month) else {
            return fallback
        }

        if year < 100 {
            year += 2000
        }

        var components = DateComponents()
        components.year = year
        components.month = month
        components.day = day
        if let hour = Int(match.group(4) ?? ""), let minute = Int(match.group(5) ?? "") {
            components.hour = hour
            components.minute = minute
        } else {
            let fallbackCalendar = LedgerCalendar.vietnamese
            components.hour = fallbackCalendar.component(.hour, from: fallback)
            components.minute = fallbackCalendar.component(.minute, from: fallback)
        }

        return LedgerCalendar.vietnamese.date(from: components) ?? fallback
    }

    private static func extractNote(from text: String, bankCode: String, kind: TransactionKind) -> String {
        let notePatterns = [
            #"(?i)(?:nd|noi dung|nội dung|diễn giải|dien giai|ref|ghi chú|ghi chu)\s*[:=]\s*([^|\n]+)"#,
        ]
        for pattern in notePatterns {
            if let captured = firstCapture(pattern: pattern, in: text, group: 1) {
                let cleaned = captured.trimmingCharacters(in: .whitespacesAndNewlines)
                if !cleaned.isEmpty {
                    return String(cleaned.prefix(80))
                }
            }
        }

        // Remove known bank token, account number, and currency token for short manual shorthand like "MB -50k ăn trưa"
        var summary = removeBalanceSegments(from: text)
        let cleanupPatterns = [
            #"(?i)\b(?:mbbank|mb bank|tpbank|tp bank|vietcombank|vcb|techcombank|tcb|acb|bidv|vietinbank|vpbank|sacombank|momo|zalopay|mb|tp)\b"#,
            #"[+-]?\s*[0-9][0-9.,]*\s*(?:k|tr|m|vnđ|vnd|đ|₫)\b"#,
            #"(?i)(?:tai khoan|tài khoản|tk)\s*[:.]?\s*[0-9xX*•]+"#,
            #"\d{1,2}[/-]\d{1,2}[/-]\d{2,4}(?:\s+\d{1,2}:\d{2})?"#,
        ]
        for pattern in cleanupPatterns {
            if let regex = try? NSRegularExpression(pattern: pattern) {
                let range = NSRange(summary.startIndex..<summary.endIndex, in: summary)
                summary = regex.stringByReplacingMatches(in: summary, range: range, withTemplate: " ")
            }
        }

        let collapsed = summary
            .replacingOccurrences(of: "|", with: " ")
            .components(separatedBy: .whitespacesAndNewlines)
            .filter { !$0.isEmpty }
            .joined(separator: " ")
            .trimmingCharacters(in: CharacterSet(charactersIn: ":-.,; "))

        if collapsed.count >= 2 {
            return String(collapsed.prefix(80))
        }

        return kind == .income ? "Biến động cộng \(bankCode)" : "Biến động trừ \(bankCode)"
    }

    private static func parseCurrencyToken(_ rawNumber: String, unit: String) -> Int64? {
        let lowerUnit = unit.lowercased()
        if lowerUnit == "k" {
            let normalized = rawNumber.replacingOccurrences(of: ",", with: ".")
            guard let value = Double(normalized) else { return nil }
            return Int64((value * 1_000).rounded())
        }
        if lowerUnit == "tr" || lowerUnit == "m" {
            let normalized = rawNumber.replacingOccurrences(of: ",", with: ".")
            guard let value = Double(normalized) else { return nil }
            return Int64((value * 1_000_000).rounded())
        }

        let digits = rawNumber.filter(\.isNumber)
        guard !digits.isEmpty, let value = Int64(digits) else { return nil }
        return value
    }

    private struct RegexMatch {
        let text: String
        let result: NSTextCheckingResult

        func group(_ index: Int) -> String? {
            guard index < result.numberOfRanges else { return nil }
            let range = result.range(at: index)
            guard range.location != NSNotFound, let swiftRange = Range(range, in: text) else {
                return nil
            }
            return String(text[swiftRange])
        }
    }

    private static func firstMatch(pattern: String, in text: String) -> RegexMatch? {
        guard let regex = try? NSRegularExpression(pattern: pattern) else { return nil }
        let range = NSRange(text.startIndex..<text.endIndex, in: text)
        guard let match = regex.firstMatch(in: text, range: range) else { return nil }
        return RegexMatch(text: text, result: match)
    }

    private static func firstCapture(pattern: String, in text: String, group: Int) -> String? {
        firstMatch(pattern: pattern, in: text)?.group(group)
    }
}
