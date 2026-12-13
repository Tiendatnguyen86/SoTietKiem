import SoTietKiemCore
import SwiftUI

struct AddDebtSheet: View {
    @Environment(LedgerStore.self) private var store
    @Environment(\.dismiss) private var dismiss

    let defaultDirection: DebtDirection

    @State private var direction: DebtDirection
    @State private var personName = ""
    @State private var amountText = ""
    @State private var note = ""
    @State private var hasDueDate = false
    @State private var dueDate = Date()

    init(defaultDirection: DebtDirection = .receivable) {
        self.defaultDirection = defaultDirection
        _direction = State(initialValue: defaultDirection)
    }

    private var parsedAmountVND: Int64? {
        CurrencyFormatter.parseUserInput(amountText, defaultThousands: true)
    }

    private var canSave: Bool {
        !personName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty && (parsedAmountVND ?? 0) > 0
    }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    Picker("Loại khoản nợ", selection: $direction) {
                        ForEach(DebtDirection.allCases, id: \.self) { item in
                            Text(item.title).tag(item)
                        }
                    }
                    .pickerStyle(.segmented)
                }

                Section {
                    TextField("Tên người (ví dụ: Vy, Hạnh, Bảo)", text: $personName)

                    HStack {
                        Text("Số tiền")
                        Spacer()
                        TextField("50k", text: $amountText)
                            .keyboardType(.decimalPad)
                            .multilineTextAlignment(.trailing)
                            .font(.body.monospacedDigit())
                    }

                    TextField("Ghi chú", text: $note)
                } footer: {
                    if let parsedAmountVND, parsedAmountVND > 0 {
                        Text("Giá trị: \(CurrencyFormatter.format(parsedAmountVND, mode: .fullVND))")
                    }
                }

                Section {
                    Toggle("Đặt hạn nhắc", isOn: $hasDueDate)
                    if hasDueDate {
                        DatePicker("Ngày hẹn", selection: $dueDate, displayedComponents: .date)
                    }
                }
            }
            .navigationTitle("Thêm khoản nợ")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Hủy") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Lưu") {
                        guard let amountVND = parsedAmountVND, amountVND > 0 else { return }
                        store.addDebt(
                            personName: personName,
                            amountVND: amountVND,
                            direction: direction,
                            note: note,
                            dueDate: hasDueDate ? dueDate : nil
                        )
                        dismiss()
                    }
                    .disabled(!canSave)
                }
            }
        }
    }
}

struct SettleDebtSheet: View {
    @Environment(LedgerStore.self) private var store
    @Environment(\.dismiss) private var dismiss

    let debt: DebtRecord

    @State private var amountText = ""
    @State private var selectedAccountID: UUID?
    @State private var settledTrigger = 0

    private var parsedAmountVND: Int64? {
        CurrencyFormatter.parseUserInput(amountText, defaultThousands: true)
    }

    var body: some View {
        let mode = store.currencyMode

        NavigationStack {
            Form {
                Section {
                    LabeledContent("Người liên quan", value: debt.personName)
                    LabeledContent("Còn lại", value: CurrencyFormatter.format(debt.remainingVND, mode: mode))
                }

                Section {
                    HStack {
                        Text("Số tiền thanh toán")
                        Spacer()
                        TextField("50k", text: $amountText)
                            .keyboardType(.decimalPad)
                            .multilineTextAlignment(.trailing)
                            .font(.body.monospacedDigit())
                    }

                    Picker("Cập nhật vào tài khoản", selection: $selectedAccountID) {
                        Text("Chỉ đánh dấu sổ nợ").tag(Optional<UUID>.none)
                        ForEach(store.snapshot.accounts) { account in
                            Text("\(account.bankCode) (\(account.maskedAccountNumber))")
                                .tag(Optional(account.id))
                        }
                    }
                } header: {
                    Text("Thanh toán một phần hoặc toàn bộ")
                } footer: {
                    Text("Nếu chọn tài khoản ngân hàng, giao dịch thu hoặc trả nợ sẽ tự động cộng trừ vào số dư và bảng tuần")
                }
            }
            .navigationTitle(debt.direction == .receivable ? "Thu nợ" : "Trả nợ")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Hủy") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Xác nhận") {
                        let amount = parsedAmountVND ?? debt.remainingVND
                        store.recordDebtPayment(
                            id: debt.id,
                            paidDeltaVND: amount,
                            accountID: selectedAccountID
                        )
                        settledTrigger += 1
                        dismiss()
                    }
                    .disabled((parsedAmountVND ?? 0) <= 0)
                }
            }
            .sensoryFeedback(.success, trigger: settledTrigger)
            .onAppear {
                amountText = CurrencyFormatter.format(debt.remainingVND, mode: .compactK)
                selectedAccountID = store.snapshot.accounts.first(where: \.isPrimary)?.id
            }
        }
    }
}
