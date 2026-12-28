import XCTest
@testable import MermaidLayout

/// `DiagramSpacing.edgesReachMembers`: an edge to a node inside a subgraph ends on that node.
final class EdgesReachMembersTests: XCTestCase {
    private let measure: DiagramTextMeasurer = { text, size in CGSize(width: Double(text.count) * size * 0.6, height: size * 1.2) }

    private func gaps(_ source: String, _ spacing: DiagramSpacing) throws -> [CGFloat] {
        guard case .flowchart(var chart)? = MermaidParser.parse(source) else { throw XCTSkip("no chart") }
        // The layout returns edges box by box, so each carries its name.
        for index in chart.edges.indices { chart.edges[index].label = "e\(index)" }
        let layout = DiagramLayoutEngine.layout(chart, measure: measure, spacing: spacing)
        let frames = Dictionary(uniqueKeysWithValues: layout.nodes.map { ($0.id, $0.frame) })
        XCTAssertEqual(layout.edges.count, chart.edges.count)
        return layout.edges.flatMap { placed in
            guard let index = placed.label.flatMap({ Int($0.dropFirst()) }) else { return [CGFloat.infinity] }
            let edge = chart.edges[index]
            return [(edge.from, placed.start), (edge.to, placed.end)].compactMap { id, point in
                frames[id].map { hypot(max($0.minX - point.x, 0, point.x - $0.maxX), max($0.minY - point.y, 0, point.y - $0.maxY)) }
            }
        }
    }

    private let nested = """
    flowchart LR
      subgraph app[App]
        ui[UI]
        subgraph core[Core]
          loop[Loop] --> tools[Tools]
        end
      end
      subgraph disk[Disk]
        log[Log]
        steps[Steps]
      end
      user[User] --> ui
      user --> loop
      ui --> tools
      tools --> steps
      loop --> log
    """

    func testEveryEdgeEndsOnTheNodeItNames() throws {
        XCTAssertLessThan(try gaps(nested, DiagramSpacing(edgesReachMembers: true)).max() ?? .infinity, 1)
        XCTAssertGreaterThan(try gaps(nested, .regular).max() ?? 0, 5, "the default stops at the border")
    }

    func testRandomCharts() throws {
        var state: UInt64 = 0x2545_F491_4F6C_DD1D
        func next(_ n: Int) -> Int {
            state ^= state << 13; state ^= state >> 7; state ^= state << 17
            return Int(state % UInt64(n))
        }
        for trial in 0..<300 {
            let n = 4 + next(9), cut = 1 + next(n - 2)
            var source = "flowchart \(["TD", "LR"][next(2)])\n subgraph A\n"
            for i in 0..<n { source += (i == cut ? " end\n subgraph B\n" : "") + "  n\(i)\n" }
            source += " end\n"
            for _ in 0..<(n + next(n)) {
                let a = next(n), b = next(n)
                if a != b { source += "  n\(a) --> n\(b)\n" }
            }
            XCTAssertLessThan(try gaps(source, DiagramSpacing(edgesReachMembers: true)).max() ?? 0, 1, "trial \(trial)\n\(source)")
        }
    }

    func testItIsPartOfTheCacheKey() {
        XCTAssertNotEqual(DiagramSpacing(edgesReachMembers: true).fingerprint, DiagramSpacing.regular.fingerprint)
    }
}
