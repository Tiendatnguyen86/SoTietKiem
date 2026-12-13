import SoTietKiemCore
import SwiftUI
#if canImport(UIKit)
import UIKit
#endif

struct ImportNotificationSheet: View {
    @Environment(LedgerStore.self) private var store
    @Environment(\.dismiss) private var dismiss

    @State private var rawText = ""
    @State private var importedTrigger = 0

    private var parsedAlerts: [ParsedBankAlert] {
        BankNotificationParser.parseBatch(rawText)
    }

    var body: some View {
        let mode = store.currencyMode

        NavigationStack {
            Form {
                Section {
                    TextEditor(text: $rawText)
                        .frame(minHeight: 112)
                        .font(.footnote.monospaced())

                    HStack(spacing: Theme.space2) {
                        Button("Dán từ bộ nhớ tạm") {
                            pasteClipboard()
                        }
                        .buttonStyle(.bordered)
                        .controlSize(.small)

                        Button("Mẫu MB") {
                            rawText = "TK 055xxxx4211|GD: -95,000VND 14/12/26 12:15|SD: 3,480,000VND|ND: Com trua"
                        }
                        .buttonStyle(.bordered)
                        .controlSize(.small)

                        Button("Mẫu TPBank") {
                            rawText = "(TPBank): TK xxxx085 PS:+300.000VND 14/12/26 14:20 SD: 2.315.000VND ND: Chuyen khoan tiet kiem"
                        }
                        .buttonStyle(.bordered)
                        .controlSize(.small)
                    }
                } header: {
                    Text("Nội dung thông báo ngân hàng")
                } footer: {
                    Text("Hỗ trợ dán một hoặc nhiều dòng thông báo SMS, email hoặc thông báo đẩy từ MB, TPBank, VCB, Techcombank, ACB, MoMo")
                }

                Section {
                    if parsedAlerts.isEmpty {
                        Text("Dán thông báo có chứa số tiền giao dịch để xem trước kết quả phân tích")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                    } else {
                        ForEach(Array(parsedAlerts.enumerated()), id: \.offset) { _, alert in
                            VStack(alignment: .leading, spacing: Theme.space1) {
                                HStack {
                                    Text(alert.bankCode)
                                        .font(.headline)
                                    if let hint = alert.accountHint {
                                        Text("•••• \(hint)")
                                            .font(.subheadline.monospacedDigit())
                                            .foregroundStyle(.secondary)
                                    }
                                    Spacer()
                                    Text(
                                        CurrencyFormatter.format(
                                            alert.kind == .income ? alert.amountVND : -alert.amountVND,
                                            mode: mode,
                                            signed: true
                                        )
                                    )
                                    .font(.headline.monospacedDigit())
                                    .foregroundStyle(alert.kind == .income ? Theme.income : Theme.expense)
                                }

                                Text(alert.note)
                                    .font(.subheadline)
                                    .foregroundStyle(.primary)

                                if let balance = alert.balanceAfterVND {
                                    Text("Số dư mới: \(CurrencyFormatter.format(balance, mode: mode))")
                                        .font(.caption.monospacedDigit())
                                        .foregroundStyle(.secondary)
                                }
                            }
                            .padding(.vertical, Theme.space1)
                        }
                    }
                } header: {
                    Text("Xem trước (\(parsedAlerts.count) biến động)")
                }
            }
            .navigationTitle("Nhập thông báo NH")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Hủy") {
                        dismiss()
                    }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Lưu (\(parsedAlerts.count))") {
                        store.importAlerts(parsedAlerts)
                        importedTrigger += 1
                        dismiss()
                    }
                    .disabled(parsedAlerts.isEmpty)
                }
            }
            .sensoryFeedback(.success, trigger: importedTrigger)
        }
    }

    private func pasteClipboard() {
        #if canImport(UIKit)
        if let string = UIPasteboard.general.string {
            rawText = string
        }
        #endif
    }
}
