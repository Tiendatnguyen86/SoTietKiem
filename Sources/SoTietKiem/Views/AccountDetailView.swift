import SoTietKiemCore
import SwiftUI

struct AccountDetailView: View {
    @Environment(LedgerStore.self) private var store
    @Environment(\.dismiss) private var dismiss

    let accountID: UUID

    @State private var showingEditAccount = false
    @State private var showingAddTransaction = false
    @State private var showingDeleteConfirm = false

    private var account: BankAccount? {
        store.snapshot.accounts.first { $0.id == accountID }
    }

    private var accountTransactions: [Transaction] {
        guard let account else { return [] }
        return store.snapshot.transactions
            .filter {
                $0.accountID == account.id ||
                ($0.accountID == nil && $0.bankLabel.caseInsensitiveCompare(account.bankCode) == .orderedSame)
            }
            .sorted { $0.date > $1.date }
    }

    var body: some View {
        let mode = store.currencyMode

        List {
            if let account {
                Section {
                    LabeledContent("Ngân hàng", value: account.bankName)
                    LabeledContent("Số tài khoản", value: account.accountNumber)
                    LabeledContent(
                        "Số dư hiện tại",
                        value: CurrencyFormatter.format(account.currentBalanceVND, mode: mode)
                    )
                }

                Section {
                    if accountTransactions.isEmpty {
                        Text("Chưa có giao dịch nào gắn với tài khoản này")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                    } else {
                        ForEach(accountTransactions) { transaction in
                            TransactionRowView(transaction: transaction, currencyMode: mode)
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
                    Text("Lịch sử giao dịch")
                }

                Section {
                    Button("Xóa tài khoản này", role: .destructive) {
                        showingDeleteConfirm = true
                    }
                }
            } else {
                ContentUnavailableView("Không tìm thấy tài khoản", systemImage: "building.columns")
            }
        }
        .listStyle(.insetGrouped)
        .navigationTitle(account?.bankCode ?? "Tài khoản")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItemGroup(placement: .topBarTrailing) {
                if account != nil {
                    Button("Sửa") {
                        showingEditAccount = true
                    }
                    Button {
                        showingAddTransaction = true
                    } label: {
                        Image(systemName: "plus")
                    }
                    .accessibilityLabel("Thêm giao dịch cho tài khoản này")
                }
            }
        }
        .sheet(isPresented: $showingEditAccount) {
            if let account {
                AddAccountSheet(editingAccount: account)
            }
        }
        .sheet(isPresented: $showingAddTransaction) {
            AddTransactionSheet(
                initialDate: Date(),
                initialAccountID: accountID,
                editingTransaction: nil
            )
        }
        .confirmationDialog(
            "Xóa tài khoản này?",
            isPresented: $showingDeleteConfirm,
            titleVisibility: .visible
        ) {
            Button("Xóa tài khoản", role: .destructive) {
                store.deleteAccount(id: accountID)
                dismiss()
            }
            Button("Hủy", role: .cancel) {}
        } message: {
            Text("Các giao dịch cũ vẫn được giữ lại trong sổ tuần")
        }
    }
}
