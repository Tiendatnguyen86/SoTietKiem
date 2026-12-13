import Foundation
import Observation
import SoTietKiemCore
import UserNotifications

@MainActor
@Observable
final class LedgerStore {
    private let persistence: LedgerPersistence

    var snapshot: LedgerSnapshot
    var selectedWeekAnchor: Date
    var selectedDay: Date?
    var lastStatusMessage: String?
    var persistenceError: String?

    init(persistence: LedgerPersistence = .default) {
        self.persistence = persistence
        self.snapshot = persistence.load()
        self.selectedWeekAnchor = LedgerCalendar.startOfWeek(for: Date())
        self.selectedDay = nil
    }

    // MARK: - Derived Summaries

    var currencyMode: CurrencyDisplayMode {
        snapshot.settings.currencyMode
    }

    var weeklySummary: WeeklySummary {
        LedgerCalculator.weeklySummary(snapshot: snapshot, weekContaining: selectedWeekAnchor)
    }

    var bankSummaries: [BankWeeklySummary] {
        LedgerCalculator.bankSummaries(snapshot: snapshot, weekContaining: selectedWeekAnchor)
    }

    var debtSummary: DebtSummary {
        LedgerCalculator.debtSummary(debts: snapshot.debts)
    }

    var totalBankBalanceVND: Int64 {
        LedgerCalculator.totalBankBalance(accounts: snapshot.accounts)
    }

    var realAvailableBalanceVND: Int64 {
        LedgerCalculator.realAvailableBalance(snapshot: snapshot)
    }

    var savingStreakDays: Int {
        LedgerCalculator.savingStreakDays(snapshot: snapshot)
    }

    var displayedDaySummary: DailySummary? {
        guard let selectedDay else { return nil }
        return weeklySummary.days.first { LedgerCalendar.isSameDay($0.date, selectedDay) }
    }

    var displayedTransactions: [LedgerTransaction] {
        if let daySummary = displayedDaySummary {
            return daySummary.transactions
        }
        return weeklySummary.days
            .flatMap(\.transactions)
            .sorted { $0.date > $1.date }
    }

    // MARK: - Week & Day Navigation

    func goToPreviousWeek() {
        selectedWeekAnchor = LedgerCalendar.previousWeek(from: selectedWeekAnchor)
        selectedDay = nil
    }

    func goToNextWeek() {
        selectedWeekAnchor = LedgerCalendar.nextWeek(from: selectedWeekAnchor)
        selectedDay = nil
    }

    func goToCurrentWeek() {
        selectedWeekAnchor = LedgerCalendar.startOfWeek(for: Date())
        selectedDay = nil
    }

    func toggleSelectedDay(_ date: Date) {
        if let current = selectedDay, LedgerCalendar.isSameDay(current, date) {
            selectedDay = nil
        } else {
            selectedDay = LedgerCalendar.startOfDay(for: date)
        }
    }

    // MARK: - Reload & URL Deep Link

    func reloadFromDisk() {
        snapshot = persistence.load()
    }

    func handleIncomingURL(_ url: URL) {
        guard url.scheme?.lowercased() == "sotietkiem",
              let components = URLComponents(url: url, resolvingAgainstBaseURL: false),
              let rawText = components.queryItems?.first(where: { $0.name == "text" })?.value,
              !rawText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            return
        }

        let alerts = BankNotificationParser.parseBatch(rawText)
        guard !alerts.isEmpty else {
            lastStatusMessage = "Không nhận diện được biến động số dư từ liên kết"
            return
        }
        importAlerts(alerts)
    }

    // MARK: - Transactions

    func addTransaction(
        accountID: UUID?,
        kind: TransactionKind,
        amountVND: Int64,
        date: Date,
        note: String,
        source: TransactionSource = .manual,
        rawNotification: String? = nil,
        balanceAfterVND: Int64? = nil
    ) {
        guard amountVND > 0 else { return }
        let accountIndex = accountID.flatMap { id in snapshot.accounts.firstIndex(where: { $0.id == id }) }
        let bankLabel = accountIndex.map { snapshot.accounts[$0].bankCode } ?? "Tiền mặt"

        if let index = accountIndex {
            if let explicit = balanceAfterVND {
                snapshot.accounts[index].currentBalanceVND = explicit
            } else {
                snapshot.accounts[index].currentBalanceVND += (kind == .income ? amountVND : -amountVND)
            }
        }

        let cleanNote = note.trimmingCharacters(in: .whitespacesAndNewlines)
        let finalNote = cleanNote.isEmpty ? kind.title : cleanNote

        let transaction = LedgerTransaction(
            accountID: accountIndex.map { snapshot.accounts[$0].id },
            bankLabel: bankLabel,
            kind: kind,
            amountVND: amountVND,
            date: date,
            note: finalNote,
            source: source,
            rawNotification: rawNotification,
            balanceAfterVND: balanceAfterVND
        )

        snapshot.transactions.insert(transaction, at: 0)
        snapshot.settings.usingSampleData = false
        persist()
    }

    func updateTransaction(_ updated: LedgerTransaction) {
        guard let existingIndex = snapshot.transactions.firstIndex(where: { $0.id == updated.id }) else {
            return
        }
        let old = snapshot.transactions[existingIndex]

        if let oldAccountID = old.accountID,
           let oldAccountIndex = snapshot.accounts.firstIndex(where: { $0.id == oldAccountID }) {
            snapshot.accounts[oldAccountIndex].currentBalanceVND -= old.signedAmountVND
        }

        var next = updated
        if let newAccountID = next.accountID,
           let newAccountIndex = snapshot.accounts.firstIndex(where: { $0.id == newAccountID }) {
            snapshot.accounts[newAccountIndex].currentBalanceVND += next.signedAmountVND
            next.bankLabel = snapshot.accounts[newAccountIndex].bankCode
        } else {
            next.bankLabel = "Tiền mặt"
        }

        snapshot.transactions[existingIndex] = next
        snapshot.settings.usingSampleData = false
        persist()
    }

    func deleteTransaction(id: UUID) {
        guard let index = snapshot.transactions.firstIndex(where: { $0.id == id }) else { return }
        let removed = snapshot.transactions.remove(at: index)

        if let accountID = removed.accountID,
           let accountIndex = snapshot.accounts.firstIndex(where: { $0.id == accountID }) {
            snapshot.accounts[accountIndex].currentBalanceVND -= removed.signedAmountVND
        }
        snapshot.settings.usingSampleData = false
        persist()
    }

    @discardableResult
    func importAlerts(_ alerts: [ParsedBankAlert]) -> Int {
        guard !alerts.isEmpty else { return 0 }
        var importedCount = 0

        for alert in alerts {
            do {
                let result = try persistence.appendParsedAlert(alert)
                importedCount += 1
                if snapshot.settings.notifyOnAutoCapture {
                    scheduleLocalCaptureNotification(for: result.transaction)
                }
            } catch {
                persistenceError = "Không thể lưu giao dịch từ thông báo"
            }
        }

        reloadFromDisk()
        if importedCount > 0 {
            snapshot.settings.usingSampleData = false
            persist()
            lastStatusMessage = "Đã ghi nhận \(importedCount) biến động ngân hàng"
        }
        return importedCount
    }

    // MARK: - Bank Accounts

    func addAccount(bankCode: String, bankName: String, accountNumber: String, balanceVND: Int64, isPrimary: Bool) {
        let code = bankCode.trimmingCharacters(in: .whitespacesAndNewlines).uppercased()
        let name = bankName.trimmingCharacters(in: .whitespacesAndNewlines)
        let number = accountNumber.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !code.isEmpty else { return }

        if isPrimary {
            for index in snapshot.accounts.indices {
                snapshot.accounts[index].isPrimary = false
            }
        }

        let account = BankAccount(
            bankCode: code,
            bankName: name.isEmpty ? code : name,
            accountNumber: number.isEmpty ? "Chưa nhập số TK" : number,
            openingBalanceVND: balanceVND,
            currentBalanceVND: balanceVND,
            isPrimary: isPrimary || snapshot.accounts.isEmpty
        )
        snapshot.accounts.append(account)
        snapshot.settings.usingSampleData = false
        persist()
    }

    func updateAccount(_ updated: BankAccount) {
        guard let index = snapshot.accounts.firstIndex(where: { $0.id == updated.id }) else { return }
        if updated.isPrimary {
            for idx in snapshot.accounts.indices {
                snapshot.accounts[idx].isPrimary = (idx == index)
            }
        }
        snapshot.accounts[index] = updated
        for txIndex in snapshot.transactions.indices where snapshot.transactions[txIndex].accountID == updated.id {
            snapshot.transactions[txIndex].bankLabel = updated.bankCode
        }
        snapshot.settings.usingSampleData = false
        persist()
    }

    func deleteAccount(id: UUID) {
        snapshot.accounts.removeAll { $0.id == id }
        for index in snapshot.transactions.indices where snapshot.transactions[index].accountID == id {
            snapshot.transactions[index].accountID = nil
        }
        snapshot.settings.usingSampleData = false
        persist()
    }

    // MARK: - Debts

    func addDebt(personName: String, amountVND: Int64, direction: DebtDirection, note: String, dueDate: Date?) {
        let cleanName = personName.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !cleanName.isEmpty, amountVND > 0 else { return }

        let debt = DebtRecord(
            personName: cleanName,
            amountVND: amountVND,
            direction: direction,
            note: note.trimmingCharacters(in: .whitespacesAndNewlines),
            dueDate: dueDate
        )
        snapshot.debts.insert(debt, at: 0)
        snapshot.settings.usingSampleData = false
        persist()
    }

    func recordDebtPayment(id: UUID, paidDeltaVND: Int64, accountID: UUID?) {
        guard paidDeltaVND > 0,
              let index = snapshot.debts.firstIndex(where: { $0.id == id }) else {
            return
        }

        let debt = snapshot.debts[index]
        let effectiveAmount = min(paidDeltaVND, debt.remainingVND)
        guard effectiveAmount > 0 else { return }

        snapshot.debts[index].paidAmountVND += effectiveAmount
        if snapshot.debts[index].remainingVND == 0 {
            snapshot.debts[index].settledAt = Date()
        }

        if let accountID {
            let txKind: TransactionKind = debt.direction == .receivable ? .income : .expense
            let prefix = debt.direction == .receivable ? "Thu nợ" : "Trả nợ"
            addTransaction(
                accountID: accountID,
                kind: txKind,
                amountVND: effectiveAmount,
                date: Date(),
                note: "\(prefix) \(debt.personName)",
                source: .debtSettlement
            )
            return
        }

        snapshot.settings.usingSampleData = false
        persist()
    }

    func settleDebt(id: UUID, accountID: UUID?) {
        guard let debt = snapshot.debts.first(where: { $0.id == id }) else { return }
        recordDebtPayment(id: id, paidDeltaVND: debt.remainingVND, accountID: accountID)
    }

    func reopenDebt(id: UUID) {
        guard let index = snapshot.debts.firstIndex(where: { $0.id == id }) else { return }
        snapshot.debts[index].settledAt = nil
        if snapshot.debts[index].paidAmountVND >= snapshot.debts[index].amountVND {
            snapshot.debts[index].paidAmountVND = 0
        }
        snapshot.settings.usingSampleData = false
        persist()
    }

    func deleteDebt(id: UUID) {
        snapshot.debts.removeAll { $0.id == id }
        snapshot.settings.usingSampleData = false
        persist()
    }

    // MARK: - Settings & Maintenance

    func updateSettings(_ update: (inout SavingsSettings) -> Void) {
        update(&snapshot.settings)
        persist()
    }

    func loadSampleData() {
        snapshot = SampleData.makeSnapshot()
        selectedWeekAnchor = LedgerCalendar.startOfWeek(for: Date())
        selectedDay = nil
        persist()
    }

    func clearAllData() {
        var settings = snapshot.settings
        settings.usingSampleData = false
        snapshot = LedgerSnapshot(accounts: [], transactions: [], debts: [], settings: settings)
        selectedDay = nil
        persist()
    }

    func exportJSONString() -> String {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        encoder.dateEncodingStrategy = .iso8601
        guard let data = try? encoder.encode(snapshot),
              let string = String(data: data, encoding: .utf8) else {
            return "{}"
        }
        return string
    }

    func requestNotificationPermission() {
        UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound]) { _, _ in }
    }

    private func scheduleLocalCaptureNotification(for transaction: LedgerTransaction) {
        let content = UNMutableNotificationContent()
        content.title = "Đã ghi nhận \(transaction.kind.title.lowercased())"
        let formatted = CurrencyFormatter.format(
            transaction.amountVND,
            mode: snapshot.settings.currencyMode,
            signed: false
        )
        content.body = "\(transaction.bankLabel) \(formatted): \(transaction.note)"
        content.sound = .default

        let request = UNNotificationRequest(
            identifier: "sotietkiem-\(transaction.id.uuidString)",
            content: content,
            trigger: nil
        )
        UNUserNotificationCenter.current().add(request)
    }

    private func persist() {
        do {
            try persistence.save(snapshot)
            persistenceError = nil
        } catch {
            persistenceError = "Không thể lưu dữ liệu vào bộ nhớ thiết bị"
        }
    }
}
