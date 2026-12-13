import XCTest
@testable import SoTietKiemCore

final class BankNotificationParserTests: XCTestCase {
    func testParseMBBankDebitNotification() {
        let sms = "TK 055xxxx4211|GD: -125,000VND 14/12/26 12:30|SD: 3,450,000VND|ND: Thanh toan com trua"
        let parsed = BankNotificationParser.parse(sms)

        XCTAssertNotNil(parsed)
        XCTAssertEqual(parsed?.bankCode, "MB")
        XCTAssertEqual(parsed?.accountHint, "4211")
        XCTAssertEqual(parsed?.kind, .expense)
        XCTAssertEqual(parsed?.amountVND, 125_000)
        XCTAssertEqual(parsed?.balanceAfterVND, 3_450_000)
        XCTAssertEqual(parsed?.note, "Thanh toan com trua")
    }

    func testParseTPBankCreditNotification() {
        let sms = "(TPBank): TK xxxx085 PS:+350.000VND 14/12/2026 09:15 SD: 2.365.000VND ND: Tiet kiem tuan"
        let parsed = BankNotificationParser.parse(sms)

        XCTAssertNotNil(parsed)
        XCTAssertEqual(parsed?.bankCode, "TP")
        XCTAssertEqual(parsed?.accountHint, "085")
        XCTAssertEqual(parsed?.kind, .income)
        XCTAssertEqual(parsed?.amountVND, 350_000)
        XCTAssertEqual(parsed?.balanceAfterVND, 2_365_000)
        XCTAssertEqual(parsed?.note, "Tiet kiem tuan")
    }

    func testParseVietcombankAndTechcombank() {
        let vcb = "SD TK 0011001234567 -200,000VND luc 14/12/2026 19:00 SD 5,100,000VND Ref: Mua sach"
        let parsedVCB = BankNotificationParser.parse(vcb)
        XCTAssertEqual(parsedVCB?.bankCode, "VCB")
        XCTAssertEqual(parsedVCB?.kind, .expense)
        XCTAssertEqual(parsedVCB?.amountVND, 200_000)
        XCTAssertEqual(parsedVCB?.balanceAfterVND, 5_100_000)

        let tcb = "Techcombank TK 1903xxxx8899 So tien GD: +1.200.000 VND So du: 8.400.000 VND Noi dung: Luong thang 12"
        let parsedTCB = BankNotificationParser.parse(tcb)
        XCTAssertEqual(parsedTCB?.bankCode, "TCB")
        XCTAssertEqual(parsedTCB?.accountHint, "8899")
        XCTAssertEqual(parsedTCB?.kind, .income)
        XCTAssertEqual(parsedTCB?.amountVND, 1_200_000)
        XCTAssertEqual(parsedTCB?.balanceAfterVND, 8_400_000)
    }

    func testParseVietnameseShorthandAndBatch() {
        let batch = """
        MB -50k ăn trưa
        TP +1.5tr chuyển khoản tiết kiệm
        """
        let alerts = BankNotificationParser.parseBatch(batch)
        XCTAssertEqual(alerts.count, 2)
        XCTAssertEqual(alerts[0].bankCode, "MB")
        XCTAssertEqual(alerts[0].kind, .expense)
        XCTAssertEqual(alerts[0].amountVND, 50_000)
        XCTAssertEqual(alerts[1].bankCode, "TP")
        XCTAssertEqual(alerts[1].kind, .income)
        XCTAssertEqual(alerts[1].amountVND, 1_500_000)
    }

    func testIgnoresNonFinancialMessage() {
        let otp = "Ma OTP cua quy khach la 482910. Khong chia se cho bat ky ai."
        XCTAssertNil(BankNotificationParser.parse(otp))
    }
}
