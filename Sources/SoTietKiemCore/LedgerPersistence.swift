import Foundation

public final class LedgerPersistence: @unchecked Sendable {
    public static let `default` = LedgerPersistence(fileURL: LedgerPersistence.defaultFileURL())

    public let fileURL: URL
    private let lock = NSLock()

    public init(fileURL: URL) {
        self.fileURL = fileURL
    }

    public static func defaultFileURL() -> URL {
        let base = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first
            ?? FileManager.default.temporaryDirectory
        return base
            .appendingPathComponent("SoTietKiem", isDirectory: true)
            .appendingPathComponent("ledger.json")
    }

    public func load() -> LedgerSnapshot {
        lock.lock()
        defer { lock.unlock() }

        guard FileManager.default.fileExists(atPath: fileURL.path) else {
            let initial = SampleData.makeSnapshot()
            try? writeUnlocked(initial)
            return initial
        }

        do {
            let data = try Data(contentsOf: fileURL)
            let decoder = JSONDecoder()
            decoder.dateDecodingStrategy = .iso8601
            return try decoder.decode(LedgerSnapshot.self, from: data)
        } catch {
            return LedgerSnapshot()
        }
    }

    public func save(_ snapshot: LedgerSnapshot) throws {
        lock.lock()
        defer { lock.unlock() }
        try writeUnlocked(snapshot)
    }

    @discardableResult
    public func appendParsedAlert(_ alert: ParsedBankAlert) throws -> (transaction: LedgerTransaction, matchedAccount: BankAccount?) {
        lock.lock()
        defer { lock.unlock() }

        var snapshot: LedgerSnapshot
        if FileManager.default.fileExists(atPath: fileURL.path),
           let data = try? Data(contentsOf: fileURL),
           let decoded = try? makeDecoder().decode(LedgerSnapshot.self, from: data) {
            snapshot = decoded
        } else {
            snapshot = SampleData.makeSnapshot()
        }

        var matchedIndex: Int?
        if let hint = alert.accountHint {
            matchedIndex = snapshot.accounts.firstIndex { account in
                account.lastDigits == hint || account.accountNumber.filter(\.isNumber).hasSuffix(hint)
            }
        }
        if matchedIndex == nil {
            matchedIndex = snapshot.accounts.firstIndex {
                $0.bankCode.caseInsensitiveCompare(alert.bankCode) == .orderedSame
            }
        }

        var matchedAccount: BankAccount?
        if let index = matchedIndex {
            if let explicitBalance = alert.balanceAfterVND {
                snapshot.accounts[index].currentBalanceVND = explicitBalance
            } else {
                let delta = alert.kind == .income ? alert.amountVND : -alert.amountVND
                snapshot.accounts[index].currentBalanceVND += delta
            }
            matchedAccount = snapshot.accounts[index]
        }

        let transaction = LedgerTransaction(
            accountID: matchedAccount?.id,
            bankLabel: matchedAccount?.bankCode ?? alert.bankCode,
            kind: alert.kind,
            amountVND: alert.amountVND,
            date: alert.date,
            note: alert.note,
            source: .bankNotification,
            rawNotification: alert.rawText,
            balanceAfterVND: alert.balanceAfterVND
        )

        snapshot.transactions.insert(transaction, at: 0)
        try writeUnlocked(snapshot)
        return (transaction, matchedAccount)
    }

    private func makeDecoder() -> JSONDecoder {
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        return decoder
    }

    private func writeUnlocked(_ snapshot: LedgerSnapshot) throws {
        let directory = fileURL.deletingLastPathComponent()
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)

        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        encoder.dateEncodingStrategy = .iso8601
        let data = try encoder.encode(snapshot)
        try data.write(to: fileURL, options: [.atomic])
    }
}
