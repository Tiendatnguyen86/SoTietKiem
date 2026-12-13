import SoTietKiemCore
import SwiftUI

struct AddAccountSheet: View {
    @Environment(LedgerStore.self) private var store
    @Environment(\.dismiss) private var dismiss

    let editingAccount: BankAccount?

    @State private var bankCode = "MB"
    @State private var bankName = "MB Bank"
    @State private var accountNumber = ""
    @State private var balanceText = ""
    @State private var isPrimary = false

    private let quickBanks: [(code: String, name: String)] = [
        ("MB", "MB Bank"),
        ("TP", "TPBank"),
        ("VCB", "Vietcombank"),
        ("TCB", "Techcombank"),
        ("ACB", "ACB"),
        ("VPB", "VPBank"),
    ]

    private var parsedBalanceVND: Int64 {
        CurrencyFormatter.parseUserInput(balanceText, defaultThousands: true) ?? 0
    }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: Theme.space2) {
                            ForEach(quickBanks, id: \.code) { item in
                                Button(item.code) {
                                    bankCode = item.code
                                    bankName = item.name
                                }
                                .buttonStyle(.bordered)
                                .tint(bankCode == item.code ? Theme.accent : .secondary)
                                .controlSize(.small)
                            }
                        }
                    }

                    TextField("Mã ngân hàng (ví dụ: MB, TP)", text: $bankCode)
                    TextField("Tên ngân hàng", text: $bankName)
                    TextField("Số tài khoản (hoặc 4 số cuối)", text: $accountNumber)
                        .keyboardType(.asciiCapable)
                } header: {
                    Text("Thông tin ngân hàng")
                }

                Section {
                    HStack {
                        Text("Số dư hiện tại")
                        Spacer()
                        TextField("0k", text: $balanceText)
                            .keyboardType(.decimalPad)
                            .multilineTextAlignment(.trailing)
                            .font(.body.monospacedDigit())
                    }

                    Toggle("Đặt làm tài khoản chính", isOn: $isPrimary)
                } footer: {
                    Text("Số dư hiển thị: \(CurrencyFormatter.format(parsedBalanceVND, mode: .fullVND))")
                }
            }
            .navigationTitle(editingAccount == nil ? "Thêm tài khoản" : "Sửa tài khoản")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Hủy") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Lưu") {
                        save()
                    }
                    .disabled(bankCode.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                }
            }
            .onAppear {
                if let editingAccount {
                    bankCode = editingAccount.bankCode
                    bankName = editingAccount.bankName
                    accountNumber = editingAccount.accountNumber
                    balanceText = CurrencyFormatter.format(editingAccount.currentBalanceVND, mode: .compactK)
                    isPrimary = editingAccount.isPrimary
                }
            }
        }
    }

    private func save() {
        if var updated = editingAccount {
            updated.bankCode = bankCode.trimmingCharacters(in: .whitespacesAndNewlines).uppercased()
            updated.bankName = bankName.trimmingCharacters(in: .whitespacesAndNewlines)
            updated.accountNumber = accountNumber.trimmingCharacters(in: .whitespacesAndNewlines)
            updated.currentBalanceVND = parsedBalanceVND
            updated.isPrimary = isPrimary
            store.updateAccount(updated)
        } else {
            store.addAccount(
                bankCode: bankCode,
                bankName: bankName,
                accountNumber: accountNumber,
                balanceVND: parsedBalanceVND,
                isPrimary: isPrimary
            )
        }
        dismiss()
    }
}
