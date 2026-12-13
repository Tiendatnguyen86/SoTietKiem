import Foundation

public struct DailySummary: Identifiable, Hashable, Sendable {
    public var id: Date { date }
    public let date: Date
    public let shortLabel: String
    public let fullLabel: String
    public let incomeVND: Int64
    public let expenseVND: Int64
    public let netSavingVND: Int64
    public let transactionCount: Int
    public let metDailyGoal: Bool
    public let transactions: [LedgerTransaction]

    public init(
        date: Date,
        shortLabel: String,
        fullLabel: String,
        incomeVND: Int64,
        expenseVND: Int64,
        netSavingVND: Int64,
        transactionCount: Int,
        metDailyGoal: Bool,
        transactions: [LedgerTransaction]
    ) {
        self.date = date
        self.shortLabel = shortLabel
        self.fullLabel = fullLabel
        self.incomeVND = incomeVND
        self.expenseVND = expenseVND
        self.netSavingVND = netSavingVND
        self.transactionCount = transactionCount
        self.metDailyGoal = metDailyGoal
        self.transactions = transactions
    }
}

public struct WeeklySummary: Equatable, Sendable {
    public let weekStart: Date
    public let weekEnd: Date
    public let days: [DailySummary]
    public let totalIncomeVND: Int64
    public let totalExpenseVND: Int64
    public let netSavingVND: Int64
    public let previousWeekNetVND: Int64
    public let targetVND: Int64
    public let goalProgress: Double
    public let daysMetGoal: Int

    public var deltaVsPreviousWeekVND: Int64 {
        netSavingVND - previousWeekNetVND
    }
}

public struct BankWeeklySummary: Identifiable, Equatable, Sendable {
    public var id: UUID { account.id }
    public let account: BankAccount
    public let incomeVND: Int64
    public let expenseVND: Int64
    public let netSavingVND: Int64
    public let transactionCount: Int
    public let balanceShare: Double
}

public struct DebtSummary: Equatable, Sendable {
    public let totalReceivableVND: Int64
    public let totalPayableVND: Int64
    public let netDebtVND: Int64
    public let activeReceivableCount: Int
    public let activePayableCount: Int
}

public enum LedgerCalculator {
    public static func weeklySummary(snapshot: LedgerSnapshot, weekContaining anchorDate: Date) -> WeeklySummary {
        let weekDates = LedgerCalendar.daysOfWeek(containing: anchorDate)
        let weekStart = weekDates.first ?? LedgerCalendar.startOfWeek(for: anchorDate)
        let weekEnd = weekDates.last ?? weekStart
        let dailyTarget = snapshot.settings.dailyTargetVND

        let days: [DailySummary] = weekDates.map { day in
            let dayTransactions = snapshot.transactions
                .filter { LedgerCalendar.isSameDay($0.date, day) }
                .sorted { $0.date > $1.date }

            let income = dayTransactions
                .filter { $0.kind == .income }
                .reduce(Int64(0)) { $0 + $1.amountVND }
            let expense = dayTransactions
                .filter { $0.kind == .expense }
                .reduce(Int64(0)) { $0 + $1.amountVND }
            let net = income - expense
            let metGoal = dailyTarget > 0 ? net >= dailyTarget : net > 0

            return DailySummary(
                date: day,
                shortLabel: LedgerCalendar.weekdayShortLabel(for: day),
                fullLabel: LedgerCalendar.weekdayFullLabel(for: day),
                incomeVND: income,
                expenseVND: expense,
                netSavingVND: net,
                transactionCount: dayTransactions.count,
                metDailyGoal: metGoal,
                transactions: dayTransactions
            )
        }

        let totalIncome = days.reduce(Int64(0)) { $0 + $1.incomeVND }
        let totalExpense = days.reduce(Int64(0)) { $0 + $1.expenseVND }
        let netSaving = totalIncome - totalExpense
        let daysMetGoal = days.filter { $0.metDailyGoal && $0.transactionCount > 0 }.count

        let prevAnchor = LedgerCalendar.previousWeek(from: anchorDate)
        let prevDates = LedgerCalendar.daysOfWeek(containing: prevAnchor)
        let prevNet = snapshot.transactions
            .filter { tx in prevDates.contains(where: { LedgerCalendar.isSameDay(tx.date, $0) }) }
            .reduce(Int64(0)) { $0 + $1.signedAmountVND }

        let target = snapshot.settings.weeklyTargetVND
        let progress: Double
        if target > 0 {
            progress = min(max(Double(netSaving) / Double(target), 0), 1)
        } else {
            progress = 0
        }

        return WeeklySummary(
            weekStart: weekStart,
            weekEnd: weekEnd,
            days: days,
            totalIncomeVND: totalIncome,
            totalExpenseVND: totalExpense,
            netSavingVND: netSaving,
            previousWeekNetVND: prevNet,
            targetVND: target,
            goalProgress: progress,
            daysMetGoal: daysMetGoal
        )
    }

    public static func bankSummaries(snapshot: LedgerSnapshot, weekContaining anchorDate: Date) -> [BankWeeklySummary] {
        let weekDates = LedgerCalendar.daysOfWeek(containing: anchorDate)
        let totalBalance = max(totalBankBalance(accounts: snapshot.accounts), 1)

        return snapshot.accounts.map { account in
            let matching = snapshot.transactions.filter { tx in
                let inWeek = weekDates.contains(where: { LedgerCalendar.isSameDay(tx.date, $0) })
                let belongs = tx.accountID == account.id ||
                    (tx.accountID == nil && tx.bankLabel.caseInsensitiveCompare(account.bankCode) == .orderedSame)
                return inWeek && belongs
            }

            let income = matching.filter { $0.kind == .income }.reduce(Int64(0)) { $0 + $1.amountVND }
            let expense = matching.filter { $0.kind == .expense }.reduce(Int64(0)) { $0 + $1.amountVND }
            let share = max(0, Double(account.currentBalanceVND) / Double(totalBalance))

            return BankWeeklySummary(
                account: account,
                incomeVND: income,
                expenseVND: expense,
                netSavingVND: income - expense,
                transactionCount: matching.count,
                balanceShare: min(share, 1)
            )
        }
    }

    public static func debtSummary(debts: [DebtRecord]) -> DebtSummary {
        let active = debts.filter { !$0.isSettled }
        let receivable = active.filter { $0.direction == .receivable }
        let payable = active.filter { $0.direction == .payable }

        let totalReceivable = receivable.reduce(Int64(0)) { $0 + $1.remainingVND }
        let totalPayable = payable.reduce(Int64(0)) { $0 + $1.remainingVND }

        return DebtSummary(
            totalReceivableVND: totalReceivable,
            totalPayableVND: totalPayable,
            netDebtVND: totalReceivable - totalPayable,
            activeReceivableCount: receivable.count,
            activePayableCount: payable.count
        )
    }

    public static func totalBankBalance(accounts: [BankAccount]) -> Int64 {
        accounts.reduce(Int64(0)) { $0 + $1.currentBalanceVND }
    }

    public static func realAvailableBalance(snapshot: LedgerSnapshot) -> Int64 {
        let bankTotal = totalBankBalance(accounts: snapshot.accounts)
        let debt = debtSummary(debts: snapshot.debts)
        return bankTotal + debt.netDebtVND
    }

    public static func savingStreakDays(snapshot: LedgerSnapshot, asOf date: Date = Date()) -> Int {
        let calendar = LedgerCalendar.vietnamese
        let today = calendar.startOfDay(for: date)
        var streak = 0

        for offset in 0..<60 {
            guard let day = calendar.date(byAdding: .day, value: -offset, to: today) else { break }
            let dayNet = snapshot.transactions
                .filter { LedgerCalendar.isSameDay($0.date, day) }
                .reduce(Int64(0)) { $0 + $1.signedAmountVND }

            let hasEntries = snapshot.transactions.contains { LedgerCalendar.isSameDay($0.date, day) }
            if offset == 0 && !hasEntries {
                continue
            }
            if hasEntries && dayNet > 0 {
                streak += 1
            } else {
                break
            }
        }

        return streak
    }

    public static func weeklyPlainTextReport(snapshot: LedgerSnapshot, weekContaining anchorDate: Date) -> String {
        let mode = snapshot.settings.currencyMode
        let weekly = weeklySummary(snapshot: snapshot, weekContaining: anchorDate)
        let banks = bankSummaries(snapshot: snapshot, weekContaining: anchorDate)
        let debt = debtSummary(debts: snapshot.debts)

        var lines: [String] = []
        lines.append("Sổ Tiết Kiệm (\(LedgerCalendar.weekRangeTitle(for: anchorDate)))")
        lines.append("Tiền vào: \(CurrencyFormatter.format(weekly.totalIncomeVND, mode: mode))")
        lines.append("Tiền ra: \(CurrencyFormatter.format(weekly.totalExpenseVND, mode: mode))")
        lines.append("Tiết kiệm ròng: \(CurrencyFormatter.format(weekly.netSavingVND, mode: mode, signed: true))")
        lines.append("")
        lines.append("Theo ngày:")
        for day in weekly.days {
            let value = CurrencyFormatter.format(day.netSavingVND, mode: mode, signed: true)
            lines.append("  \(day.fullLabel): \(value)")
        }

        if !banks.isEmpty {
            lines.append("")
            lines.append("Tài khoản ngân hàng:")
            for item in banks {
                let bal = CurrencyFormatter.format(item.account.currentBalanceVND, mode: mode)
                let net = CurrencyFormatter.format(item.netSavingVND, mode: mode, signed: true)
                lines.append("  \(item.account.bankCode) \(item.account.maskedAccountNumber): \(bal) (tuần \(net))")
            }
        }

        let openDebts = snapshot.debts.filter { !$0.isSettled }
        if !openDebts.isEmpty {
            lines.append("")
            lines.append("Nợ đang theo dõi (còn \(CurrencyFormatter.format(debt.netDebtVND, mode: mode, signed: true))):")
            for item in openDebts {
                let amt = CurrencyFormatter.format(item.remainingVND, mode: mode)
                let role = item.direction == .receivable ? "họ nợ" : "mình nợ"
                lines.append("  \(item.personName): \(amt) (\(role))")
            }
        }

        return lines.joined(separator: "\n")
    }
}
