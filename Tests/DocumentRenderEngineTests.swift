import XCTest
@testable import RetroTypewriter

final class DocumentRenderEngineTests: XCTestCase {
    func testOffscreenPNGExportSupportsMixedBilingualTextDeterministically() throws {
        let catalog = ThemeCatalog.shared
        let snapshot = ExportRenderSnapshot(
            title: "Autumn Desk 秋日书桌",
            bodyText: "Slow living begins with a quiet page.\n慢生活从一张安静的纸开始。\n" + String(repeating: "A quiet afternoon in November. 十一月的安静午后。\n", count: 8),
            documentDate: Date(timeIntervalSince1970: 1_764_600_000),
            renderSeed: 0x0011_2233_4455_6677,
            paper: catalog.paper(id: "paper_cream_lined"),
            ink: catalog.ink(id: "ink_classic_black"),
            fontScheme: catalog.fontScheme(id: "font_classic_typewriter")
        )

        let first = try DocumentRenderEngine.renderOriginalRatioPNG(snapshot: snapshot, exportScale: 2.0)
        let second = try DocumentRenderEngine.renderOriginalRatioPNG(snapshot: snapshot, exportScale: 2.0)

        XCTAssertGreaterThan(first.pngData.count, 10_000)
        XCTAssertGreaterThanOrEqual(first.pixelSize.width, 800)
        XCTAssertGreaterThanOrEqual(first.pixelSize.height, 1_100)
        XCTAssertEqual(first.pixelSize, second.pixelSize)
        XCTAssertEqual(first.pngData.count, second.pngData.count)
    }

    func testMultiPageA4PDFExportPreservesLongBilingualText() throws {
        let catalog = ThemeCatalog.shared
        let longText = String(repeating: "Quiet rain against the glass. 窗外细雨绵绵，记下慢生活的一页。\n", count: 80)
        let snapshot = ExportRenderSnapshot(
            title: "Long Journal Entry",
            bodyText: longText,
            documentDate: Date(timeIntervalSince1970: 1_764_600_000),
            renderSeed: 0x1234_5678_9ABC_DEF0,
            paper: catalog.paper(id: "paper_ivory_plain"),
            ink: catalog.ink(id: "ink_sepia_brown"),
            fontScheme: catalog.fontScheme(id: "font_classic_typewriter"),
            moodLabel: "Calm",
            weatherLabel: "Rainy",
            tags: ["SlowLiving", "Rain"]
        )

        let pdfOutput = try DocumentRenderEngine.renderA4PDF(snapshot: snapshot)
        XCTAssertGreaterThanOrEqual(pdfOutput.pageCount, 2, "Long text should cleanly paginate across multiple A4 pages.")
        XCTAssertGreaterThan(pdfOutput.pdfData.count, 5_000)
        let header = String(data: pdfOutput.pdfData.prefix(5), encoding: .ascii)
        XCTAssertEqual(header, "%PDF-")
    }
}
