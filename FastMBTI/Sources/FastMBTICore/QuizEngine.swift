import Foundation

public struct QuizEngine: Sendable {
    public let tree: QuizTree
    public private(set) var currentID: String
    public private(set) var path: [String]

    public init(tree: QuizTree, startingAt id: String? = nil) throws {
        let start = id ?? tree.root
        guard tree.node(id: start) != nil || tree.isResult(start) else {
            throw QuizError.nodeNotFound(start)
        }
        self.tree = tree
        self.currentID = start
        self.path = []
    }

    public init(tree: QuizTree, restoring progress: QuizProgress) throws {
        try self.init(tree: tree, startingAt: progress.currentID)
        guard !isFinished else { throw QuizError.invalidState }
        if let saved = progress.path {
            var previous = currentID
            for id in saved.reversed() {
                guard tree.node(id: id)?.options.contains(where: { $0.next == previous }) == true
                else { throw QuizError.invalidState }
                previous = id
            }
            guard previous == tree.root else { throw QuizError.invalidState }
            path = saved
        } else {
            // Legacy saves have no history. Never guess which branch led to a merge.
            var id = currentID
            while id != tree.root {
                let parents = tree.nodes.filter { $0.options.contains { $0.next == id } }
                guard parents.count == 1, !path.contains(parents[0].id) else {
                    path = []
                    return
                }
                id = parents[0].id
                path.insert(id, at: 0)
            }
        }
    }

    public var answeredCount: Int? {
        guard currentID == tree.root || path.first == tree.root else { return nil }
        return path.filter { (tree.node(id: $0)?.options.count ?? 0) > 1 }.count
    }

    public var canGoBack: Bool { (answeredCount ?? 0) > 0 }

    public mutating func previousQuestion() {
        guard canGoBack else { return }
        while let id = path.popLast() {
            currentID = id
            if let node = currentNode, node.options.count > 1 { return }
        }
    }

    public var currentNode: QuizNode? {
        tree.node(id: currentID)
    }

    public var isFinished: Bool {
        tree.isResult(currentID)
    }

    public var currentResult: ResultType? {
        tree.result(id: currentID)
    }

    @discardableResult
    public mutating func answer(optionAt index: Int) throws -> String {
        guard let node = currentNode else {
            throw QuizError.nodeNotFound(currentID)
        }
        guard node.options.indices.contains(index) else {
            throw QuizError.invalidState
        }
        let next = node.options[index].next
        guard tree.node(id: next) != nil || tree.isResult(next) else {
            throw QuizError.nodeNotFound(next)
        }
        path.append(currentID)
        currentID = next
        return next
    }
}
