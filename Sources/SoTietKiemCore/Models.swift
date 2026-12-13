import Foundation

public enum TransactionKind: String, Codable, Hashable, Sendable, CaseIterable {
    case income
    case expense

    public var title: String {
        switch self {
        case .income:
            return "Tiền vào"
        case .expense:
            return "Tiền ra"
        }
    }
}

public enum TransactionSource: String, Codable, Hashable, Sendable, CaseIterable {
    case manual
    case bankNotification
    case debtSettlement

    public var label: String {
        switch self {
        case .manual:
            return "Ghi tay"
        case .bankNotification:
            return "Thông báo NH"
        case .debtSettlement:
            return "Thu chi nợ"
        }
    }
}

public enum DebtDirection: String, Codable, Hashable, Sendable, CaseIterable {
    case receivable
    case payable

    public var title: String {
        switch self {
        case .receivable:
            return "Họ nợ mình"
        case .payable:
            return "Mình nợ họ"
        }
    }

    public var shortActionLabel: String {
        switch self {
        case .receivable:
            return "Đã thu đủ"
        case .payable:
            return "Đã trả đủ"
        }
    }
}

public enum CurrencyDisplayMode: String, Codable, Hashable, Sendable, CaseIterable {
    case compactK
    case fullVND

    public var title: String {
        switch self {
        case .compactK:
            return "Gọn theo nghìn (50k)"
        case .fullVND:
            return "Đầy đủ (50.000 ₫)"
        }
    }
}

public struct BankAccount: Identifiable, Codable, Hashable, Sendable {
    public var id: UUID
    public var bankCode: String
    public var bankName: String
    public var accountNumber: String
    public var openingBalanceVND: Int64
    public var currentBalanceVND: Int64
    public var isPrimary: Bool
    public var createdAt: Date

    public init(
        id: UUID = UUID(),
        bankCode: String,
        bankName: String,
        accountNumber: String,
        openingBalanceVND: Int64 = 0,
        currentBalanceVND: Int64,
        isPrimary: Bool = false,
        createdAt: Date = Date()
    ) {
        self.id = id
        self.bankCode = bankCode
        self.bankName = bankName
        self.accountNumber = accountNumber
        self.openingBalanceVND = openingBalanceVND
        self.currentBalanceVND = currentBalanceVND
        self.isPrimary = isPrimary
        self.createdAt = createdAt
    }

    public var lastDigits: String {
        let digits = accountNumber.filter(\.isNumber)
        guard digits.count > 4 else { return digits }
        return String(digits.suffix(4))
    }

    public var maskedAccountNumber: String {
        let digits = accountNumber.filter(\.isNumber)
        if digits.count <= 4 {
            return accountNumber
        }
        return "•••• \(digits.suffix(4))"
    }
}

public struct LedgerTransaction: Identifiable, Codable, Hashable, Sendable {
    public var id: UUID
    public var accountID: UUID?
    public var bankLabel: String
    public var kind: TransactionKind
    public var amountVND: Int64
    public var date: Date
    public var note: String
    public var source: TransactionSource
    public var rawNotification: String?
    public var balanceAfterVND: Int64?

    public init(
        id: UUID = UUID(),
        accountID: UUID? = nil,
        bankLabel: String = "Tiền mặt",
        kind: TransactionKind,
        amountVND: Int64,
        date: Date = Date(),
        note: String,
        source: TransactionSource = .manual,
        rawNotification: String? = nil,
        balanceAfterVND: Int64? = nil
    ) {
        self.id = id
        self.accountID = accountID
        self.bankLabel = bankLabel
        self.kind = kind
        self.amountVND = max(0, amountVND)
        self.date = date
        self.note = note
        self.source = source
        self.rawNotification = rawNotification
        self.balanceAfterVND = balanceAfterVND
    }

    public var signedAmountVND: Int64 {
        kind == .income ? amountVND : -amountVND
    }
}

public struct DebtRecord: Identifiable, Codable, Hashable, Sendable {
    public var id: UUID
    public var personName: String
    public var amountVND: Int64
    public var paidAmountVND: Int64
    public var direction: DebtDirection
    public var note: String
    public var createdAt: Date
    public var dueDate: Date?
    public var settledAt: Date?

    public init(
        id: UUID = UUID(),
        personName: String,
        amountVND: Int64,
        paidAmountVND: Int64 = 0,
        direction: DebtDirection = .receivable,
        note: String = "",
        createdAt: Date = Date(),
        dueDate: Date? = nil,
        settledAt: Date? = nil
    ) {
        self.id = id
        self.personName = personName
        self.amountVND = max(0, amountVND)
        self.paidAmountVND = min(max(0, paidAmountVND), max(0, amountVND))
        self.direction = direction
        self.note = note
        self.createdAt = createdAt
        self.dueDate = dueDate
        self.settledAt = settledAt
    }

    public var remainingVND: Int64 {
        max(0, amountVND - paidAmountVND)
    }

    public var isSettled: Bool {
        settledAt != nil || remainingVND == 0
    }
}

public struct SavingsSettings: Codable, Hashable, Sendable {
    public var dailyTargetVND: Int64
    public var weeklyTargetVND: Int64
    public var currencyMode: CurrencyDisplayMode
    public var notifyOnAutoCapture: Bool
    public var usingSampleData: Bool

    public init(
        dailyTargetVND: Int64 = 100_000,
        weeklyTargetVND: Int64 = 700_000,
        currencyMode: CurrencyDisplayMode = .compactK,
        notifyOnAutoCapture: Bool = true,
        usingSampleData: Bool = false
    ) {
        self.dailyTargetVND = max(0, dailyTargetVND)
        self.weeklyTargetVND = max(0, weeklyTargetVND)
        self.currencyMode = currencyMode
        self.notifyOnAutoCapture = notifyOnAutoCapture
        self.usingSampleData = usingSampleData
    }
}

public struct LedgerSnapshot: Codable, Equatable, Sendable {
    public static let currentSchemaVersion = 1

    public var schemaVersion: Int
    public var accounts: [BankAccount]
    public var transactions: [LedgerTransaction]
    public var debts: [DebtRecord]
    public var settings: SavingsSettings

    public init(
        schemaVersion: Int = LedgerSnapshot.currentSchemaVersion,
        accounts: [BankAccount] = [],
        transactions: [LedgerTransaction] = [],
        debts: [DebtRecord] = [],
        settings: SavingsSettings = SavingsSettings()
    ) {
        self.schemaVersion = schemaVersion
        self.accounts = accounts
        self.transactions = transactions
        self.debts = debts
        self.settings = settings
    }
}

public struct ParsedBankAlert: Equatable, Sendable {
    public var bankCode: String
    public var accountHint: String?
    public var kind: TransactionKind
    public var amountVND: Int64
    public var balanceAfterVND: Int64?
    public var note: String
    public var date: Date
    public var rawText: String

    public init(
        bankCode: String,
        accountHint: String?,
        kind: TransactionKind,
        amountVND: Int64,
        balanceAfterVND: Int64?,
        note: String,
        date: Date,
        rawText: String
    ) {
        self.bankCode = bankCode
        self.accountHint = accountHint
        self.kind = kind
        self.amountVND = amountVND
        self.balanceAfterVND = balanceAfterVND
        self.note = note
        self.date = date
        self.rawText = rawText
    }
}

public enum SampleData {
    public static func makeSnapshot(referenceDate: Date = Date()) -> LedgerSnapshot {
        let calendar = LedgerCalendar.vietnamese
        let weekStart = LedgerCalendar.startOfWeek(for: referenceDate)

        func dayOffset(_ days: Int, hour: Int, minute: Int = 0) -> Date {
            let day = calendar.date(byAdding: .day, value: days, to: weekStart) ?? referenceDate
            return calendar.date(bySettingHour: hour, minute: minute, second: 0, of: day) ?? day
        }

        let mbID = UUID(uuidString: "11111111-1111-4111-8111-111111111111") ?? UUID()
        let tpID = UUID(uuidString: "22222222-2222-4222-8222-222222222222") ?? UUID()

        let accounts = [
            BankAccount(
                id: mbID,
                bankCode: "MB",
                bankName: "MB Bank",
                accountNumber: "•••• 4211",
                openingBalanceVND: 3_200_000,
                currentBalanceVND: 3_575_000,
                isPrimary: true,
                createdAt: dayOffset(-14, hour: 9)
            ),
            BankAccount(
                id: tpID,
                bankCode: "TP",
                bankName: "TPBank",
                accountNumber: "•••• 085",
                openingBalanceVND: 1_850_000,
                currentBalanceVND: 2_015_000,
                isPrimary: false,
                createdAt: dayOffset(-14, hour: 9)
            ),
        ]

        let transactions = [
            LedgerTransaction(
                accountID: mbID,
                bankLabel: "MB",
                kind: .income,
                amountVND: 500_000,
                date: dayOffset(0, hour: 9, minute: 15),
                note: "Trích tiết kiệm đầu tuần",
                source: .bankNotification,
                rawNotification: "TK 055xxxx4211|GD: +500,000VND|SD: 3,700,000VND|ND: Trich tiet kiem dau tuan",
                balanceAfterVND: 3_700_000
            ),
            LedgerTransaction(
                accountID: mbID,
                bankLabel: "MB",
                kind: .expense,
                amountVND: 45_000,
                date: dayOffset(0, hour: 12, minute: 20),
                note: "Cơm trưa văn phòng",
                source: .bankNotification,
                rawNotification: "TK 055xxxx4211|GD: -45,000VND|SD: 3,655,000VND|ND: Com trua van phong",
                balanceAfterVND: 3_655_000
            ),
            LedgerTransaction(
                accountID: tpID,
                bankLabel: "TP",
                kind: .income,
                amountVND: 250_000,
                date: dayOffset(1, hour: 18, minute: 5),
                note: "Hoàn tiền mua hàng",
                source: .bankNotification,
                rawNotification: "(TPBank): TK xxxx085 PS:+250.000VND SD: 2.100.000VND ND: Hoan tien mua hang",
                balanceAfterVND: 2_100_000
            ),
            LedgerTransaction(
                accountID: tpID,
                bankLabel: "TP",
                kind: .expense,
                amountVND: 85_000,
                date: dayOffset(2, hour: 19, minute: 40),
                note: "Đổ xăng xe máy",
                source: .bankNotification,
                rawNotification: "(TPBank): TK xxxx085 PS:-85.000VND SD: 2.015.000VND ND: Do xang xe may",
                balanceAfterVND: 2_015_000
            ),
            LedgerTransaction(
                accountID: mbID,
                bankLabel: "MB",
                kind: .income,
                amountVND: 180_000,
                date: dayOffset(3, hour: 10, minute: 30),
                note: "Tiết kiệm tiền cà phê",
                source: .manual
            ),
            LedgerTransaction(
                accountID: mbID,
                bankLabel: "MB",
                kind: .expense,
                amountVND: 260_000,
                date: dayOffset(4, hour: 20, minute: 10),
                note: "Siêu thị cuối tuần",
                source: .bankNotification,
                rawNotification: "TK 055xxxx4211|GD: -260,000VND|SD: 3,575,000VND|ND: Sieu thi cuoi tuan",
                balanceAfterVND: 3_575_000
            ),
            LedgerTransaction(
                accountID: tpID,
                bankLabel: "TP",
                kind: .income,
                amountVND: 150_000,
                date: dayOffset(5, hour: 15, minute: 0),
                note: "Thù lao thiết kế nhỏ",
                source: .manual
            ),
        ]

        let debts = [
            DebtRecord(
                personName: "Vy",
                amountVND: 50_000,
                direction: .receivable,
                note: "Tiền trà sữa hôm thứ 3",
                createdAt: dayOffset(1, hour: 15)
            ),
            DebtRecord(
                personName: "Hạnh",
                amountVND: 20_000,
                direction: .receivable,
                note: "Tiền gửi xe",
                createdAt: dayOffset(2, hour: 11)
            ),
            DebtRecord(
                personName: "Bảo",
                amountVND: 35_000,
                direction: .receivable,
                note: "Tiền ăn trưa",
                createdAt: dayOffset(3, hour: 13)
            ),
        ]

        let settings = SavingsSettings(
            dailyTargetVND: 100_000,
            weeklyTargetVND: 700_000,
            currencyMode: .compactK,
            notifyOnAutoCapture: true,
            usingSampleData: true
        )

        return LedgerSnapshot(
            accounts: accounts,
            transactions: transactions,
            debts: debts,
            settings: settings
        )
    }
}
