import Charts
import SoTietKiemCore
import SwiftUI

struct WeeklyCashflowChart: View {
    let days: [DailySummary]
    let selectedDay: Date?
    let currencyMode: CurrencyDisplayMode
    let onSelectDay: (Date) -> Void

    private struct ChartPoint: Identifiable {
        let id: String
        let date: Date
        let dayLabel: String
        let series: String
        let amountVND: Int64
    }

    private var points: [ChartPoint] {
        days.flatMap { day in
            [
                ChartPoint(
                    id: "\(day.shortLabel)-in",
                    date: day.date,
                    dayLabel: day.shortLabel,
                    series: "Tiền vào",
                    amountVND: day.incomeVND
                ),
                ChartPoint(
                    id: "\(day.shortLabel)-out",
                    date: day.date,
                    dayLabel: day.shortLabel,
                    series: "Tiền ra",
                    amountVND: day.expenseVND
                ),
            ]
        }
    }

    private var hasAnyData: Bool {
        days.contains { $0.incomeVND > 0 || $0.expenseVND > 0 }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: Theme.space3) {
            HStack(alignment: .firstTextBaseline) {
                Text("Biểu đồ thu chi trong tuần")
                    .font(.headline)
                    .foregroundStyle(.primary)

                Spacer()

                HStack(spacing: Theme.space3) {
                    legendLabel(title: "Vào", color: Theme.income)
                    legendLabel(title: "Ra", color: Theme.expense)
                }
            }

            if hasAnyData {
                Chart(points) { point in
                    BarMark(
                        x: .value("Ngày", point.dayLabel),
                        y: .value("Số tiền", point.amountVND)
                    )
                    .foregroundStyle(by: .value("Loại", point.series))
                    .position(by: .value("Loại", point.series))
                    .cornerRadius(4)
                    .opacity(barOpacity(for: point.date))
                }
                .chartForegroundStyleScale([
                    "Tiền vào": Theme.income,
                    "Tiền ra": Theme.expense,
                ])
                .chartLegend(.hidden)
                .chartYAxis {
                    AxisMarks(position: .leading, values: .automatic(desiredCount: 4)) { value in
                        AxisGridLine(stroke: StrokeStyle(lineWidth: 0.5, dash: [3, 3]))
                            .foregroundStyle(Theme.separator)
                        AxisValueLabel {
                            if let amount = value.as(Int64.self) {
                                Text(CurrencyFormatter.format(amount, mode: currencyMode))
                                    .font(.caption2.monospacedDigit())
                                    .foregroundStyle(.secondary)
                            }
                        }
                    }
                }
                .chartXAxis {
                    AxisMarks { value in
                        AxisValueLabel {
                            if let label = value.as(String.self) {
                                Text(label)
                                    .font(.caption2.weight(.medium))
                                    .foregroundStyle(.secondary)
                            }
                        }
                    }
                }
                .chartOverlay { proxy in
                    GeometryReader { geometry in
                        Rectangle()
                            .fill(Color.clear)
                            .contentShape(Rectangle())
                            .onTapGesture { location in
                                guard let plotFrame = proxy.plotFrame else { return }
                                let origin = geometry[plotFrame].origin
                                let relativeX = location.x - origin.x
                                if let dayLabel: String = proxy.value(atX: relativeX),
                                   let tappedDay = days.first(where: { $0.shortLabel == dayLabel }) {
                                    onSelectDay(tappedDay.date)
                                }
                            }
                    }
                }
                .frame(height: 184)
            } else {
                Text("Chưa có phát sinh tiền vào hoặc tiền ra trong tuần này")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .frame(maxWidth: .infinity, minHeight: 120, alignment: .center)
            }
        }
        .padding(Theme.space4)
        .background(
            RoundedRectangle(cornerRadius: Theme.cardRadius, style: .continuous)
                .fill(Theme.surfaceBackground)
        )
    }

    private func barOpacity(for date: Date) -> Double {
        guard let selectedDay else { return 1.0 }
        return LedgerCalendar.isSameDay(selectedDay, date) ? 1.0 : 0.35
    }

    private func legendLabel(title: String, color: Color) -> some View {
        HStack(spacing: Theme.space1) {
            RoundedRectangle(cornerRadius: 2, style: .continuous)
                .fill(color)
                .frame(width: 8, height: 8)
            Text(title)
                .font(.caption)
                .foregroundStyle(.secondary)
        }
    }
}
