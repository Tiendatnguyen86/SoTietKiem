import SoTietKiemCore
import SwiftUI
#if canImport(UIKit)
import UIKit
#endif

struct SettingsView: View {
    @Environment(LedgerStore.self) private var store

    @State private var dailyGoalText = ""
    @State private var weeklyGoalText = ""
    @State private var showingResetConfirm = false
    @State private var showingWipeConfirm = false
    @State private var copiedNotice = false

    var body: some View {
        let mode = store.currencyMode

        NavigationStack {
            List {
                Section {
                    HStack {
                        Text("Mục tiêu mỗi ngày")
                        Spacer()
                        TextField("100k", text: $dailyGoalText)
                            .keyboardType(.decimalPad)
                            .multilineTextAlignment(.trailing)
                            .font(.body.monospacedDigit())
                            .frame(width: 120)
                            .onSubmit { applyGoals() }
                    }

                    HStack {
                        Text("Mục tiêu mỗi tuần")
                        Spacer()
                        TextField("700k", text: $weeklyGoalText)
                            .keyboardType(.decimalPad)
                            .multilineTextAlignment(.trailing)
                            .font(.body.monospacedDigit())
                            .frame(width: 120)
                            .onSubmit { applyGoals() }
                    }

                    Button("Lưu mục tiêu tiết kiệm") {
                        applyGoals()
                    }
                } header: {
                    Text("Mục tiêu tiết kiệm")
                } footer: {
                    Text("Nhập số ngắn gọn như 100 hoặc 100k cho 100.000 ₫")
                }

                Section {
                    Picker(
                        "Cách hiển thị số tiền",
                        selection: Binding(
                            get: { store.snapshot.settings.currencyMode },
                            set: { newValue in
                                store.updateSettings { $0.currencyMode = newValue }
                            }
                        )
                    ) {
                        ForEach(CurrencyDisplayMode.allCases, id: \.self) { displayMode in
                            Text(displayMode.title).tag(displayMode)
                        }
                    }

                    Toggle(
                        "Báo khi tự động ghi nhận biến động",
                        isOn: Binding(
                            get: { store.snapshot.settings.notifyOnAutoCapture },
                            set: { enabled in
                                store.updateSettings { $0.notifyOnAutoCapture = enabled }
                                if enabled {
                                    store.requestNotificationPermission()
                                }
                            }
                        )
                    )
                } header: {
                    Text("Hiển thị và thông báo")
                }

                Section {
                    NavigationLink {
                        AutomationGuideView()
                    } label: {
                        Label("Hướng dẫn bắt thông báo ngân hàng", systemImage: "bolt.badge.clock")
                    }
                } header: {
                    Text("Tự động hóa iOS")
                }

                Section {
                    Button {
                        copyWeeklySummary()
                    } label: {
                        Label(
                            copiedNotice ? "Đã sao chép bảng tổng hợp tuần" : "Sao chép bảng tổng hợp tuần",
                            systemImage: "doc.on.doc"
                        )
                    }

                    ShareLink(
                        item: store.exportJSONString(),
                        subject: Text("Sao lưu Sổ Tiết Kiệm"),
                        message: Text("Dữ liệu JSON từ Sổ Tiết Kiệm")
                    ) {
                        Label("Xuất dữ liệu sao lưu JSON", systemImage: "square.and.arrow.up")
                    }

                    if store.snapshot.settings.usingSampleData {
                        Button("Xóa dữ liệu mẫu để dùng thật", role: .destructive) {
                            showingWipeConfirm = true
                        }
                    } else {
                        Button("Nạp lại dữ liệu mẫu minh họa") {
                            showingResetConfirm = true
                        }
                        Button("Xóa toàn bộ dữ liệu", role: .destructive) {
                            showingWipeConfirm = true
                        }
                    }
                } header: {
                    Text("Dữ liệu và sao lưu")
                } footer: {
                    Text("Dữ liệu lưu cục bộ trên máy. Hiện tại có \(store.snapshot.transactions.count) giao dịch và \(store.snapshot.debts.count) khoản nợ (\(CurrencyFormatter.format(store.totalBankBalanceVND, mode: mode))).")
                }
            }
            .listStyle(.insetGrouped)
            .navigationTitle("Cài đặt")
            .onAppear {
                dailyGoalText = CurrencyFormatter.format(store.snapshot.settings.dailyTargetVND, mode: .compactK)
                weeklyGoalText = CurrencyFormatter.format(store.snapshot.settings.weeklyTargetVND, mode: .compactK)
            }
            .confirmationDialog(
                "Nạp lại dữ liệu mẫu?",
                isPresented: $showingResetConfirm,
                titleVisibility: .visible
            ) {
                Button("Nạp dữ liệu mẫu", role: .destructive) {
                    store.loadSampleData()
                }
                Button("Hủy", role: .cancel) {}
            } message: {
                Text("Dữ liệu hiện tại sẽ được thay thế bằng bộ dữ liệu minh họa")
            }
            .confirmationDialog(
                "Xóa toàn bộ dữ liệu?",
                isPresented: $showingWipeConfirm,
                titleVisibility: .visible
            ) {
                Button("Xóa sạch dữ liệu", role: .destructive) {
                    store.clearAllData()
                }
                Button("Hủy", role: .cancel) {}
            } message: {
                Text("Thao tác này không thể hoàn tác nếu bạn chưa xuất JSON sao lưu")
            }
        }
    }

    private func applyGoals() {
        let daily = CurrencyFormatter.parseUserInput(dailyGoalText, defaultThousands: true)
        let weekly = CurrencyFormatter.parseUserInput(weeklyGoalText, defaultThousands: true)
        store.updateSettings { settings in
            if let daily { settings.dailyTargetVND = daily }
            if let weekly { settings.weeklyTargetVND = weekly }
        }
        dailyGoalText = CurrencyFormatter.format(store.snapshot.settings.dailyTargetVND, mode: .compactK)
        weeklyGoalText = CurrencyFormatter.format(store.snapshot.settings.weeklyTargetVND, mode: .compactK)
    }

    private func copyWeeklySummary() {
        let report = LedgerCalculator.weeklyPlainTextReport(
            snapshot: store.snapshot,
            weekContaining: store.selectedWeekAnchor
        )
        #if canImport(UIKit)
        UIPasteboard.general.string = report
        #endif
        copiedNotice = true
    }
}
