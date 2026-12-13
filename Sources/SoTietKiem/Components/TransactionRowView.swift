import SoTietKiemCore
import SwiftUI

struct TransactionRowView: View {
    let entry: LedgerTransaction
    let currencyMode: CurrencyDisplayMode

    var body: some View {
        HStack(alignment: .center, spacing: Theme.space3) {
            Image(systemName: entry.kind == .income ? "arrow.down.left" : "arrow.up.right")
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(entry.kind == .income ? Theme.income : Theme.expense)
                .frame(width: 20, alignment: .center)

            VStack(alignment: .leading, spacing: 2) {
                Text(entry.note)
                    .font(.body)
                    .foregroundStyle(.primary)
                    .lineLimit(1)

                HStack(spacing: Theme.space2) {
                    Text(entry.bankLabel)
                        .font(.caption.weight(.medium))
                        .foregroundStyle(.secondary)

                    Text(LedgerCalendar.dayMonthLabel(for: entry.date))
                        .font(.caption.monospacedDigit())
                        .foregroundStyle(.secondary)

                    if entry.source == .bankNotification {
                        Text("Tự động")
                            .font(.caption)
                            .foregroundStyle(Theme.accent)
                    }
                }
            }

            Spacer(minLength: Theme.space2)

            VStack(alignment: .trailing, spacing: 2) {
                Text(CurrencyFormatter.format(entry.signedAmountVND, mode: currencyMode, signed: true))
                    .font(.body.weight(.medium).monospacedDigit())
                    .foregroundStyle(entry.kind == .income ? Theme.income : Theme.expense)

                if let balanceAfter = entry.balanceAfterVND {
                    Text("Dư \(CurrencyFormatter.format(balanceAfter, mode: currencyMode))")
                        .font(.caption2.monospacedDigit())
                        .foregroundStyle(.secondary)
                }
            }
        }
        .padding(.vertical, Theme.space1)
    }
}
