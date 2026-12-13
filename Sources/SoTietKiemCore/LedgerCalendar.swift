import Foundation

public enum LedgerCalendar {
    public static var vietnamese: Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.locale = Locale(identifier: "vi_VN")
        calendar.firstWeekday = 2
        calendar.minimumDaysInFirstWeek = 4
        return calendar
    }

    public static func startOfDay(for date: Date) -> Date {
        vietnamese.startOfDay(for: date)
    }

    public static func startOfWeek(for date: Date) -> Date {
        let calendar = vietnamese
        let components = calendar.dateComponents([.yearForWeekOfYear, .weekOfYear], from: date)
        return calendar.date(from: components) ?? calendar.startOfDay(for: date)
    }

    public static func daysOfWeek(containing date: Date) -> [Date] {
        let calendar = vietnamese
        let start = startOfWeek(for: date)
        return (0..<7).compactMap { offset in
            calendar.date(byAdding: .day, value: offset, to: start)
        }
    }

    public static func previousWeek(from date: Date) -> Date {
        vietnamese.date(byAdding: .day, value: -7, to: startOfWeek(for: date)) ?? date
    }

    public static func nextWeek(from date: Date) -> Date {
        vietnamese.date(byAdding: .day, value: 7, to: startOfWeek(for: date)) ?? date
    }

    public static func isSameDay(_ lhs: Date, _ rhs: Date) -> Bool {
        vietnamese.isDate(lhs, inSameDayAs: rhs)
    }

    public static func isSameWeek(_ lhs: Date, _ rhs: Date) -> Bool {
        vietnamese.isDate(startOfWeek(for: lhs), inSameDayAs: startOfWeek(for: rhs))
    }

    public static func weekdayShortLabel(for date: Date) -> String {
        switch vietnamese.component(.weekday, from: date) {
        case 2: return "T2"
        case 3: return "T3"
        case 4: return "T4"
        case 5: return "T5"
        case 6: return "T6"
        case 7: return "T7"
        default: return "CN"
        }
    }

    public static func weekdayFullLabel(for date: Date) -> String {
        switch vietnamese.component(.weekday, from: date) {
        case 2: return "Thứ 2"
        case 3: return "Thứ 3"
        case 4: return "Thứ 4"
        case 5: return "Thứ 5"
        case 6: return "Thứ 6"
        case 7: return "Thứ 7"
        default: return "Chủ Nhật"
        }
    }

    public static func weekRangeTitle(for date: Date) -> String {
        let calendar = vietnamese
        let start = startOfWeek(for: date)
        let end = calendar.date(byAdding: .day, value: 6, to: start) ?? start

        let startDay = calendar.component(.day, from: start)
        let endDay = calendar.component(.day, from: end)
        let startMonth = calendar.component(.month, from: start)
        let endMonth = calendar.component(.month, from: end)

        if startMonth == endMonth {
            return "\(startDay) - \(endDay) Th\(endMonth)"
        }
        return "\(startDay) Th\(startMonth) - \(endDay) Th\(endMonth)"
    }

    public static func dayMonthLabel(for date: Date) -> String {
        let calendar = vietnamese
        let day = calendar.component(.day, from: date)
        let month = calendar.component(.month, from: date)
        return String(format: "%02d/%02d", day, month)
    }

    public static func timeLabel(for date: Date) -> String {
        let calendar = vietnamese
        let hour = calendar.component(.hour, from: date)
        let minute = calendar.component(.minute, from: date)
        return String(format: "%02d:%02d", hour, minute)
    }
}
