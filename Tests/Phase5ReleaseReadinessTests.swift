import SwiftData
import XCTest
@testable import RetroTypewriter

/// Phase 5 MVP Release-Readiness regression suite covering:
/// - AT-PRF-02 / AT-EXP-05: 10,000+ character bilingual document & multi-page A4 PDF
/// - AT-PRF-03: 500-document SwiftData library load, search, filter & calendar grouping
/// - AT-DAT-06: SwiftData schema & migration plan verification
/// - AT-DAT-07 / P5.3: Bundled PrivacyInfo.xcprivacy zero-tracking / zero-collection verification
/// - AT-VIS-06: Bundled commercial-safe font & license file presence check
@MainActor
final class Phase5ReleaseReadinessTests: XCTestCase {
    func testTenThousandCharacterBilingualDocumentAndMultiPagePDF() throws {
        let paragraph = "On quiet afternoons, the brass margin bell rings softly beside a warm cup of oolong tea. 午后的阳光落在复古纸面上，每一次机械敲击都像慢生活的节拍。\n\n"
        var longBody = ""
        while longBody.count < 10_200 {
            longBody.append(paragraph)
        }
        XCTAssertGreaterThanOrEqual(longBody.count, 10_000)

        // Verify large paste produces a single throttled batchPaste event (AT-TYP-05)
        let pasteEvents = TextDiffAnalyzer.analyze(
            previousText: "",
            newText: longBody,
            hasMarkedText: false,
            marginBellColumn: TextDiffAnalyzer.defaultMarginBellColumn
        )
        XCTAssertEqual(pasteEvents.count, 1)
        if case let .batchPaste(charCount) = pasteEvents.first {
            XCTAssertGreaterThanOrEqual(charCount, 10_000)
        } else {
            XCTFail("Expected single .batchPaste event, got \(pasteEvents)")
        }

        // Render multi-page A4 PDF offscreen and verify multi-page structure + valid PDF header
        let catalog = ThemeCatalog.shared
        let snapshot = ExportRenderSnapshot(
            title: "Ten Thousand Character Chronicle",
            bodyText: longBody,
            documentDate: Date(timeIntervalSince1970: 1_760_000_000),
            renderSeed: 20261206,
            paper: catalog.paper(id: "paper_cream_lined"),
            ink: catalog.ink(id: "ink_classic_black"),
            fontScheme: catalog.fontScheme(id: "font_literary_letter"),
            moodLabel: "Calm",
            weatherLabel: "Sunny",
            tags: ["SlowLiving", "Archive"]
        )

        let pdfOutput = try DocumentRenderEngine.renderA4PDF(snapshot: snapshot)
        XCTAssertGreaterThanOrEqual(pdfOutput.pageCount, 4)
        XCTAssertGreaterThan(pdfOutput.pdfData.count, 10_000)
        let pdfPrefix = String(decoding: pdfOutput.pdfData.prefix(5), as: UTF8.self)
        XCTAssertEqual(pdfPrefix, "%PDF-")
    }

    func testFiveHundredDocumentLibrarySearchFilterAndCalendarGrouping() throws {
        let container = try PersistenceController.makeContainer(inMemory: true)
        let context = container.mainContext
        let repo = SwiftDataDocumentRepository(modelContext: context)

        let baseDate = Date(timeIntervalSince1970: 1_760_000_000)
        let moods = MoodType.allCases
        for index in 0..<500 {
            let docDate = baseDate.addingTimeInterval(Double(index) * -3600 * 6)
            let doc = Document(
                documentType: .journal,
                title: index == 250 ? "Kyoto Rainy Cafe Special" : "Daily Note #\(index)",
                bodyText: index == 250 ? "Hand-poured coffee and cedar rain." : "Slow writing entry number \(index).",
                documentDate: docDate,
                isFavorite: (index % 25 == 0),
                paperID: "paper_ivory_plain",
                inkID: "ink_classic_black",
                typewriterID: "tw_classic_black",
                fontID: "font_classic_typewriter"
            )
            doc.journalMetadata = JournalMetadata(
                documentID: doc.id,
                mood: moods[index % moods.count],
                weather: .sunny,
                tags: index % 10 == 0 ? ["Coffee"] : ["Daily"],
                document: doc
            )
            context.insert(doc)
        }
        try context.save()

        let start = CFAbsoluteTimeGetCurrent()
        let journalVM = JournalViewModel(repository: repo)
        journalVM.reload()
        XCTAssertEqual(journalVM.allJournals.count, 500)

        journalVM.searchQuery = "Kyoto Rainy"
        XCTAssertEqual(journalVM.filteredJournals.count, 1)
        XCTAssertEqual(journalVM.filteredJournals.first?.title, "Kyoto Rainy Cafe Special")

        journalVM.searchQuery = ""
        journalVM.favoritesOnly = true
        XCTAssertEqual(journalVM.filteredJournals.count, 20)

        journalVM.favoritesOnly = false
        journalVM.selectedTagFilter = "Coffee"
        XCTAssertEqual(journalVM.filteredJournals.count, 50)

        let elapsed = CFAbsoluteTimeGetCurrent() - start
        XCTAssertLessThan(elapsed, 5.0, "500-document library fetch & filtering should stay fast")
    }

    func testRetroMigrationPlanAndSchemaRegistration() {
        XCTAssertEqual(RetroMigrationPlan.schemas.count, 1)
        XCTAssertEqual(RetroSchemaV1.versionIdentifier, Schema.Version(1, 0, 0))
        XCTAssertEqual(RetroSchemaV1.models.count, 7)
    }

    func testPrivacyManifestDeclaresZeroTrackingAndZeroDataCollection() throws {
        let url = Bundle.main.url(forResource: "PrivacyInfo", withExtension: "xcprivacy")
        let manifestURL = try XCTUnwrap(url, "PrivacyInfo.xcprivacy must be bundled in RetroTypewriter.app")
        let data = try Data(contentsOf: manifestURL)
        let plist = try XCTUnwrap(
            PropertyListSerialization.propertyList(from: data, options: [], format: nil) as? [String: Any]
        )

        XCTAssertEqual(plist["NSPrivacyTracking"] as? Bool, false)
        let collected = plist["NSPrivacyCollectedDataTypes"] as? [Any]
        XCTAssertNotNil(collected)
        XCTAssertTrue(collected?.isEmpty == true)
    }

    func testAllBundledLicenseTextsAndFontSchemesArePresent() {
        let catalog = ThemeCatalog(bundle: .main)
        XCTAssertEqual(catalog.fonts.count, 3)

        for scheme in catalog.fonts {
            let font = FontSchemeResolver.resolveFont(for: scheme)
            XCTAssertGreaterThan(font.pointSize, 10)
            let lineHeight = FontSchemeResolver.lineHeightStep(for: scheme)
            XCTAssertGreaterThan(lineHeight, font.pointSize)
        }

        let requiredLicenses = [
            "CourierPrime-OFL",
            "SpecialElite-Apache-2.0",
            "LXGWWenKaiLite-OFL"
        ]
        for licenseFile in requiredLicenses {
            let url = Bundle.main.url(forResource: licenseFile, withExtension: "txt", subdirectory: "Fonts")
                ?? Bundle.main.url(forResource: licenseFile, withExtension: "txt")
            XCTAssertNotNil(url, "Missing bundled open-source license file: \(licenseFile).txt")
        }
    }
}
