import XCTest
@testable import MermaidLayout

final class ERAttributeKeysTests: XCTestCase {
    func testKeysAreReadUpToTheComment() {
        let source = "erDiagram\n  A {\n    int id PK\n    int b_id FK, UK \"the PK of B\"\n    string name\n    string note \"UK only\"\n  }"
        guard case .er(let diagram)? = MermaidParser.parse(source) else { return XCTFail("parse") }
        XCTAssertEqual(diagram.entities[0].attributes.map(\.keyBadge), ["PK", "FK,UK", "", ""])
        XCTAssertEqual(diagram.entities[0].attributes.map(\.comment), [nil, "the PK of B", nil, "UK only"])
    }
}
