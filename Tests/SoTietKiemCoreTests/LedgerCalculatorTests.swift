import XCTest
@testable import SoTietKiemCore

final class LedgerCalculatorTests: XCTestCase {
    func testWeeklySummaryGroupsMondayToSunday() {
        let calendar = LedgerCalendar.vietnamese
        let monday = calendar.date(from: DateComponents(year: 2026, month: 12, day: 14, hour: 10))!
        let sunday = calendar.date(byAdding: .day, value: 6, to: monday)!

        let snapshot = LedgerSnapshot(
            accounts: [
                BankAccount(bankCode: "MB", bankName: "MB Bank", accountNumber: "4211", currentBalanceVND: 1_000_000)
            ],
            transactions: [
                LedgerTransaction(bankLabel: "MB", kind: .income, amountVND: 300_000, date: monday, note: "Tiết kiệm T2"),
                LedgerTransaction(bankLabel: "MB", kind: .expense, amountVND: 50_000, date: monday, note: "Cà phê"),
                LedgerTransaction(bankLabel: "MB", kind: .income, amountVND: 200_000, date: sunday, note: "Tiết kiệm CN")
            ],
            debts: [
                DebtRecord(personName: "Vy", amountVND: 50_000, direction: .receivable),
                DebtRecord(personName: "Hạnh", amountVND: 20_000, direction: .receivable),
                DebtRecord(personName: "Bảo", amountVND: 35_000, direction: .payable)
            ],
            settings: SavingsSettings(dailyTargetVND: 100_000, weeklyTargetVND: 500_000)
        )

        let weekly = LedgerCalculator.weeklySummary(snapshot: snapshot, weekContaining: monday)
        XCTAssertEqual(weekly.days.count, 7)
        XCTAssertEqual(weekly.days[0].shortLabel, "T2")
        XCTAssertEqual(weekly.days[6].shortLabel, "CN")
        XCTAssertEqual(weekly.days[0].netSavingVND, 250_000)
        XCTAssertEqual(weekly.days[6].netSavingVND, 200_000)
        XCTAssertEqual(weekly.totalIncomeVND, 500_000)
        XCTAssertEqual(weekly.totalExpenseVND, 50_000)
        XCTAssertEqual(weekly.netSavingVND, 450_000)
        XCTAssertEqual(weekly.daysMetGoal, 2)

        let debt = LedgerCalculator.debtSummary(debts: snapshot.debts)
        XCTAssertEqual(debt.totalReceivableVND, 70_000)
        XCTAssertEqual(debt.totalPayableVND, 35_000)
        XCTAssertEqual(debt.netDebtVND, 35_000)
        XCTAssertEqual(LedgerCalculator.realAvailableBalance(snapshot: snapshot), 1_035_000)
    }

    func testCurrencyFormattingAndParsing() {
        XCTAssertEqual(CurrencyFormatter.format(50_000, mode: .compactK), "50k")
        XCTAssertEqual(CurrencyFormatter.format(1_250_000, mode: .compactK, signed: true), "+1.250k")
        XCTAssertEqual(CurrencyFormatter.format(-85_000, mode: .fullVND, signed: true), "-85.000 ₫")

        XCTAssertEqual(CurrencyFormatter.parseUserInput("50", defaultThousands: true), 50_000)
        XCTAssertEqual(CurrencyFormatter.parseUserInput("1.5tr", defaultThousands: true), 1_500_000)
        XCTAssertEqual(CurrencyFormatter.parseUserInput("125,000", defaultThousands: true), 125_000)
    }

    func testPersistenceAppendParsedAlertUpdatesBalance() throws {
        let tempDir = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        let storeURL = tempDir.appendingPathComponent("ledger.json")
        let persistence = LedgerPersistence(fileURL: storeURL)

        let initial = LedgerSnapshot(
            accounts: [
                BankAccount(bankCode: "MB", bankName: "MB Bank", accountNumber: "00004211", currentBalanceVND: 2_000_000)
            ]
        )
        try persistence.save(initial)

        let alert = try XCTUnwrap(
            BankNotificationParser.parse("TK 055xxxx4211|GD: -75,000VND|SD: 1,925,000VND|ND: An toi")
        )
        let result = try persistence.appendParsedAlert(alert)
        XCTAssertEqual(result.matchedAccount?.bankCode, "MB")

        let reloaded = persistence.load()
        XCTAssertEqual(reloaded.accounts.first?.currentBalanceVND, 1_925_000)
        XCTAssertEqual(reloaded.transactions.first?.amountVND, 75_000)
        XCTAssertEqual(reloaded.transactions.first?.source, .bankNotification)

        try? FileManager.default.removeItem(at: tempDir)
    }
}
