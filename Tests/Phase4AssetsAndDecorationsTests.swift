import XCTest
@testable import RetroTypewriter

@MainActor
final class Phase4AssetsAndDecorationsTests: XCTestCase {
    func testFullMVPAssetCatalogCountsAndAcousticSignatures() {
        let catalog = ThemeCatalog(bundle: .main)

        XCTAssertEqual(catalog.typewriters.filter(\.isFree).count, 3)
        XCTAssertGreaterThanOrEqual(catalog.typewriters.count, 3)
        XCTAssertEqual(catalog.papers.filter(\.isFree).count, 6)
        XCTAssertGreaterThanOrEqual(catalog.papers.count, 6)
        XCTAssertEqual(catalog.inks.count, 5)
        XCTAssertEqual(catalog.fonts.count, 3)
        XCTAssertEqual(catalog.envelopes.count, 4)
        XCTAssertEqual(catalog.waxSeals.count, 3)
        XCTAssertEqual(catalog.stamps.count, 6)
        XCTAssertEqual(catalog.postmarks.count, 3)
        XCTAssertEqual(catalog.stickers.count, 12)
        XCTAssertEqual(catalog.letterTemplates.count, 8)
        XCTAssertEqual(catalog.postcardTemplates.count, 5)

        // Verify all typewriters have distinct pitch shifts for differentiated acoustics
        let pitches = Set(catalog.typewriters.map(\.pitchShiftCents))
        XCTAssertEqual(pitches.count, catalog.typewriters.count)

        // Verify all 12 sticker artwork kinds are represented
        let artworkKinds = Set(catalog.stickers.map(\.artwork))
        XCTAssertEqual(artworkKinds.count, StickerArtworkKind.allCases.count)
    }

    func testSwitchingAllTypewritersAndFontsPreservesBodyTextAndRenderSeed() throws {
        let container = try PersistenceController.makeContainer(inMemory: true)
        let repo = SwiftDataDocumentRepository(modelContext: container.mainContext)
        let engine = TypewriterEngine(themeCatalog: .shared)
        let doc = try repo.createDocument(
            type: .journal,
            paperID: "paper_ivory_plain",
            inkID: "ink_classic_black",
            typewriterID: "tw_classic_black",
            fontID: "font_classic_typewriter"
        )
        let originalSeed = doc.renderSeed

        let vm = TypewriterEditorViewModel(repository: repo, engine: engine, document: doc)
        let sampleText = "Afternoon tea beside the window. 午后茶香伴随键盘声。"
        vm.onTitleChanged("Autumn Desk")
        vm.onBodyTextChanged(sampleText)

        for tw in vm.availableTypewriters {
            vm.selectTypewriter(tw)
            XCTAssertEqual(vm.bodyText, sampleText)
            XCTAssertEqual(vm.currentDocument.renderSeed, originalSeed)
            XCTAssertEqual(vm.currentDocument.typewriterID, tw.id)
            XCTAssertEqual(engine.soundEngine.pitchShiftCents, Float(tw.pitchShiftCents), accuracy: 0.01)
            // Exercise every polyphonic player node in the pool (>8 rapid cues) without crashing
            for _ in 0..<4 {
                engine.soundEngine.play(.keyStrike, volumeScale: 0.5)
            }
        }

        for font in vm.availableFonts {
            vm.selectFont(font)
            XCTAssertEqual(vm.bodyText, sampleText)
            XCTAssertEqual(vm.currentDocument.renderSeed, originalSeed)
            XCTAssertEqual(vm.currentDocument.fontID, font.id)
            let resolved = FontSchemeResolver.resolveFont(for: font)
            XCTAssertGreaterThan(resolved.pointSize, 10)
        }
    }

    func testDecorationPlacementCRUDClampingAndDuplication() throws {
        let container = try PersistenceController.makeContainer(inMemory: true)
        let repo = SwiftDataDocumentRepository(modelContext: container.mainContext)
        let engine = TypewriterEngine(themeCatalog: .shared)
        let doc = try repo.createDocument(
            type: .letter,
            paperID: "paper_cotton_letter",
            inkID: "ink_sepia_brown",
            typewriterID: "tw_cream_white",
            fontID: "font_literary_letter"
        )

        let vm = TypewriterEditorViewModel(repository: repo, engine: engine, document: doc)
        vm.addSticker(assetID: "sticker_dried_lavender", pageIndex: 0)
        vm.addSticker(assetID: "sticker_tape_sage", pageIndex: 0)
        XCTAssertEqual(vm.decorations.count, 2)

        let firstID = try XCTUnwrap(vm.decorations.first?.id)
        // Test clamping beyond [0.06, 0.94] and [0.55, 2.0]
        vm.updateDecoration(id: firstID, normalizedX: 1.45, normalizedY: -0.25, scale: 3.8, rotation: 0.4)
        let updated = try XCTUnwrap(vm.decorations.first(where: { $0.id == firstID }))
        XCTAssertEqual(updated.normalizedX, 0.94, accuracy: 0.0001)
        XCTAssertEqual(updated.normalizedY, 0.06, accuracy: 0.0001)
        XCTAssertEqual(updated.scale, 2.0, accuracy: 0.0001)
        XCTAssertEqual(updated.rotation, 0.4, accuracy: 0.0001)

        // Duplicate document and ensure stickers carry over cleanly
        let duplicated = try repo.duplicate(doc)
        XCTAssertEqual(duplicated.decorations?.count, 2)

        // Remove sticker from original document
        vm.removeDecoration(id: firstID)
        XCTAssertEqual(vm.decorations.count, 1)
    }

    func testOffscreenExportWithStickersProducesValidDistinctOutputs() throws {
        let catalog = ThemeCatalog.shared
        let paper = catalog.paper(id: "paper_aged_parchment")
        let ink = catalog.ink(id: "ink_sepia_brown")
        let font = catalog.fontScheme(id: "font_vintage_press")

        let plainSnapshot = ExportRenderSnapshot(
            title: "Desk Study",
            bodyText: "Testing deterministic ink and vintage stickers.",
            documentDate: Date(timeIntervalSince1970: 1_760_000_000),
            renderSeed: 90210,
            paper: paper,
            ink: ink,
            fontScheme: font,
            decorations: []
        )

        let allStickerSnapshots = catalog.stickers.enumerated().map { idx, manifest in
            DecorationPlacementSnapshot(
                assetID: manifest.id,
                pageIndex: 0,
                normalizedX: 0.16 + Double(idx % 4) * 0.22,
                normalizedY: 0.22 + Double(idx / 4) * 0.24,
                scale: 1.0,
                rotation: Double(idx % 3 - 1) * 0.15,
                zIndex: idx
            )
        }

        var decoratedSnapshot = plainSnapshot
        decoratedSnapshot.decorations = allStickerSnapshots

        let plainPNG = try DocumentRenderEngine.renderOriginalRatioPNG(snapshot: plainSnapshot, exportScale: 2.0)
        let decoratedPNG = try DocumentRenderEngine.renderOriginalRatioPNG(snapshot: decoratedSnapshot, exportScale: 2.0)
        XCTAssertFalse(decoratedPNG.pngData.isEmpty)
        XCTAssertNotEqual(plainPNG.pngData, decoratedPNG.pngData)

        let pdfOut = try DocumentRenderEngine.renderA4PDF(snapshot: decoratedSnapshot)
        XCTAssertEqual(pdfOut.pageCount, 1)
        XCTAssertGreaterThan(pdfOut.pdfData.count, 2048)

        // Also test Postcard front (page 0) + back (page 1) stickers
        let postcardSnapshot = PostcardExportSnapshot(
            title: "Kyoto Morning",
            bodyText: "Wishing you peaceful mornings from afar.",
            documentDate: Date(timeIntervalSince1970: 1_760_000_000),
            renderSeed: 12345,
            locationText: "KYOTO",
            recipient: "Lin",
            addressText: "42 Maple Lane\nPortland",
            frontImage: nil,
            filterID: "warm_film",
            template: catalog.postcardTemplate(id: "pc_botanical"),
            paper: catalog.paper(id: "paper_botanical_grid"),
            ink: ink,
            fontScheme: catalog.fontScheme(id: "font_literary_letter"),
            stamp: catalog.stamp(id: "stamp_botanical_fern"),
            postmark: catalog.postmark(id: "postmark_botanical_ring"),
            decorations: [
                DecorationPlacementSnapshot(assetID: "sticker_tape_cream", pageIndex: 0, normalizedX: 0.5, normalizedY: 0.12),
                DecorationPlacementSnapshot(assetID: "sticker_wax_heart", pageIndex: 1, normalizedX: 0.24, normalizedY: 0.78)
            ]
        )

        let combined = try CorrespondenceRenderEngine.renderPostcardCombined(snapshot: postcardSnapshot, encoding: .png)
        XCTAssertEqual(Int(combined.pixelSize.width), 1800)
        XCTAssertEqual(Int(combined.pixelSize.height), 2560)
        XCTAssertFalse(combined.data.isEmpty)
    }

    func testEntitlementServiceMVPGuarantees() throws {
        let entitlement = FreeMVPStoreEntitlementService()
        let catalog = ThemeCatalog.shared

        for tw in catalog.typewriters.filter(\.isFree) { XCTAssertTrue(entitlement.canUseAsset(tw)) }
        for paper in catalog.papers.filter(\.isFree) { XCTAssertTrue(entitlement.canUseAsset(paper)) }
        for ink in catalog.inks.filter(\.isFree) { XCTAssertTrue(entitlement.canUseAsset(ink)) }
        for font in catalog.fonts.filter(\.isFree) { XCTAssertTrue(entitlement.canUseAsset(font)) }
        for sticker in catalog.stickers.filter(\.isFree) { XCTAssertTrue(entitlement.canUseAsset(sticker)) }

        let doc = Document(documentType: .journal, bodyText: "User's personal writing must never be paywalled.")
        XCTAssertTrue(entitlement.canEditExistingDocument(doc))
    }
}
