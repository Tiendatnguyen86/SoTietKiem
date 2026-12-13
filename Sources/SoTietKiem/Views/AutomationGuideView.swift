import SoTietKiemCore
import SwiftUI

struct AutomationGuideView: View {
    @Environment(LedgerStore.self) private var store

    @State private var testInput = "TK 055xxxx4211|GD: -65,000VND 14/12/26 12:30|SD: 3,510,000VND|ND: Thanh toan an trua"
    @State private var savedConfirmation = false

    private var previewAlerts: [ParsedBankAlert] {
        BankNotificationParser.parseBatch(testInput)
    }

    var body: some View {
        let mode = store.currencyMode

        List {
            Section {
                Text("Trên iOS, ứng dụng bên thứ ba không thể đọc lén thông báo của app ngân hàng khác. Giải pháp chuẩn của Apple là dùng Phím tắt (Shortcuts) tự động chuyển nội dung tin nhắn hoặc email biến động số dư sang Sổ Tiết Kiệm ngay khi nhận.")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            } header: {
                Text("Cách hoạt động trên iPhone")
            }

            Section {
                stepRow(number: "1.", text: "Mở ứng dụng Phím tắt (Shortcuts) -> tab Tự động hóa -> nhấn dấu cộng")
                stepRow(number: "2.", text: "Chọn Tin nhắn (hoặc Email) chứa từ khóa như VND, SD:, MB hoặc TPBank")
                stepRow(number: "3.", text: "Bật Chạy ngay lập tức (Run Immediately) để không phải bấm xác nhận")
                stepRow(number: "4.", text: "Thêm tác vụ Ghi nhận biến động số dư của Sổ Tiết Kiệm và truyền Nội dung tin nhắn vào")
            } header: {
                Text("Thiết lập trong 1 phút")
            }

            Section {
                TextEditor(text: $testInput)
                    .frame(minHeight: 88)
                    .font(.footnote.monospaced())

                if let alert = previewAlerts.first {
                    LabeledContent("Ngân hàng", value: alert.bankCode)
                    LabeledContent("Loại", value: alert.kind.title)
                    LabeledContent(
                        "Số tiền",
                        value: CurrencyFormatter.format(alert.amountVND, mode: mode, signed: true)
                    )
                    if let balance = alert.balanceAfterVND {
                        LabeledContent("Số dư mới", value: CurrencyFormatter.format(balance, mode: mode))
                    }
                    LabeledContent("Nội dung", value: alert.note)

                    Button("Thử ghi vào sổ ngay") {
                        store.importAlerts(previewAlerts)
                        savedConfirmation = true
                    }
                    .disabled(savedConfirmation)

                    if savedConfirmation {
                        Text("Đã ghi nhận vào mục Tuần này")
                            .font(.caption)
                            .foregroundStyle(Theme.income)
                    }
                } else {
                    Text("Chưa nhận diện được số tiền từ đoạn mẫu này")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            } header: {
                Text("Thử nghiệm bộ đọc thông báo")
            }
        }
        .listStyle(.insetGrouped)
        .navigationTitle("Tự động bắt thông báo")
        .navigationBarTitleDisplayMode(.inline)
    }

    private func stepRow(number: String, text: String) -> some View {
        HStack(alignment: .top, spacing: Theme.space2) {
            Text(number)
                .font(.subheadline.weight(.semibold).monospacedDigit())
                .foregroundStyle(Theme.accent)
            Text(text)
                .font(.subheadline)
                .foregroundStyle(.primary)
        }
    }
}
