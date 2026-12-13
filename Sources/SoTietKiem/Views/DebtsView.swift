import SoTietKiemCore
import SwiftUI

struct DebtsView: View {
    @Environment(LedgerStore.self) private var store

    enum DebtFilter: String, CaseIterable {
        case receivable = "Họ nợ mình"
        case payable = "Mình nợ họ"
        case settled = "Đã xong"
    }

    @State private var filter: DebtFilter = .receivable
    @State private var searchText = ""
    @State private var showingAddDebt = false
    @State private var settlingDebt: DebtRecord?

    private var filteredDebts: [DebtRecord] {
        let base: [DebtRecord]
        switch filter {
        case .receivable:
            base = store.snapshot.debts.filter { !$0.isSettled && $0.direction == .receivable }
        case .payable:
            base = store.snapshot.debts.filter { !$0.isSettled && $0.direction == .payable }
        case .settled:
            base = store.snapshot.debts.filter(\.isSettled)
        }

        let query = searchText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !query.isEmpty else { return base }
        return base.filter {
            $0.personName.localizedCaseInsensitiveContains(query) ||
            $0.note.localizedCaseInsensitiveContains(query)
        }
    }

    var body: some View {
        let summary = store.debtSummary
        let mode = store.currencyMode

        NavigationStack {
            List {
                Section {
                    HStack(spacing: Theme.space3) {
                        VStack(alignment: .leading, spacing: 2) {
                            Text("Họ nợ mình")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                            Text(CurrencyFormatter.format(summary.totalReceivableVND, mode: mode))
                                .font(.title3.weight(.semibold).monospacedDigit())
                                .foregroundStyle(Theme.income)
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)

                        Divider()
                            .frame(height: 36)

                        VStack(alignment: .leading, spacing: 2) {
                            Text("Mình nợ họ")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                            Text(CurrencyFormatter.format(summary.totalPayableVND, mode: mode))
                                .font(.title3.weight(.semibold).monospacedDigit())
                                .foregroundStyle(Theme.expense)
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                    }
                    .padding(.vertical, Theme.space1)
                }

                Section {
                    Picker("Phân loại nợ", selection: $filter) {
                        ForEach(DebtFilter.allCases, id: \.self) { item in
                            Text(item.rawValue).tag(item)
                        }
                    }
                    .pickerStyle(.segmented)
                    .listRowInsets(EdgeInsets(top: Theme.space1, leading: 0, bottom: Theme.space1, trailing: 0))
                    .listRowBackground(Color.clear)
                }

                Section {
                    if filteredDebts.isEmpty {
                        ContentUnavailableView {
                            Label("Không có khoản nợ nào", systemImage: "person.2")
                        } description: {
                            Text("Nhấn dấu cộng để ghi nhanh tên người và số tiền")
                        }
                    } else {
                        ForEach(filteredDebts) { debt in
                            debtRow(debt: debt, mode: mode)
                                .swipeActions(edge: .leading, allowsFullSwipe: true) {
                                    if !debt.isSettled {
                                        Button {
                                            settlingDebt = debt
                                        } label: {
                                            Label(debt.direction.shortActionLabel, systemImage: "checkmark.circle")
                                        }
                                        .tint(Theme.income)
                                    } else {
                                        Button {
                                            store.reopenDebt(id: debt.id)
                                        } label: {
                                            Label("Mở lại", systemImage: "arrow.uturn.backward")
                                        }
                                        .tint(Theme.accent)
                                    }
                                }
                                .swipeActions(edge: .trailing, allowsFullSwipe: true) {
                                    Button(role: .destructive) {
                                        store.deleteDebt(id: debt.id)
                                    } label: {
                                        Label("Xóa", systemImage: "trash")
                                    }
                                }
                        }
                    }
                } header: {
                    Text(filter.rawValue)
                }
            }
            .listStyle(.insetGrouped)
            .navigationTitle("Sổ nợ")
            .searchable(text: $searchText, prompt: "Tìm theo tên hoặc ghi chú")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        showingAddDebt = true
                    } label: {
                        Image(systemName: "plus")
                    }
                    .accessibilityLabel("Thêm khoản nợ")
                }
            }
            .sheet(isPresented: $showingAddDebt) {
                AddDebtSheet(defaultDirection: filter == .payable ? .payable : .receivable)
            }
            .sheet(item: $settlingDebt) { debt in
                SettleDebtSheet(debt: debt)
            }
        }
    }

    private func debtRow(debt: DebtRecord, mode: CurrencyDisplayMode) -> some View {
        Button {
            if !debt.isSettled {
                settlingDebt = debt
            }
        } label: {
            HStack(alignment: .center, spacing: Theme.space3) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(debt.personName)
                        .font(.body.weight(.medium))
                        .foregroundStyle(.primary)

                    if !debt.note.isEmpty {
                        Text(debt.note)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                            .lineLimit(1)
                    } else {
                        Text(LedgerCalendar.dayMonthLabel(for: debt.createdAt))
                            .font(.caption.monospacedDigit())
                            .foregroundStyle(.secondary)
                    }
                }

                Spacer()

                VStack(alignment: .trailing, spacing: 2) {
                    Text(CurrencyFormatter.format(debt.isSettled ? debt.amountVND : debt.remainingVND, mode: mode))
                        .font(.body.weight(.semibold).monospacedDigit())
                        .foregroundStyle(
                            debt.isSettled
                                ? Color.secondary
                                : (debt.direction == .receivable ? Theme.income : Theme.expense)
                        )

                    if debt.paidAmountVND > 0 && !debt.isSettled {
                        Text("Đã trả \(CurrencyFormatter.format(debt.paidAmountVND, mode: mode))")
                            .font(.caption2.monospacedDigit())
                            .foregroundStyle(.secondary)
                    } else if debt.isSettled {
                        Text("Hoàn tất")
                            .font(.caption2)
                            .foregroundStyle(.secondary)
                    }
                }
            }
            .padding(.vertical, Theme.space1)
        }
        .buttonStyle(.plain)
    }
}
