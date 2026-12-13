import AppIntents
import Foundation
import SoTietKiemCore

struct LogBankNotificationIntent: AppIntent {
    static let title: LocalizedStringResource = "Ghi nhận biến động số dư"
    static let description = IntentDescription(
        "Phân tích tin nhắn hoặc thông báo trừ/cộng tiền ngân hàng để tự động ghi vào Sổ Tiết Kiệm"
    )
    static let openAppWhenRun: Bool = false

    @Parameter(title: "Nội dung thông báo ngân hàng")
    var notificationText: String

    @MainActor
    func perform() async throws -> some IntentResult & ProvidesDialog {
        let alerts = BankNotificationParser.parseBatch(notificationText)
        guard !alerts.isEmpty else {
            return .result(
                dialog: "Không tìm thấy số tiền giao dịch hợp lệ trong thông báo này"
            )
        }

        let persistence = LedgerPersistence.default
        let snapshot = persistence.load()
        var summaries: [String] = []

        for alert in alerts {
            let result = try persistence.appendParsedAlert(alert)
            let amountText = CurrencyFormatter.format(
                result.transaction.amountVND,
                mode: snapshot.settings.currencyMode,
                signed: false
            )
            let directionText = result.transaction.kind == .income ? "cộng" : "trừ"
            summaries.append("\(result.transaction.bankLabel) \(directionText) \(amountText)")
        }

        return .result(dialog: "Đã lưu \(summaries.joined(separator: ", "))")
    }
}

struct QuickSaveIntent: AppIntent {
    static let title: LocalizedStringResource = "Ghi nhanh tiền tiết kiệm"
    static let description = IntentDescription(
        "Thêm nhanh một khoản tiền vào hoặc tiền ra vào Sổ Tiết Kiệm"
    )
    static let openAppWhenRun: Bool = false

    @Parameter(title: "Số tiền (ví dụ 50k hoặc 200000)")
    var amountText: String

    @Parameter(title: "Ghi chú", default: "Tiết kiệm nhanh")
    var note: String

    @MainActor
    func perform() async throws -> some IntentResult & ProvidesDialog {
        guard let amountVND = CurrencyFormatter.parseUserInput(amountText, defaultThousands: true),
              amountVND > 0 else {
            return .result(dialog: "Số tiền chưa hợp lệ")
        }

        let persistence = LedgerPersistence.default
        var snapshot = persistence.load()
        let primaryAccount = snapshot.accounts.first(where: \.isPrimary) ?? snapshot.accounts.first

        if let account = primaryAccount,
           let index = snapshot.accounts.firstIndex(where: { $0.id == account.id }) {
            snapshot.accounts[index].currentBalanceVND += amountVND
        }

        let transaction = LedgerTransaction(
            accountID: primaryAccount?.id,
            bankLabel: primaryAccount?.bankCode ?? "Tiền mặt",
            kind: .income,
            amountVND: amountVND,
            date: Date(),
            note: note,
            source: .manual
        )
        snapshot.transactions.insert(transaction, at: 0)
        try persistence.save(snapshot)

        let formatted = CurrencyFormatter.format(amountVND, mode: snapshot.settings.currencyMode)
        return .result(dialog: "Đã ghi nhận tiết kiệm \(formatted)")
    }
}

struct SoTietKiemShortcuts: AppShortcutsProvider {
    static var appShortcuts: [AppShortcut] {
        AppShortcut(
            intent: LogBankNotificationIntent(),
            phrases: [
                "Ghi nhận biến động số dư trong \(.applicationName)",
                "Lưu thông báo ngân hàng vào \(.applicationName)",
            ],
            shortTitle: "Ghi biến động ngân hàng",
            systemImageName: "tray.and.arrow.down"
        )
        AppShortcut(
            intent: QuickSaveIntent(),
            phrases: [
                "Ghi tiết kiệm trong \(.applicationName)",
            ],
            shortTitle: "Ghi nhanh tiết kiệm",
            systemImageName: "plus.circle"
        )
    }
}
