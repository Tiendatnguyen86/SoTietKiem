import SoTietKiemCore
import SwiftUI

struct WeekdayStampStrip: View {
    let days: [DailySummary]
    let selectedDay: Date?
    let currencyMode: CurrencyDisplayMode
    let onSelect: (Date) -> Void

    var body: some View {
        HStack(spacing: Theme.space1) {
            ForEach(days) { day in
                let isSelected = selectedDay.map { LedgerCalendar.isSameDay($0, day.date) } ?? false
                let isToday = LedgerCalendar.isSameDay(day.date, Date())

                Button {
                    onSelect(day.date)
                } label: {
                    VStack(spacing: Theme.space1) {
                        Text(day.shortLabel)
                            .font(.caption.weight(isToday ? .semibold : .medium))
                            .foregroundStyle(isSelected ? Theme.accent : .primary)

                        stampMark(for: day, isSelected: isSelected)

                        Text(compactDayDelta(day))
                            .font(.caption2.monospacedDigit())
                            .foregroundStyle(deltaColor(for: day))
                            .lineLimit(1)
                            .minimumScaleFactor(0.75)
                    }
                    .frame(maxWidth: .infinity, minHeight: 60)
                    .padding(.vertical, Theme.space1)
                    .background(
                        RoundedRectangle(cornerRadius: Theme.controlRadius, style: .continuous)
                            .fill(isSelected ? Theme.accent.opacity(0.12) : Theme.surfaceBackground)
                    )
                    .overlay(
                        RoundedRectangle(cornerRadius: Theme.controlRadius, style: .continuous)
                            .strokeBorder(
                                isSelected ? Theme.accent : (isToday ? Theme.separator : Color.clear),
                                lineWidth: isSelected ? 1.5 : 1
                            )
                    )
                }
                .buttonStyle(.plain)
                .accessibilityLabel(accessibilityText(for: day))
            }
        }
        .sensoryFeedback(.selection, trigger: selectedDay)
    }

    @ViewBuilder
    private func stampMark(for day: DailySummary, isSelected: Bool) -> some View {
        if day.transactionCount == 0 {
            Image(systemName: "minus")
                .font(.caption2)
                .foregroundStyle(.tertiary)
                .frame(height: 16)
        } else if day.metDailyGoal {
            Image(systemName: "checkmark.seal.fill")
                .font(.caption)
                .foregroundStyle(Theme.income)
                .frame(height: 16)
        } else if day.netSavingVND >= 0 {
            Image(systemName: "checkmark.circle")
                .font(.caption)
                .foregroundStyle(isSelected ? Theme.accent : Theme.income)
                .frame(height: 16)
        } else {
            Image(systemName: "arrow.down.circle")
                .font(.caption)
                .foregroundStyle(Theme.expense)
                .frame(height: 16)
        }
    }

    private func compactDayDelta(_ day: DailySummary) -> String {
        guard day.transactionCount > 0 else { return "-" }
        return CurrencyFormatter.format(day.netSavingVND, mode: currencyMode, signed: true)
    }

    private func deltaColor(for day: DailySummary) -> Color {
        guard day.transactionCount > 0 else { return .secondary }
        if day.netSavingVND > 0 { return Theme.income }
        if day.netSavingVND < 0 { return Theme.expense }
        return .secondary
    }

    private func accessibilityText(for day: DailySummary) -> String {
        if day.transactionCount == 0 {
            return "\(day.fullLabel), chưa có giao dịch"
        }
        let net = CurrencyFormatter.format(day.netSavingVND, mode: currencyMode, signed: true)
        return "\(day.fullLabel), tiết kiệm ròng \(net), \(day.transactionCount) giao dịch"
    }
}
