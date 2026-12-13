import SoTietKiemCore
import SwiftUI

struct WeeklyOverviewView: View {
    @Environment(LedgerStore.self) private var store

    @State private var showingAddTransaction = false
    @State private var showingImportAlert = false
    @State private var editingTransaction: LedgerTransaction?
    @State private var presetDateForNew: Date?

    var body: some View {
        let weekly = store.weeklySummary
        let mode = store.currencyMode
        let debt = store.debtSummary

        NavigationStack {
            List {
                statusBannerSection
                weekStripSection(weekly: weekly, mode: mode)
                heroSection(weekly: weekly, debt: debt, mode: mode)
                chartSection(weekly: weekly, mode: mode)
                transactionsSection(mode: mode)
            }
            .iosInsetGroupedList()
            .navigationTitle("Tuần này")
            .refreshable {
                store.reloadFromDisk()
            }
            .toolbar {
                ToolbarItemGroup(placement: .trailingAction) {
                    Button {
                        showingImportAlert = true
                    } label: {
                        Image(systemName: "tray.and.arrow.down")
                    }
                    .accessibilityLabel("Nhập thông báo ngân hàng")

                    Button {
                        presetDateForNew = store.selectedDay ?? Date()
                        showingAddTransaction = true
                    } label: {
                        Image(systemName: "plus")
                    }
                    .accessibilityLabel("Thêm giao dịch")
                }
            }
            .sheet(isPresented: $showingAddTransaction) {
                AddTransactionSheet(
                    initialDate: presetDateForNew ?? Date(),
                    editingTransaction: nil
                )
            }
            .sheet(item: $editingTransaction) { transaction in
                AddTransactionSheet(
                    initialDate: transaction.date,
                    editingTransaction: transaction
                )
            }
            .sheet(isPresented: $showingImportAlert) {
                ImportNotificationSheet()
            }
        }
    }

    @ViewBuilder
    private var statusBannerSection: some View {
        if let status = store.lastStatusMessage {
            Section {
                HStack(spacing: Theme.space2) {
                    Image(systemName: "checkmark.circle.fill")
                        .foregroundStyle(Theme.income)
                    Text(status)
                        .font(.subheadline)
                    Spacer()
                    Button("Đóng") {
                        store.lastStatusMessage = nil
                    }
                    .font(.subheadline)
                }
            }
        }
    }

    private func weekStripSection(weekly: WeeklySummary, mode: CurrencyDisplayMode) -> some View {
        Section {
            weekNavigatorHeader
                .listRowInsets(EdgeInsets(top: Theme.space2, leading: 0, bottom: Theme.space2, trailing: 0))
                .listRowBackground(Color.clear)
                .listRowSeparator(.hidden)

            WeekdayStampStrip(
                days: weekly.days,
                selectedDay: store.selectedDay,
                currencyMode: mode,
                onSelect: { store.toggleSelectedDay($0) }
            )
            .listRowInsets(EdgeInsets(top: Theme.space1, leading: 0, bottom: Theme.space2, trailing: 0))
            .listRowBackground(Color.clear)
            .listRowSeparator(.hidden)
        }
    }

    private func heroSection(weekly: WeeklySummary, debt: DebtSummary, mode: CurrencyDisplayMode) -> some View {
        Section {
            heroSummaryBlock(weekly: weekly, debt: debt, mode: mode)
        }
    }

    private func chartSection(weekly: WeeklySummary, mode: CurrencyDisplayMode) -> some View {
        Section {
            WeeklyCashflowChart(
                days: weekly.days,
                selectedDay: store.selectedDay,
                currencyMode: mode,
                onSelectDay: { store.toggleSelectedDay($0) }
            )
            .listRowInsets(EdgeInsets())
            .listRowBackground(Color.clear)
        }
    }

    private func transactionsSection(mode: CurrencyDisplayMode) -> some View {
        Section {
            if store.displayedTransactions.isEmpty {
                emptyTransactionsView
            } else {
                ForEach(store.displayedTransactions) { transaction in
                    Button {
                        editingTransaction = transaction
                    } label: {
                        TransactionRowView(entry: transaction, currencyMode: mode)
                    }
                    .buttonStyle(.plain)
                    .swipeActions(edge: .trailing, allowsFullSwipe: true) {
                        Button(role: .destructive) {
                            store.deleteTransaction(id: transaction.id)
                        } label: {
                            Label("Xóa", systemImage: "trash")
                        }
                    }
                }
            }
        } header: {
            HStack {
                Text(transactionSectionTitle)
                Spacer()
                if store.selectedDay != nil {
                    Button("Xem cả tuần") {
                        store.selectedDay = nil
                    }
                    .font(.footnote)
                }
            }
        }
    }

    private var emptyTransactionsView: some View {
        ContentUnavailableView {
            Label(
                store.selectedDay == nil ? "Tuần này chưa có giao dịch" : "Ngày này chưa có giao dịch",
                systemImage: "tray"
            )
        } description: {
            Text("Nhấn dấu cộng để ghi tay hoặc dán thông báo trừ, cộng tiền từ ngân hàng")
        } actions: {
            Button("Ghi giao dịch") {
                presetDateForNew = store.selectedDay ?? Date()
                showingAddTransaction = true
            }
            .buttonStyle(.borderedProminent)
        }
    }

    private var weekNavigatorHeader: some View {
        HStack {
            Button {
                store.goToPreviousWeek()
            } label: {
                Image(systemName: "chevron.left")
                    .frame(width: 36, height: 36)
            }
            .buttonStyle(.bordered)
            .accessibilityLabel("Tuần trước")

            Spacer()

            VStack(spacing: 2) {
                Text(LedgerCalendar.weekRangeTitle(for: store.selectedWeekAnchor))
                    .font(.headline.monospacedDigit())
                    .foregroundStyle(.primary)

                if !LedgerCalendar.isSameWeek(store.selectedWeekAnchor, Date()) {
                    Button("Về tuần hiện tại") {
                        store.goToCurrentWeek()
                    }
                    .font(.caption)
                } else if store.savingStreakDays > 0 {
                    Text("Chuỗi tiết kiệm \(store.savingStreakDays) ngày")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }

            Spacer()

            Button {
                store.goToNextWeek()
            } label: {
                Image(systemName: "chevron.right")
                    .frame(width: 36, height: 36)
            }
            .buttonStyle(.bordered)
            .accessibilityLabel("Tuần sau")
        }
    }

    @ViewBuilder
    private func heroSummaryBlock(weekly: WeeklySummary, debt: DebtSummary, mode: CurrencyDisplayMode) -> some View {
        let activeDay = store.displayedDaySummary
        let netAmount = activeDay?.netSavingVND ?? weekly.netSavingVND
        let incomeAmount = activeDay?.incomeVND ?? weekly.totalIncomeVND
        let expenseAmount = activeDay?.expenseVND ?? weekly.totalExpenseVND

        VStack(alignment: .leading, spacing: Theme.space3) {
            HStack(alignment: .firstTextBaseline) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(activeDay == nil ? "Tiết kiệm ròng tuần" : "Tiết kiệm ngày \(activeDay?.fullLabel ?? "")")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)

                    Text(CurrencyFormatter.format(netAmount, mode: mode, signed: true))
                        .font(.largeTitle.weight(.semibold).monospacedDigit())
                        .foregroundStyle(netAmount >= 0 ? Theme.income : Theme.expense)
                }

                Spacer()

                if activeDay == nil && weekly.previousWeekNetVND != 0 {
                    let delta = weekly.deltaVsPreviousWeekVND
                    Text("\(CurrencyFormatter.format(delta, mode: mode, signed: true)) so với tuần trước")
                        .font(.caption.monospacedDigit())
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.trailing)
                }
            }

            if activeDay == nil && weekly.targetVND > 0 {
                VStack(alignment: .leading, spacing: Theme.space1) {
                    ProgressView(value: weekly.goalProgress)
                        .tint(Theme.accent)

                    HStack {
                        Text("Mục tiêu tuần \(CurrencyFormatter.format(weekly.targetVND, mode: mode))")
                            .font(.caption.monospacedDigit())
                            .foregroundStyle(.secondary)

                        Spacer()

                        Text("\(weekly.daysMetGoal)/7 ngày đạt mức")
                            .font(.caption.monospacedDigit())
                            .foregroundStyle(.secondary)
                    }
                }
            }

            Divider()

            HStack(spacing: Theme.space3) {
                metricColumn(
                    title: "Tiền vào",
                    value: CurrencyFormatter.format(incomeAmount, mode: mode),
                    color: Theme.income
                )

                Divider()
                    .frame(height: 32)

                metricColumn(
                    title: "Tiền ra",
                    value: CurrencyFormatter.format(expenseAmount, mode: mode),
                    color: Theme.expense
                )

                Divider()
                    .frame(height: 32)

                metricColumn(
                    title: "Nợ theo dõi",
                    value: CurrencyFormatter.format(debt.netDebtVND, mode: mode, signed: true),
                    color: Theme.debt
                )
            }
        }
        .padding(.vertical, Theme.space2)
    }

    private func metricColumn(title: String, value: String, color: Color) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(title)
                .font(.caption)
                .foregroundStyle(.secondary)
            Text(value)
                .font(.subheadline.weight(.semibold).monospacedDigit())
                .foregroundStyle(color)
                .lineLimit(1)
                .minimumScaleFactor(0.8)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private var transactionSectionTitle: String {
        if let day = store.displayedDaySummary {
            return "Giao dịch \(day.fullLabel) (\(LedgerCalendar.dayMonthLabel(for: day.date)))"
        }
        return "Giao dịch trong tuần"
    }
}
