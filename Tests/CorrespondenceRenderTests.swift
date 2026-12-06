import UIKit
import XCTest
@testable import RetroTypewriter

final class CorrespondenceRenderTests: XCTestCase {
    private func makeSampleFrontImage() -> UIImage {
        let renderer = UIGraphicsImageRenderer(size: CGSize(width: 900, height: 600))
        return renderer.image { ctx in
            UIColor(hex: "#879783").setFill()
            ctx.fill(CGRect(x: 0, y: 0, width: 900, height: 600))
            UIColor(hex: "#FFF9EE").setFill()
            ctx.fill(CGRect(x: 120, y: 120, width: 220, height: 220))
        }
    }

    func testSocial4x5AndLetterExportsProduceExpectedDimensionsAndPDF() throws {
        let catalog = ThemeCatalog.shared
        let letterSnapshot = LetterExportSnapshot(
            title: "A Quiet Letter 给远方的你",
            bodyText: String(repeating: "Thinking of you over a warm cup of oolong tea. 泡了一壶乌龙茶，想起去年的秋天。\n", count: 24),
            documentDate: Date(timeIntervalSince1970: 1_765_000_000),
            renderSeed: 0x00AB_CDEF_1122_3344,
            recipient: "Dear Friend,",
            sender: "Retro Writer",
            signature: "Warmly,",
            paper: catalog.paper(id: "paper_airmail_vintage"),
            ink: catalog.ink(id: "ink_vintage_blue"),
            fontScheme: catalog.fontScheme(id: "font_classic_typewriter")
        )

        let social = try CorrespondenceRenderEngine.renderLetterImage(
            snapshot: letterSnapshot,
            aspectRatio: .portrait4x5,
            encoding: .jpeg
        )
        XCTAssertEqual(social.pixelSize, CGSize(width: 1200, height: 1500))
        XCTAssertGreaterThan(social.data.count, 10_000)

        let pdf = try CorrespondenceRenderEngine.renderLetterA4PDF(snapshot: letterSnapshot)
        XCTAssertGreaterThanOrEqual(pdf.pageCount, 1)
        XCTAssertEqual(String(data: pdf.pdfData.prefix(5), encoding: .ascii), "%PDF-")
    }

    func testPostcardFrontBackCombinedAndDualPagePDFAndVintageFilters() throws {
        let catalog = ThemeCatalog.shared
        let rawImage = makeSampleFrontImage()

        // Verify all CoreImage vintage filters execute cleanly.
        for filter in VintagePhotoFilterKind.allCases {
            let processed = VintagePhotoFilter.apply(filter, to: rawImage)
            XCTAssertGreaterThan(processed.size.width, 0)
            XCTAssertGreaterThan(processed.size.height, 0)
        }

        let snapshot = PostcardExportSnapshot(
            title: "Kyoto Morning 京都清晨",
            bodyText: "Walking slowly along the Philosopher's Path.\n沿着哲学之道慢慢走过。",
            documentDate: Date(timeIntervalSince1970: 1_765_000_000),
            renderSeed: 0x5544_3322_1100_9988,
            locationText: "Kyoto, Japan",
            recipient: "Alex",
            addressText: "42 Slow Living Ave\nPortland, OR",
            frontImage: rawImage,
            filterID: VintagePhotoFilterKind.warmFilm.rawValue,
            template: catalog.postcardTemplate(id: "pc_botanical"),
            paper: catalog.paper(id: "paper_cotton_letter"),
            ink: catalog.ink(id: "ink_sepia_brown"),
            fontScheme: catalog.fontScheme(id: "font_classic_typewriter"),
            stamp: catalog.stamp(id: "stamp_botanical_fern"),
            postmark: catalog.postmark(id: "postmark_circle_waves")
        )

        let front = try CorrespondenceRenderEngine.renderPostcardFront(snapshot: snapshot, scale: 2.0, encoding: .png)
        XCTAssertEqual(front.pixelSize, CGSize(width: 1200, height: 800))
        XCTAssertGreaterThan(front.data.count, 5_000)

        let back = try CorrespondenceRenderEngine.renderPostcardBack(snapshot: snapshot, scale: 2.0, encoding: .png)
        XCTAssertEqual(back.pixelSize, CGSize(width: 1200, height: 800))
        XCTAssertGreaterThan(back.data.count, 5_000)

        let combined = try CorrespondenceRenderEngine.renderPostcardCombined(snapshot: snapshot, encoding: .png)
        XCTAssertEqual(combined.pixelSize, CGSize(width: 1800, height: 2560))

        let dualPDF = try CorrespondenceRenderEngine.renderPostcardDualPagePDF(snapshot: snapshot)
        XCTAssertEqual(dualPDF.pageCount, 2)
        XCTAssertEqual(String(data: dualPDF.pdfData.prefix(5), encoding: .ascii), "%PDF-")
    }
}
