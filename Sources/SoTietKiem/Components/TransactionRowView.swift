import SoTietKiemCore
import SwiftUI

struct TransactionRowView: View {
    let transaction: Transaction
    let currencyMode: CurrencyDisplayMode

    var body: some View {
        HStack(alignment: .center, spacing: Theme.space3) {
            Image(systemName: transaction.kind == .income ? "arrow.down.left" : "arrow.up.right")
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(transaction.kind == .income ? Theme.income : Theme.expense)
                .frame(width: 20, alignment: .center)

            VStack(alignment: .leading, spacing: 2) {
                Text(transaction.note)
                    .font(.body)
                    .foregroundStyle(.primary)
                    .lineLimit(1)

                HStack(spacing: Theme.space2) {
                    Text(transaction.bankLabel)
                        .font(.caption.weight(.medium))
                        .foregroundStyle(.secondary)

                    Text(LedgerCalendar.dayMonthLabel(for: transaction.date))
                        .font(.caption.monospacedDigit())
                        .foregroundStyle(.secondary)

                    if transaction.source == .bankNotification {
                        Text("Tự động")
                            .font(.caption)
                            .foregroundStyle(Theme.accent)
                    }
                }
            }

            Spacer(minLength: Theme.space2)

            VStack(alignment: .trailing, spacing: 2) {
                Text(CurrencyFormatter.format(transaction.signedAmountVND, mode: currencyMode, signed: true))
                    .font(.body.weight(.medium).monospacedDigit())
                    .foregroundStyle(transaction.kind == .income ? Theme.income : Theme.expense)

                if let balanceAfter = transaction.balanceAfterVND {
                    Text("Dư \(CurrencyFormatter.format(balanceAfter, mode: currencyMode))")
                        .font(.caption2.monospacedDigit())
                        .foregroundStyle(.secondary)
                }
            }
        }
        .padding(.vertical, Theme.space1)
    }
}
