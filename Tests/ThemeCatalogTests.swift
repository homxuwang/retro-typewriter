import XCTest
@testable import RetroTypewriter

final class ThemeCatalogTests: XCTestCase {
    func testCatalogLoadsRequiredPhase1Themes() {
        let catalog = ThemeCatalog(bundle: .main)

        XCTAssertFalse(catalog.typewriters.isEmpty)
        XCTAssertGreaterThanOrEqual(catalog.papers.count, 2)
        XCTAssertGreaterThanOrEqual(catalog.inks.count, 2)
        XCTAssertFalse(catalog.fonts.isEmpty)

        let classicBlack = catalog.typewriter(id: "tw_classic_black")
        XCTAssertEqual(classicBlack.id, "tw_classic_black")
        XCTAssertEqual(classicBlack.defaultPaperID, "paper_ivory_plain")
        XCTAssertEqual(classicBlack.defaultInkID, "ink_classic_black")

        let ivory = catalog.paper(id: "paper_ivory_plain")
        XCTAssertEqual(ivory.ruleStyle, .none)

        let lined = catalog.paper(id: "paper_cream_lined")
        XCTAssertEqual(lined.ruleStyle, .lined)
    }
}
