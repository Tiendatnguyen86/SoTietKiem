import SoTietKiemCore
import SwiftUI

struct AddTransactionSheet: View {
    @Environment(LedgerStore.self) private var store
    @Environment(\.dismiss) private var dismiss

    let initialDate: Date
    let initialAccountID: UUID?
    let editingTransaction: LedgerTransaction?

    @State private var kind: TransactionKind = .income
    @State private var amountText = ""
    @State private var selectedAccountID: UUID?
    @State private var note = ""
    @State private var date: Date
    @State private var savedTrigger = 0
    @FocusState private var isAmountFocused: Bool

    private let quickAmounts: [Int64] = [50_000, 100_000, 200_000, 500_000]

    init(
        initialDate: Date = Date(),
        initialAccountID: UUID? = nil,
        editingTransaction: LedgerTransaction? = nil
    ) {
        self.initialDate = initialDate
        self.initialAccountID = initialAccountID
        self.editingTransaction = editingTransaction
        _date = State(initialValue: editingTransaction?.date ?? initialDate)
    }

    private var parsedAmountVND: Int64? {
        CurrencyFormatter.parseUserInput(amountText, defaultThousands: true)
    }

    private var canSave: Bool {
        (parsedAmountVND ?? 0) > 0
    }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    Picker("Loại giao dịch", selection: $kind) {
                        ForEach(TransactionKind.allCases, id: \.self) { item in
                            Text(item.title).tag(item)
                        }
                    }
                    .pickerStyle(.segmented)
                    .listRowInsets(EdgeInsets(top: Theme.space2, leading: Theme.space4, bottom: Theme.space2, trailing: Theme.space4))
                }

                Section {
                    HStack {
                        Text("Số tiền")
                        Spacer()
                        TextField("50k", text: $amountText)
                            .iosDecimalPadKeyboard()
                            .multilineTextAlignment(.trailing)
                            .font(.title3.weight(.semibold).monospacedDigit())
                            .focused($isAmountFocused)
                    }

                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: Theme.space2) {
                            ForEach(quickAmounts, id: \.self) { preset in
                                Button("+\(CurrencyFormatter.format(preset, mode: .compactK))") {
                                    let current = parsedAmountVND ?? 0
                                    let updated = current + preset
                                    amountText = CurrencyFormatter.format(updated, mode: .compactK)
                                }
                                .buttonStyle(.bordered)
                                .controlSize(.small)
                            }
                        }
                        .padding(.vertical, Theme.space1)
                    }
                } header: {
                    Text("Số tiền")
                } footer: {
                    if let parsedAmountVND, parsedAmountVND > 0 {
                        Text("Giá trị: \(CurrencyFormatter.format(parsedAmountVND, mode: .fullVND))")
                            .font(.caption.monospacedDigit())
                    } else {
                        Text("Nhập 50 cho 50k hoặc 1.5tr cho 1.500.000 ₫")
                    }
                }

                Section {
                    Picker("Tài khoản", selection: $selectedAccountID) {
                        Text("Tiền mặt").tag(Optional<UUID>.none)
                        ForEach(store.snapshot.accounts) { account in
                            Text("\(account.bankCode) (\(account.maskedAccountNumber))")
                                .tag(Optional(account.id))
                        }
                    }

                    TextField("Ghi chú (ví dụ: Tiết kiệm, Ăn trưa)", text: $note)

                    DatePicker("Thời gian", selection: $date, displayedComponents: [.date, .hourAndMinute])
                } header: {
                    Text("Chi tiết")
                }
            }
            .navigationTitle(editingTransaction == nil ? "Ghi giao dịch" : "Sửa giao dịch")
            .iosInlineNavigationTitle()
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Hủy") {
                        dismiss()
                    }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Lưu") {
                        save()
                    }
                    .disabled(!canSave)
                }
                #if os(iOS)
                ToolbarItemGroup(placement: .keyboard) {
                    Spacer()
                    Button("Xong") {
                        isAmountFocused = false
                    }
                }
                #endif
            }
            .sensoryFeedback(.success, trigger: savedTrigger)
            .onAppear {
                if let editingTransaction {
                    kind = editingTransaction.kind
                    amountText = CurrencyFormatter.format(editingTransaction.amountVND, mode: .compactK)
                    selectedAccountID = editingTransaction.accountID
                    note = editingTransaction.note
                    date = editingTransaction.date
                } else {
                    selectedAccountID = initialAccountID ?? store.snapshot.accounts.first(where: \.isPrimary)?.id
                    isAmountFocused = true
                }
            }
        }
    }

    private func save() {
        guard let amountVND = parsedAmountVND, amountVND > 0 else { return }
        if var existing = editingTransaction {
            existing.kind = kind
            existing.amountVND = amountVND
            existing.accountID = selectedAccountID
            existing.note = note.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
                ? kind.title
                : note.trimmingCharacters(in: .whitespacesAndNewlines)
            existing.date = date
            store.updateTransaction(existing)
        } else {
            store.addTransaction(
                accountID: selectedAccountID,
                kind: kind,
                amountVND: amountVND,
                date: date,
                note: note
            )
        }
        savedTrigger += 1
        dismiss()
    }
}
