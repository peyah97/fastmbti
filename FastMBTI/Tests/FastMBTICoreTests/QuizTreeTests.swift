import XCTest
@testable import FastMBTICore

final class QuizTreeTests: XCTestCase {
    private var tree: QuizTree!

    override func setUpWithError() throws {
        tree = try QuizTree.load()
    }

    func testAllSixteenTypesReachableWithinThreeToSixQuestions() throws {
        var depths: [String: Int] = [:]
        var stack: [(String, Int)] = [(tree.root, 0)]

        while let (id, depth) = stack.popLast() {
            if tree.isResult(id) {
                depths[id] = min(depths[id] ?? Int.max, depth)
                continue
            }
            XCTAssertLessThan(depth, 6, "path too deep at \(id)")
            let node = try XCTUnwrap(tree.node(id: id), "missing node \(id)")
            for option in node.options {
                stack.append((option.next, depth + 1))
            }
        }

        XCTAssertEqual(depths.count, 16)
        XCTAssertEqual(Set(depths.keys), Set(tree.types.map(\.id)))
        XCTAssertEqual(depths.values.min(), 3)
        XCTAssertEqual(depths.values.max(), 6)
    }

    func testNoOrphansAndNoCycles() throws {
        var visited: Set<String> = []

        func visit(_ id: String, _ chain: Set<String>) throws {
            if tree.isResult(id) {
                visited.insert(id)
                return
            }
            guard !chain.contains(id) else {
                return XCTFail("cycle at \(id)")
            }
            let node = try XCTUnwrap(tree.node(id: id))
            visited.insert(id)
            for option in node.options {
                try visit(option.next, chain.union([id]))
            }
        }

        try visit(tree.root, [])
        XCTAssertEqual(
            visited,
            Set(tree.nodes.map(\.id)).union(Set(tree.types.map(\.id)))
        )
    }

    func testRestoreAndChangeBranchAcrossInterlude() throws {
        var quiz = try QuizEngine(tree: tree)
        for answer in [1, 1, 0] { try quiz.answer(optionAt: answer) }
        XCTAssertEqual(quiz.answeredCount, 2)
        let saved = QuizProgress(context: .past, currentID: quiz.currentID, path: quiz.path)
        let data = try JSONEncoder().encode(saved)
        var restored = try QuizEngine(tree: tree, restoring: JSONDecoder().decode(QuizProgress.self, from: data))
        restored.previousQuestion()
        XCTAssertEqual(restored.path, ["root"])
        XCTAssertEqual(restored.currentID, "rules")
        try restored.answer(optionAt: 0)
        XCTAssertEqual(restored.currentID, "extreme")
        restored.previousQuestion()
        restored.previousQuestion()
        restored.previousQuestion()
        XCTAssertFalse(restored.canGoBack)
        XCTAssertEqual(restored.answeredCount, 0)
        try restored.answer(optionAt: 0)
        XCTAssertEqual(restored.currentID, "social")
    }

    func testRestoringMergedBranchesAndLegacyProgress() throws {
        for history in [["root", "social", "picky"], ["root", "social", "rational", "emotional"]] {
            var quiz = try QuizEngine(tree: tree, restoring: .init(context: .past, currentID: "cry", path: history))
            XCTAssertEqual(quiz.answeredCount, history.count)
            quiz.previousQuestion()
            XCTAssertEqual(quiz.currentID, history.last)
        }
        let legacy = try QuizEngine(tree: tree, restoring: .init(context: .past, currentID: "cry"))
        XCTAssertNil(legacy.answeredCount)
        XCTAssertFalse(legacy.canGoBack)
        let unique = try QuizEngine(tree: tree, restoring: .init(context: .past, currentID: "loud"))
        XCTAssertEqual(unique.path, ["root", "rules", "impose"])
        XCTAssertThrowsError(try QuizEngine(tree: tree, restoring:
            .init(context: .past, currentID: "cry", path: ["root", "rules"])))
    }

    func testAllAnswerPaths() throws {
        // Digits are the one-based option numbers in the catalog, including interludes.
        let expected = [
            "1111": "INFJ", "11121": "INFP", "1121": "INFJ",
            "112211": "INTJ", "112221": "ISTP", "112222": "INTP",
            "1211": "INFP", "122111": "ENFP", "122112": "ENTP", "12212": "ENTJ",
            "211": "ESTP", "2121": "ESFP", "2122": "ISFP",
            "2211": "ESTJ", "2212": "ISTJ",
            "231": "ISFJ", "2321": "ENFJ", "2322": "ESFJ"
        ]
        var actual: [String: String] = [:]
        func walk(_ engine: QuizEngine, answers: String) throws {
            if let result = engine.currentResult {
                actual[answers] = result.id
                return
            }
            guard answers.count < 6 else { return XCTFail("Path too long: \(answers)") }
            let node = try XCTUnwrap(engine.currentNode)
            let questions = engine.path.filter { (tree.node(id: $0)?.options.count ?? 0) > 1 }
            let progress = QuizProgress(context: .present, currentID: node.id, path: engine.path)
            var resumed = try QuizEngine(tree: tree, restoring: progress)
            XCTAssertEqual(resumed.answeredCount, questions.count)
            for (remaining, previous) in questions.enumerated().reversed() {
                resumed.previousQuestion()
                XCTAssertEqual(resumed.currentID, previous)
                XCTAssertEqual(resumed.answeredCount, remaining)
            }
            XCTAssertFalse(resumed.canGoBack)
            for index in node.options.indices {
                XCTAssertEqual(node.options[index].labelKey, "tree.\(node.id).o\(index + 1)")
                var next = engine
                try next.answer(optionAt: index)
                try walk(next, answers: answers + String(index + 1))
            }
        }
        try walk(QuizEngine(tree: tree), answers: "")
        XCTAssertEqual(actual, expected)
        XCTAssertEqual(Set(tree.nodes.filter { $0.options.count == 1 }.map(\.id)),
                       ["cry", "stone", "money", "impose"])
    }

    func testQuizCatalogCoverageAndTraditionalChineseLengths() throws {
        let root = URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
        let data = try Data(contentsOf: root.appendingPathComponent("App/FastMBTI/Localizable.xcstrings"))
        struct Catalog: Decodable {
            struct Entry: Decodable {
                struct Translation: Decodable {
                    struct Unit: Decodable { let value: String }
                    let stringUnit: Unit?
                }
                let localizations: [String: Translation]?
            }
            let strings: [String: Entry]
        }
        let strings = try JSONDecoder().decode(Catalog.self, from: data).strings
        let keys = Set(tree.nodes.flatMap { [$0.questionKey] + $0.options.map(\.labelKey) }
            + tree.types.flatMap { [$0.titleKey, $0.textKey, $0.analysisKey] })
        XCTAssertEqual(keys.count, 105)
        XCTAssertEqual(keys, Set(strings.keys.filter { $0.hasPrefix("tree.") || $0.hasPrefix("type.") }))
        for key in keys {
            for locale in ["en", "zh-Hant"] {
                let value = try XCTUnwrap(strings[key]?.localizations?[locale]?.stringUnit?.value,
                                          "\(key) \(locale)")
                XCTAssertFalse(value.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty, key)
                guard locale == "zh-Hant" else { continue }
                if key.hasSuffix(".q") { XCTAssertLessThanOrEqual(value.count, 12, key) }
                if key.hasSuffix(".title") { XCTAssertTrue((2...5).contains(value.count), key) }
                if key.hasSuffix(".text") { XCTAssertLessThanOrEqual(value.count, 14, key) }
            }
        }
    }

    func testRationalIsRealBranchAfterImageFix() throws {
        let rational = try XCTUnwrap(tree.node(id: "rational"))
        XCTAssertEqual(rational.options.map(\.next), ["emotional", "emotional2"])

        let emotional = try XCTUnwrap(tree.node(id: "emotional"))
        XCTAssertEqual(emotional.options.count, 2)
        XCTAssertEqual(emotional.options.map(\.next), ["INFJ", "cry"])

        let emotional2 = try XCTUnwrap(tree.node(id: "emotional2"))
        XCTAssertEqual(emotional2.options.map(\.next), ["INFJ", "sure"])

        let sure = try XCTUnwrap(tree.node(id: "sure"))
        XCTAssertEqual(sure.options.first?.next, "stone")

        let picky = try XCTUnwrap(tree.node(id: "picky"))
        XCTAssertEqual(picky.options.first?.next, "cry")

        let cry = try XCTUnwrap(tree.node(id: "cry"))
        XCTAssertEqual(cry.options.first?.next, "INFP")
    }

    func testEngineWalkToINFJ() throws {
        var engine = try QuizEngine(tree: tree)
        for _ in 0..<4 {
            try engine.answer(optionAt: 0)
        }
        XCTAssertTrue(engine.isFinished)
        XCTAssertEqual(engine.currentResult?.id, "INFJ")
        XCTAssertEqual(engine.path.count, 4)
    }
}
