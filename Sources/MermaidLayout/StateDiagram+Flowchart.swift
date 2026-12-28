extension StateDiagram {
    /// The same diagram as a flowchart, whose layout wraps labels and keeps them
    /// off each other. A composite becomes a subgraph. Nil if it has a fork or a
    /// join, which a flowchart has no shape for.
    public var flowchart: Flowchart? {
        var chart = Flowchart(direction: direction, nodes: [], edges: [])
        return chart.add(self, in: "", under: nil) ? chart : nil
    }
}

private extension Flowchart {
    mutating func add(_ states: StateDiagram, in scope: String, under parent: Int?) -> Bool {
        // Each composite has its own `[*]`, and may reuse a name.
        func id(_ state: String) -> String { scope + state }
        for state in states.nodes {
            let shape: NodeShape
            switch state.kind {
            case .simple: shape = .rounded
            case .start: shape = .stateStart
            case .end: shape = .stateEnd
            case .choice: shape = .diamond
            case .fork, .join: return false
            case .composite(let inner):
                let index = subgraphs.count
                subgraphs.append(Subgraph(id: id(state.id), label: state.label, direction: inner.direction))
                if let parent { subgraphs[parent].childIDs.append(id(state.id)) }
                guard add(inner, in: id(state.id) + "/", under: index) else { return false }
                continue
            }
            let isMark = shape == .stateStart || shape == .stateEnd || shape == .diamond
            nodes.append(Node(id: id(state.id), label: isMark ? "" : state.label, shape: shape))
            if let parent { subgraphs[parent].nodeIDs.append(id(state.id)) }
        }
        for edge in states.edges {
            edges.append(Edge(from: id(edge.from), to: id(edge.to), label: edge.label, dashed: false, hasArrow: true))
        }
        return true
    }
}
