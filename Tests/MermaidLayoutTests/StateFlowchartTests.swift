import XCTest
@testable import MermaidLayout

final class StateFlowchartTests: XCTestCase {
    private func states(_ source: String) -> StateDiagram? {
        if case .state(let diagram)? = MermaidParser.parse(source) { return diagram }
        return nil
    }

    func testStatesCompositesAndMarksCarryOver() throws {
        let diagram = try XCTUnwrap(states("""
        stateDiagram-v2
          [*] --> Idle
          Idle --> Busy : go
          state Busy {
            [*] --> One
            One --> [*] : done
          }
          Busy --> [*]
        """))
        let chart = try XCTUnwrap(diagram.flowchart)
        XCTAssertEqual(chart.nodes.filter { $0.shape == .stateStart }.count, 2)
        XCTAssertEqual(chart.nodes.filter { $0.shape == .stateEnd }.count, 2)
        XCTAssertEqual(chart.nodes.filter { $0.shape == .rounded }.map(\.label).sorted(), ["Idle", "One"])
        XCTAssertEqual(chart.subgraphs.map(\.label), ["Busy"])
        XCTAssertEqual(chart.subgraphs[0].nodeIDs.count, 3)
        XCTAssertEqual(chart.edges.compactMap(\.label).sorted(), ["done", "go"])
        let ids = Set(chart.nodes.map(\.id) + chart.subgraphs.map(\.id))
        XCTAssertEqual(ids.count, chart.nodes.count + chart.subgraphs.count)
        XCTAssertTrue(chart.edges.allSatisfy { ids.contains($0.from) && ids.contains($0.to) })
    }

    func testForksHaveNoFlowchart() throws {
        XCTAssertNil(try XCTUnwrap(states("stateDiagram-v2\n state f <<fork>>\n A --> f\n f --> B")).flowchart)
    }
}
