import SoTietKiemCore
import SwiftUI

struct AccountsView: View {
    @Environment(LedgerStore.self) private var store

    @State private var showingAddAccount = false
    @State private var showingImportAlert = false

    var body: some View {
        let mode = store.currencyMode
        let bankSummaries = store.bankSummaries

        NavigationStack {
            List {
                Section {
                    VStack(alignment: .leading, spacing: Theme.space2) {
                        Text("Tổng tiền tài khoản")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)

                        Text(CurrencyFormatter.format(store.totalBankBalanceVND, mode: mode))
                            .font(.largeTitle.weight(.semibold).monospacedDigit())
                            .foregroundStyle(.primary)

                        HStack {
                            Text("Khả dụng sau khi cộng trừ nợ")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                            Spacer()
                            Text(CurrencyFormatter.format(store.realAvailableBalanceVND, mode: mode))
                                .font(.subheadline.weight(.medium).monospacedDigit())
                                .foregroundStyle(Theme.accent)
                        }
                    }
                    .padding(.vertical, Theme.space1)
                }

                Section {
                    if bankSummaries.isEmpty {
                        ContentUnavailableView {
                            Label("Chưa có tài khoản ngân hàng", systemImage: "building.columns")
                        } description: {
                            Text("Thêm tài khoản MB, TPBank hoặc ngân hàng bạn dùng để tự động cộng trừ khi có biến động")
                        } actions: {
                            Button("Thêm tài khoản") {
                                showingAddAccount = true
                            }
                            .buttonStyle(.borderedProminent)
                        }
                    } else {
                        ForEach(bankSummaries) { item in
                            NavigationLink {
                                AccountDetailView(accountID: item.account.id)
                            } label: {
                                accountRow(item: item, mode: mode)
                            }
                        }
                    }
                } header: {
                    Text("Tài khoản và dòng tiền tuần")
                }

                Section {
                    Button {
                        showingImportAlert = true
                    } label: {
                        Label("Dán thông báo biến động số dư", systemImage: "tray.and.arrow.down")
                    }

                    NavigationLink {
                        AutomationGuideView()
                    } label: {
                        Label("Tự động nhận thông báo ngân hàng", systemImage: "bolt.badge.clock")
                    }
                } header: {
                    Text("Cập nhật số dư từ thông báo")
                }
            }
            .listStyle(.insetGrouped)
            .navigationTitle("Tài khoản")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        showingAddAccount = true
                    } label: {
                        Image(systemName: "plus")
                    }
                    .accessibilityLabel("Thêm tài khoản")
                }
            }
            .sheet(isPresented: $showingAddAccount) {
                AddAccountSheet(editingAccount: nil)
            }
            .sheet(isPresented: $showingImportAlert) {
                ImportNotificationSheet()
            }
        }
    }

    private func accountRow(item: BankWeeklySummary, mode: CurrencyDisplayMode) -> some View {
        VStack(alignment: .leading, spacing: Theme.space2) {
            HStack(alignment: .firstTextBaseline) {
                VStack(alignment: .leading, spacing: 2) {
                    HStack(spacing: Theme.space2) {
                        Text(item.account.bankCode)
                            .font(.headline)
                            .foregroundStyle(.primary)

                        Text(item.account.maskedAccountNumber)
                            .font(.subheadline.monospacedDigit())
                            .foregroundStyle(.secondary)
                    }

                    Text(item.account.bankName)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }

                Spacer()

                Text(CurrencyFormatter.format(item.account.currentBalanceVND, mode: mode))
                    .font(.headline.monospacedDigit())
                    .foregroundStyle(.primary)
            }

            ProgressView(value: item.balanceShare)
                .tint(Theme.accent)

            HStack {
                Text("Vào \(CurrencyFormatter.format(item.incomeVND, mode: mode))")
                    .font(.caption.monospacedDigit())
                    .foregroundStyle(Theme.income)

                Spacer()

                Text("Ra \(CurrencyFormatter.format(item.expenseVND, mode: mode))")
                    .font(.caption.monospacedDigit())
                    .foregroundStyle(Theme.expense)

                Spacer()

                Text("Tuần \(CurrencyFormatter.format(item.netSavingVND, mode: mode, signed: true))")
                    .font(.caption.monospacedDigit())
                    .foregroundStyle(.secondary)
            }
        }
        .padding(.vertical, Theme.space1)
    }
}
