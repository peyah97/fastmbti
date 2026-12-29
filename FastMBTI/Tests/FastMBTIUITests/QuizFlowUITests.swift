import UIKit
import XCTest

final class UMPVerification: XCTestCase {
    func testChoices() {
        continueAfterFailure = false
        let app = XCUIApplication()
        app.launchArguments = ["-AppleLanguages", "(en)", "-uiTestDisableAnimations"]
        let entry = app.buttons["context.adPrivacy"]
        func tap(_ name: String) {
            let item = app.descendants(matching: .any).matching(NSPredicate(format:"label ==[c] %@ OR identifier == %@", name, name)).firstMatch
            if !item.waitForExistence(timeout: 20) { print(app.debugDescription); XCTFail(name); return }
            item.tap()
        }
        for region in ["EEA", "US"] {
            app.launchEnvironment["UMP_REGION"] = region
            app.launch()
            if region == "EEA" {
                if entry.waitForExistence(timeout: 6) { entry.tap() }
                tap("Consent")
                tap("context.adPrivacy")
                tap("Do not consent")
            } else {
                if !entry.waitForExistence(timeout: 6) {
                    tap("Don't sell or share my data")
                    tap("Save and close")
                }
                tap("context.adPrivacy")
                tap("Don't sell or share my data")
                tap("Save and close")
            }
            XCTAssertTrue(entry.wait(for: \.isHittable, toEqual: true, timeout: 12))
            app.terminate()
        }
    }
}

final class PublishedUMPTests: XCTestCase {
    func testPublishedForms() {
        continueAfterFailure = false
        let app = XCUIApplication()
        app.launchArguments = ["-AppleLanguages", "(en)", "-uiTestDisableAnimations"]
        func tap(_ label: String) {
            let button = app.descendants(matching: .any).matching(NSPredicate(format: "label == %@ OR identifier == %@", label, label)).firstMatch
            guard button.waitForExistence(timeout: 16) else {
                print("UMP tree", app.debugDescription)
                XCTFail("Missing \(label)")
                return
            }
            button.tap()
        }
        for region in ["EEA", "US"] {
            app.launchEnvironment["UMP_REGION"] = region
            app.launch()
            if region == "EEA" {
                // EEA first launch auto-presents the consent form; later
                // launches expose the form through the home privacy button.
                if !app.buttons["context.adPrivacy"].waitForExistence(timeout: 8) {
                    tap("Consent")
                }
                tap("context.adPrivacy")
                tap("Consent")
                tap("context.adPrivacy")
                tap("Do not consent")
            } else {
                // US first launch auto-presents the US state regulations form.
                if !app.buttons["context.adPrivacy"].waitForExistence(timeout: 8) {
                    tap("Don't sell or share my data")
                    tap("Save and close")
                }
                tap("context.adPrivacy")
                tap("Don't sell or share my data")
                tap("Save and close")
            }
            XCTAssertTrue(app.buttons["context.adPrivacy"].waitForExistence(timeout: 8))
            XCTAssertTrue(app.buttons["context.adPrivacy"].wait(for: \.isHittable, toEqual: true, timeout: 8))
            app.terminate()
        }
    }
}

final class QuizFlowUITests: XCTestCase {
    private var app: XCUIApplication!
    private var tree: QuizTreeFixture!
    private var catalogURL: URL!
    private var treeURL: URL!
    private var locale: String!

    override func setUpWithError() throws {
        continueAfterFailure = false

        locale = ProcessInfo.processInfo.environment["FASTMBTI_LOCALE"] ?? "zh-Hant"
        let projectRoot = URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent()
            .deletingLastPathComponent()
            .deletingLastPathComponent()
        treeURL = projectRoot
            .appendingPathComponent("Sources/FastMBTICore/Resources/quizTree.json")
        catalogURL = projectRoot
            .appendingPathComponent("App/FastMBTI/Localizable.xcstrings")

        tree = try JSONDecoder().decode(
            QuizTreeFixture.self,
            from: Data(contentsOf: treeURL)
        )
        app = XCUIApplication()
        app.launchArguments = Self.arguments(for: locale)
    }

    private static func arguments(for locale: String) -> [String] {
        [
            "-AppleLanguages", "(\(locale))",
            "-AppleLocale", locale.replacingOccurrences(of: "-", with: "_"),
            "-uiTestDisableAnimations",
            "-uiTestResetLocalData"
        ]
    }

    private func enterQuiz(in target: XCUIApplication? = nil) {
        let running = target ?? app!
        let button = running.buttons["context.present.primary"]
        XCTAssertTrue(button.waitForExistence(timeout: 5), "context picker missing")
        button.tap()
        XCTAssertTrue(
            running.staticTexts["quiz.contextStep"].waitForExistence(timeout: 5),
            "quiz did not start"
        )
    }

    private func progressText(_ count: Int, locale: String? = nil) throws -> String {
        let usedLocale = locale ?? self.locale!
        return try localized("ui.context.progress", locale: locale)
            .replacingOccurrences(of: "%@", with: count.formatted(.number.locale(Locale(identifier: usedLocale))))
    }

    private func stepText(_ step: Int) throws -> String {
        try localized("ui.context.step")
            .replacingOccurrences(of: "%@", with: step.formatted(.number.locale(Locale(identifier: locale))))
    }

    func testPreviousAndBranchAfterRelaunch() throws {
        app.launch()
        enterQuiz()
        let previous = app.buttons["quiz.previous"]
        XCTAssertFalse(previous.isEnabled)
        app.buttons["option.1"].tap()
        app.buttons["option.1"].tap()
        app.buttons["option.0"].tap()
        XCTAssertTrue(app.staticTexts[try localized("tree.loud.q")].waitForExistence(timeout: 5))
        app.terminate()
        app.launchArguments.removeAll { $0 == "-uiTestResetLocalData" }
        app.launch()
        XCTAssertTrue(previous.waitForExistence(timeout: 5))
        previous.tap()
        XCTAssertTrue(app.staticTexts[try localized("tree.rules.q")].waitForExistence(timeout: 5))
        XCTAssertEqual(app.staticTexts["quiz.answered"].label,
                       try localized("ui.quiz.answered").replacingOccurrences(of: "%@", with: "1"))
        app.buttons["quiz.back"].tap()
        enterQuiz()
        app.buttons["option.0"].tap()
        XCTAssertTrue(app.staticTexts[try localized("tree.extreme.q")].waitForExistence(timeout: 5))
        previous.tap()
        previous.tap()
        XCTAssertTrue(app.staticTexts[try localized("tree.root.q")].waitForExistence(timeout: 5))
        XCTAssertFalse(previous.isEnabled)
    }

    func testRootIsLocalizedInZhHant() throws {
        app.launch()
        enterQuiz()
        XCTAssertTrue(
            app.staticTexts[try localized("tree.root.q")].waitForExistence(timeout: 5),
            "root question is not zh-Hant"
        )
        XCTAssertTrue(
            app.buttons[try localized("tree.root.o1")].exists,
            "root option is not zh-Hant"
        )
    }

    func testAllSixteenPathsInZhHant() throws {
        for type in tree.types {
            let steps = try XCTUnwrap(tree.path(to: type.id), "no path to \(type.id)")
            app.launch()
            enterQuiz()

            for (index, optionIndex) in steps.enumerated() {
                let button = app.buttons["option.\(optionIndex)"]
                XCTAssertTrue(
                    button.waitForExistence(timeout: 5),
                    "\(type.id) step \(index): option \(optionIndex) missing"
                )
                button.tap()
            }

            let result = app.staticTexts["result.\(type.id)"]
            XCTAssertTrue(result.waitForExistence(timeout: 5), "\(type.id): result not shown")
            XCTAssertEqual(result.label, type.id)
            XCTAssertTrue(
                app.staticTexts[try localized("type.\(type.id).title")].exists,
                "\(type.id): result title is not zh-Hant"
            )
            app.terminate()
        }
    }

    func testRetakeButtonHasLocalizedLabel() throws {
        app.launch()
        enterQuiz()
        for index in try XCTUnwrap(tree.path(to: "ESTP")) {
            app.buttons["option.\(index)"].tap()
        }
        let retake = app.buttons["result.retake"]
        XCTAssertTrue(retake.waitForExistence(timeout: 5))
        XCTAssertEqual(retake.label, try localized("ui.context.retake"))
    }

    func testDisclaimerIsLocalizedOnResult() throws {
        app.launch()
        enterQuiz()
        for index in try XCTUnwrap(tree.path(to: "INTJ")) {
            app.buttons["option.\(index)"].tap()
        }
        let disclaimer = app.staticTexts["result.disclaimer"]
        XCTAssertTrue(disclaimer.waitForExistence(timeout: 5))
        XCTAssertEqual(disclaimer.label, try localized("ui.disclaimer"))
    }

    func testRestoreFailureShowsOnlyRestoreError() throws {
        app.launchArguments.append("-uiTestRestoreFailure")
        app.launch()
        enterQuiz()
        try completeCurrentQuiz("ESTP")
        app.buttons["result.openPurchase"].tap()
        let restore = app.buttons["pro.restore"]
        XCTAssertTrue(restore.wait(for: \.isEnabled, toEqual: true, timeout: 10))
        restore.tap()
        let error = app.staticTexts["pro.restoreError"]
        XCTAssertTrue(error.waitForExistence(timeout: 5))
        XCTAssertEqual(error.label, try localized("ui.pro.restore_failed"))
        XCTAssertFalse(app.staticTexts["pro.restoreMessage"].exists)
        XCTAssertFalse(app.staticTexts["pro.error"].exists)
    }

    func testPaywallExposesRestoreAndPrice() throws {
        app.launch()
        enterQuiz()
        for index in try XCTUnwrap(tree.path(to: "INTJ")) {
            app.buttons["option.\(index)"].tap()
        }

        let open = app.buttons["result.openPurchase"]
        XCTAssertTrue(open.waitForExistence(timeout: 5))
        open.tap()

        let restore = app.buttons["pro.restore"]
        XCTAssertTrue(restore.waitForExistence(timeout: 5))
        XCTAssertEqual(restore.label, try localized("ui.pro.restore"))
        XCTAssertTrue(app.staticTexts["pro.price"].exists)
    }

    func testHomeLabelsThreePerspectivesAndGatesWidgetGuide() throws {
        app.launch()
        for context in ["present", "past", "social"] {
            let label = app.staticTexts["context.route.\(context)"]
            XCTAssertTrue(label.waitForExistence(timeout: 5), "home missing \(context) perspective label")
            XCTAssertEqual(label.label, try localized("ui.context.\(context).title"))
        }
        XCTAssertFalse(app.buttons["context.widgetGuide"].exists, "widget guide must wait for present completion")
        XCTAssertEqual(app.buttons["context.present.primary"].label, try localized("ui.context.start"))

        enterQuiz()
        try completeCurrentQuiz("INTJ")
        app.buttons["result.back"].tap()
        XCTAssertTrue(app.staticTexts["context.progress"].waitForExistence(timeout: 5))

        let widgetGuide = app.buttons["context.widgetGuide"]
        XCTAssertTrue(widgetGuide.waitForExistence(timeout: 5), "widget guide missing after finishing present")
        widgetGuide.tap()
        let close = app.buttons["widgetGuide.close"]
        XCTAssertTrue(close.waitForExistence(timeout: 5), "widget guide sheet did not open")
        close.tap()
        XCTAssertTrue(app.buttons["context.past.primary"].waitForExistence(timeout: 5), "past entry missing after present")
        XCTAssertFalse(app.buttons["context.social.primary"].exists, "social must wait for past completion")
        XCTAssertTrue(app.staticTexts["context.route.social"].exists, "all three perspective labels always shown")
    }

    func testOverviewQuoteLanguageAndPresentRetake() throws {
        let data = try Data(contentsOf: treeURL.deletingLastPathComponent().appendingPathComponent("quotes.json"))
        let quotes = try JSONDecoder().decode([String: [String: [String]]].self, from: data)
        try completePresentAndPast()
        app.buttons["result.back"].tap()
        let quote = app.staticTexts["context.dailyQuote"]
        XCTAssertTrue(app.buttons["context.social.primary"].waitForExistence(timeout: 5))
        XCTAssertFalse(quote.exists)
        XCTAssertFalse(app.staticTexts["context.overview"].exists)
        app.buttons["context.social.primary"].tap()
        try completeCurrentQuiz("INFJ")
        app.buttons["result.back"].tap()
        XCTAssertTrue(quote.waitForExistence(timeout: 5))
        XCTAssertLessThan(app.buttons["context.viewReport"].frame.minY,
                          app.buttons["context.present.primary"].frame.minY)
        for (context, type) in [("present", "INTJ"), ("past", "ENTJ"), ("social", "INFJ")] {
            XCTAssertEqual(app.staticTexts["context.overview.\(context)"].label, type)
        }
        let index = try XCTUnwrap(quotes["INTJ"]?["zh"]?.firstIndex(of: quote.label))
        app.buttons["English"].tap()
        XCTAssertEqual(quote.label, quotes["INTJ"]?["en"]?[index])
        XCTAssertEqual(app.staticTexts["context.overview"].label, try localized("ui.home.overview", locale: "en"))
        app.buttons["繁體中文"].tap()
        XCTAssertEqual(quote.label, quotes["INTJ"]?["zh"]?[index])
        app.buttons["context.present.secondary"].tap()
        try completeCurrentQuiz("ESTP")
        app.buttons["result.back"].tap()
        XCTAssertTrue(quote.waitForExistence(timeout: 5))
        XCTAssertEqual(quote.label, quotes["ESTP"]?["zh"]?.first)
        XCTAssertEqual(app.staticTexts["context.overview.present"].label, "ESTP")
        relaunchWithoutReset()
        XCTAssertTrue(quote.waitForExistence(timeout: 5))
        XCTAssertEqual(quote.label, quotes["ESTP"]?["zh"]?.first)
    }

    func testContextProgressAndRetest() throws {
        app.launch()
        XCTAssertEqual(app.staticTexts["context.progress"].label, try progressText(0))

        enterQuiz()
        XCTAssertEqual(
            app.staticTexts["quiz.contextStep"].label,
            try stepText(1)
        )

        for index in try XCTUnwrap(tree.path(to: "INTJ")) {
            app.buttons["option.\(index)"].tap()
        }
        XCTAssertEqual(app.staticTexts["result.contextProgress"].label, try progressText(1))

        app.terminate()
        app.launchArguments.removeAll { $0 == "-uiTestResetLocalData" }
        app.launch()
        XCTAssertEqual(app.staticTexts["context.progress"].label, try progressText(1))
        XCTAssertTrue(app.staticTexts["context.present.type"].waitForExistence(timeout: 5))
        XCTAssertEqual(app.staticTexts["context.present.type"].label, "INTJ")

        app.buttons["context.present.secondary"].tap()
        XCTAssertTrue(app.staticTexts["quiz.contextStep"].waitForExistence(timeout: 5))
        XCTAssertEqual(app.staticTexts["quiz.contextStep"].label, try localized("ui.context.retake"))

        for index in try XCTUnwrap(tree.path(to: "INTJ")) {
            app.buttons["option.\(index)"].tap()
        }
        XCTAssertEqual(app.staticTexts["result.contextProgress"].label, try progressText(1))
    }

    func testPauseResumeAndDiscardPrompt() throws {
        app.launch()
        enterQuiz()
        app.buttons["option.0"].tap()
        app.buttons["quiz.back"].tap()

        let progress = app.staticTexts["context.progress"]
        XCTAssertTrue(progress.waitForExistence(timeout: 5))
        XCTAssertEqual(progress.label, try progressText(0))
        XCTAssertEqual(
            app.buttons["context.present.primary"].label,
            try localized("ui.context.continue")
        )

        // Past card stays hidden until present completes (progressive reveal),
        // so finish present via resume + restart first.
        app.buttons["context.present.primary"].tap()
        XCTAssertTrue(app.staticTexts["quiz.contextStep"].waitForExistence(timeout: 5))
        XCTAssertEqual(
            app.staticTexts["quiz.contextStep"].label,
            try stepText(1)
        )
        app.buttons["quiz.back"].tap()
        app.buttons["context.present.secondary"].tap()
        for index in try XCTUnwrap(tree.path(to: "INTJ")) {
            app.buttons["option.\(index)"].tap()
        }
        XCTAssertEqual(app.staticTexts["result.contextProgress"].label, try progressText(1))

        app.terminate()
        app.launchArguments.removeAll { $0 == "-uiTestResetLocalData" }
        app.launch()
        XCTAssertEqual(app.staticTexts["context.progress"].label, try progressText(1))

        // Start past, pause it, then retake present: discard prompt must name past.
        app.buttons["context.past.primary"].tap()
        XCTAssertTrue(app.staticTexts["quiz.contextStep"].waitForExistence(timeout: 5))
        app.buttons["option.0"].tap()
        app.buttons["quiz.back"].tap()
        XCTAssertTrue(progress.waitForExistence(timeout: 5))
        XCTAssertEqual(
            app.buttons["context.past.primary"].label,
            try localized("ui.context.continue")
        )

        app.buttons["context.present.secondary"].tap()
        let alert = app.alerts.firstMatch
        XCTAssertTrue(alert.waitForExistence(timeout: 5))
        let discardMessage = String(
            format: try localized("ui.context.discard.message"),
            try localized("ui.context.past.title")
        )
        XCTAssertTrue(alert.staticTexts[discardMessage].exists, "alert names the wrong unfinished context")
        alert.buttons[try localized("ui.context.discard.cancel")].tap()

        XCTAssertTrue(progress.waitForExistence(timeout: 5))
        XCTAssertEqual(
            app.buttons["context.past.primary"].label,
            try localized("ui.context.continue")
        )
    }

    func testContextResultsAndQuizProgressPersistAcrossRelaunch() throws {
        app.launch()
        enterQuiz()
        for index in try XCTUnwrap(tree.path(to: "INTJ")) {
            app.buttons["option.\(index)"].tap()
        }
        XCTAssertEqual(app.staticTexts["result.contextProgress"].label, try progressText(1))

        app.terminate()
        app.launchArguments.removeAll { $0 == "-uiTestResetLocalData" }
        app.launch()

        XCTAssertEqual(app.staticTexts["context.progress"].label, try progressText(1))
        XCTAssertEqual(app.staticTexts["context.present.type"].label, "INTJ")

        app.buttons["context.present.secondary"].tap()
        XCTAssertTrue(app.staticTexts["quiz.contextStep"].waitForExistence(timeout: 5))
        XCTAssertEqual(app.staticTexts["quiz.contextStep"].label, try localized("ui.context.retake"))

        let rootNode = try XCTUnwrap(tree.node(id: tree.root))
        let resumedNode = try XCTUnwrap(tree.node(id: rootNode.options[0].next))
        let resumedQuestion = value(resumedNode.questionKey, locale: locale)
        app.buttons["option.0"].tap()
        XCTAssertTrue(app.staticTexts[resumedQuestion].waitForExistence(timeout: 5))

        app.terminate()
        app.launch()

        XCTAssertTrue(app.staticTexts["quiz.contextStep"].waitForExistence(timeout: 5))
        XCTAssertEqual(app.staticTexts["quiz.contextStep"].label, try localized("ui.context.retake"))
        XCTAssertTrue(
            app.staticTexts[resumedQuestion].waitForExistence(timeout: 5),
            "quiz did not resume at the saved node"
        )
        XCTAssertFalse(app.staticTexts["context.progress"].exists)
    }

    func testCaptureZhHantScreenshots() throws {
        app.launch()

        let picker = XCTAttachment(image: XCUIScreen.main.screenshot().image)
        picker.name = "zh-context-picker"
        add(picker)

        enterQuiz()

        let root = XCTAttachment(image: XCUIScreen.main.screenshot().image)
        root.name = "zh-root"
        add(root)

        for index in try XCTUnwrap(tree.path(to: "INTJ")) {
            app.buttons["option.\(index)"].tap()
        }
        let longest = XCTAttachment(image: XCUIScreen.main.screenshot().image)
        longest.name = "zh-result-INTJ"
        add(longest)

        app.terminate()
        app.launch()
        enterQuiz()
        for index in try XCTUnwrap(tree.path(to: "ESTP")) {
            app.buttons["option.\(index)"].tap()
        }
        let shortest = XCTAttachment(image: XCUIScreen.main.screenshot().image)
        shortest.name = "zh-result-ESTP"
        add(shortest)
    }

    func testCardAdTimeoutUnlocksOnlyOnRetry() throws {
        app.launchArguments.append("-uiTestAdTimeout")
        app.launch()
        enterQuiz()
        try completeCurrentQuiz("ESTP")
        app.buttons["result.generateCard"].tap()
        let retry = app.alerts.buttons["card.retry"].firstMatch
        XCTAssertTrue(retry.waitForExistence(timeout: 6))
        XCTAssertFalse(app.buttons["card.save"].exists)
        retry.tap()
        XCTAssertTrue(app.buttons["card.save"].waitForExistence(timeout: 10))
        XCTAssertFalse(app.alerts.firstMatch.exists)
    }

    func testCardTimeoutAllowsRetry() throws {
        app.launchArguments += ["-uiTestForcePro", "-uiTestSlowFirstCard"]
        app.launch()
        enterQuiz()
        for index in try XCTUnwrap(tree.path(to: "INTJ")) {
            app.buttons["option.\(index)"].tap()
        }
        let generate = app.buttons["result.generateCard"]
        XCTAssertTrue(generate.waitForExistence(timeout: 10))
        let start = Date()
        generate.tap()
        let retry = app.alerts.buttons["card.retry"].firstMatch
        XCTAssertTrue(retry.waitForExistence(timeout: 55))
        XCTAssertGreaterThanOrEqual(Date().timeIntervalSince(start), 15)
        XCTAssertTrue(app.alerts.buttons[try localized("ui.cancel")].exists)
        retry.tap()
        XCTAssertTrue(app.buttons["card.save"].waitForExistence(timeout: 18))
    }

    func testGenerateCardShowsMasterArtwork() throws {
        app.launchArguments += ["-uiTestForcePro", "-uiTestSlowCardReveal"]
        app.resetAuthorizationStatus(for: .photos)
        app.launch()
        enterQuiz()
        for index in try XCTUnwrap(tree.path(to: "INTJ")) {
            app.buttons["option.\(index)"].tap()
        }
        let generate = app.buttons["result.generateCard"]
        XCTAssertTrue(generate.waitForExistence(timeout: 10), "generate card button missing")
        generate.tap()
        let loading = app.staticTexts["card.loading"]
        XCTAssertTrue(loading.waitForExistence(timeout: 2))
        XCTAssertEqual(loading.label, try localized("ui.card.generating"))
        XCTAssertTrue(app.activityIndicators["card.spinner"].exists)
        let loadingShot = XCTAttachment(image: XCUIScreen.main.screenshot().image)
        loadingShot.name = "generating-card-INTJ"
        loadingShot.lifetime = .keepAlways
        add(loadingShot)
        // Generated card now loads the CloudKit master artwork (same combo
        // record the Wallet pass uses), so the sheet may take a moment.
        let save = app.buttons["card.save"]
        let saveExists = save.waitForExistence(timeout: 60)
        let shot = XCTAttachment(image: XCUIScreen.main.screenshot().image)
        shot.name = "generated-card-INTJ"
        shot.lifetime = .keepAlways
        add(shot)
        XCTAssertTrue(saveExists, "generated card sheet missing (Worker /artwork load)")

        save.tap()
        let springboard = XCUIApplication(bundleIdentifier: "com.apple.springboard")
        let allow = springboard.buttons.matching(
            NSPredicate(format: "label IN %@", ["Allow", "允許"])
        ).firstMatch
        if allow.waitForExistence(timeout: 5) {
            allow.tap()
        }
        let savedText = app.staticTexts[try localized("ui.card.saved")]
        let savedExists = savedText.waitForExistence(timeout: 15)
        let savedShot = XCTAttachment(image: XCUIScreen.main.screenshot().image)
        savedShot.name = "generated-card-saved"
        savedShot.lifetime = .keepAlways
        add(savedShot)
        XCTAssertTrue(savedExists, "saved confirmation missing after Save to Photos")
    }

    func testBannerOptionsInBothLanguages() throws {
        for language in ["en", "zh-Hant"] {
            app.launchArguments = Self.arguments(for: language) + [
                "-uiTestBannerLayout", "-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityXL"
            ]
            app.launch()
            enterQuiz()
            let banner = app.staticTexts["test.banner"]
            XCTAssertTrue(banner.waitForExistence(timeout: 5))
            // safeAreaInset also reserves the bottom safe area (34pt on Face ID
            // devices) beyond the 50pt banner slot, so the frame is 84pt there.
            let bottomInset = UIApplication.shared.connectedScenes
                .compactMap { $0 as? UIWindowScene }
                .first?.windows.first { $0.isKeyWindow }?.safeAreaInsets.bottom ?? 0
            XCTAssertEqual(banner.frame.height, 50 + bottomInset, accuracy: 1)
            XCTAssertEqual(banner.frame.width, app.windows.firstMatch.frame.width, accuracy: 1)
            let top = banner.frame.minY
            var checked = Set<String>()
            // Pick a route to each remaining uncovered node, preferring the deepest.
            let paths = try tree.nodes.map { node in
                (node.id, try XCTUnwrap(tree.path(to: node.id)))
            }.sorted { $0.1.count > $1.1.count }
            for (id, path) in paths where !checked.contains(id) {
                var nodeID = tree.root
                for choice in path {
                    let node = try XCTUnwrap(tree.node(id: nodeID))
                    if checked.insert(nodeID).inserted {
                        checkOptions(node, language: language, bannerTop: top)
                    }
                    tapVisibleOption(choice, in: app, bottom: top)
                    nodeID = node.options[choice].next
                }
                let target = try XCTUnwrap(tree.node(id: id))
                checkOptions(target, language: language, bannerTop: top)
                checked.insert(id)
                if checked.count == tree.nodes.count { break }
                if !app.buttons["quiz.back"].isHittable { app.scrollViews.firstMatch.swipeDown() }
                app.buttons["quiz.back"].tap()
                app.buttons["context.present.secondary"].tap()
                XCTAssertTrue(app.staticTexts["quiz.contextStep"].waitForExistence(timeout: 5))
            }
            XCTAssertEqual(checked, Set(tree.nodes.map(\.id)))
            app.terminate()
        }
    }

    private func tapVisibleOption(_ index: Int, in target: XCUIApplication, bottom: CGFloat) {
        let button = target.buttons["option.\(index)"]
        let scroll = target.scrollViews.firstMatch
        for _ in 0..<4 {
            let frame = button.frame
            if frame.maxY > bottom + 1 {
                scroll.swipeUp(velocity: .slow)
            } else if frame.minY < 0 {
                scroll.swipeDown(velocity: .slow)
            } else {
                break
            }
        }
        XCTAssertTrue(button.isHittable)
        XCTAssertLessThanOrEqual(button.frame.maxY, bottom + 1)
        button.tap()
    }

    private func checkOptions(_ node: QuizTreeFixture.Node, language: String, bannerTop top: CGFloat) {
        XCTAssertTrue(app.staticTexts[value(node.questionKey, locale: language)].waitForExistence(timeout: 5))
        for (index, option) in node.options.enumerated() {
            let button = app.buttons["option.\(index)"]
            XCTAssertEqual(button.label, value(option.labelKey, locale: language))
            for _ in 0..<5 where button.frame.maxY > top + 1 {
                app.scrollViews.firstMatch.swipeUp(velocity: .slow)
            }
            XCTAssertTrue(button.isHittable, "\(language) \(option.labelKey)")
            XCTAssertLessThanOrEqual(button.frame.maxY, top + 1, option.labelKey)
            XCTAssertGreaterThanOrEqual(button.frame.minY, 0, option.labelKey)
        }
    }

    func testEnglishComparisonColumnsFit() throws {
        locale = "en"
        app.launchArguments = Self.arguments(for: "en") + [
            "-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityXL"
        ]
        try completePresentAndPast()
        tapReportEntry(app.buttons["result.viewReport"], signal: "report.unlockAd")
        let past = app.staticTexts["timeline.ui.report.col.past"]
        let now = app.staticTexts["timeline.ui.report.col.present"]
        let others = app.staticTexts["timeline.ui.report.col.others"]
        assertFits(others, label: "Others", in: app, "English comparison")
        XCTAssertLessThanOrEqual(others.frame.height, now.frame.height + 1)
        XCTAssertLessThanOrEqual(past.frame.maxX, now.frame.minX)
        XCTAssertLessThanOrEqual(now.frame.maxX, others.frame.minX)
        let shot = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        shot.name = "English comparison"
        shot.lifetime = .keepAlways
        add(shot)
    }

    /// en / zh-Hant with Dynamic Type `AccessibilityXL` as the concrete proxy
    /// for the spec's "button +30%, title +40%" expansion check.
    func testExpansionInTwoLocales() throws {
        for current in ["en", "zh-Hant"] {
            let expanded = XCUIApplication()
            expanded.launchArguments = Self.arguments(for: current) + [
                "-uiTestBannerLayout", "-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityXL"
            ]
            expanded.launch()
            enterQuiz(in: expanded)
            let bannerTop = expanded.staticTexts["test.banner"].frame.minY

            let rootQuestion = value("tree.root.q", locale: current)
            assertFits(
                expanded.staticTexts[rootQuestion],
                label: rootQuestion, in: expanded,
                "\(current) root question"
            )
            let rootNode = try XCTUnwrap(tree.node(id: tree.root))
            for (index, option) in rootNode.options.enumerated() {
                let label = value(option.labelKey, locale: current)
                assertFits(
                    expanded.buttons["option.\(index)"],
                    label: label, in: expanded,
                    "\(current) root option \(index)"
                )
            }

            let longestNode = try XCTUnwrap(tree.nodes.max {
                value($0.questionKey, locale: current).count < value($1.questionKey, locale: current).count
            })
            for index in try XCTUnwrap(tree.path(to: longestNode.id)) {
                tapVisibleOption(index, in: expanded, bottom: bannerTop)
            }
            let nodeQuestion = value(longestNode.questionKey, locale: current)
            assertFits(
                expanded.staticTexts[nodeQuestion],
                label: nodeQuestion, in: expanded,
                "\(current) longest question"
            )
            for (index, option) in longestNode.options.enumerated() {
                let label = value(option.labelKey, locale: current)
                assertFits(
                    expanded.buttons["option.\(index)"],
                    label: label, in: expanded,
                    "\(current) node option \(index)"
                )
            }

            expanded.terminate()
            expanded.launch()
            enterQuiz(in: expanded)
            let longestType = try XCTUnwrap(tree.types.max {
                value($0.titleKey, locale: current).count + value($0.textKey, locale: current).count + value($0.analysisKey, locale: current).count
                    < value($1.titleKey, locale: current).count + value($1.textKey, locale: current).count + value($1.analysisKey, locale: current).count
            })
            for index in try XCTUnwrap(tree.path(to: longestType.id)) {
                tapVisibleOption(index, in: expanded, bottom: bannerTop)
            }
            let title = value(longestType.titleKey, locale: current)
            let text = value(longestType.textKey, locale: current)
            let analysis = value(longestType.analysisKey, locale: current)
            assertFits(expanded.staticTexts[title], label: title, in: expanded, "\(current) result title")
            assertFits(expanded.staticTexts[text], label: text, in: expanded, "\(current) result text")
            let analysisElement = expanded.staticTexts["result.analysis"]
            XCTAssertTrue(analysisElement.waitForExistence(timeout: 5), "\(current) result analysis missing")
            XCTAssertEqual(analysisElement.label, analysis, "\(current) result analysis changed")

            // At AccessibilityXL the result page scrolls; bring the
            // analysis bottom and retake button into view before fitting.
            for _ in 0..<3 where !expanded.buttons["result.retake"].isHittable {
                expanded.swipeUp()
            }
            // After scrolling to the bottom the tall analysis paragraph
            // can extend above the viewport; fit-check the retake button
            // here and rely on frame ordering for the overlap check.
            assertFits(
                expanded.buttons["result.retake"],
                label: value("ui.context.retake", locale: current), in: expanded,
                "\(current) retake button"
            )
            XCTAssertLessThanOrEqual(
                analysisElement.frame.maxY,
                expanded.buttons["result.retake"].frame.minY + 1,
                "\(current) result analysis overlaps retake button"
            )
            expanded.terminate()
        }
    }

    /// B6: two launch languages at AccessibilityXL, with screenshot evidence.
    func testCaptureExpansionScreenshotsForTwoLocales() throws {
        for current in ["en", "zh-Hant"] {
            let expanded = XCUIApplication()
            expanded.launchArguments = Self.arguments(for: current) + [
                "-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityXL"
            ]
            expanded.launch()
            enterQuiz(in: expanded)

            let rootShot = XCTAttachment(image: XCUIScreen.main.screenshot().image)
            rootShot.name = "expanded-\(current)-root"
            rootShot.lifetime = .keepAlways
            add(rootShot)

            let longestNode = try XCTUnwrap(tree.nodes.max {
                value($0.questionKey, locale: current).count < value($1.questionKey, locale: current).count
            })
            for index in try XCTUnwrap(tree.path(to: longestNode.id)) {
                expanded.buttons["option.\(index)"].tap()
            }
            let nodeQuestion = value(longestNode.questionKey, locale: current)
            assertFits(
                expanded.staticTexts[nodeQuestion], label: nodeQuestion, in: expanded,
                "\(current) longest question"
            )
            for (index, option) in longestNode.options.enumerated() {
                let label = value(option.labelKey, locale: current)
                assertFits(
                    expanded.buttons["option.\(index)"], label: label, in: expanded,
                    "\(current) option \(index)"
                )
            }
            let nodeShot = XCTAttachment(image: XCUIScreen.main.screenshot().image)
            nodeShot.name = "expanded-\(current)-node-\(longestNode.id)"
            nodeShot.lifetime = .keepAlways
            add(nodeShot)
            expanded.terminate()
            expanded.launch()
            enterQuiz(in: expanded)

            let longestType = try XCTUnwrap(tree.types.max {
                value($0.titleKey, locale: current).count + value($0.textKey, locale: current).count + value($0.analysisKey, locale: current).count
                    < value($1.titleKey, locale: current).count + value($1.textKey, locale: current).count + value($1.analysisKey, locale: current).count
            })
            for index in try XCTUnwrap(tree.path(to: longestType.id)) {
                expanded.buttons["option.\(index)"].tap()
            }
            let resultShot = XCTAttachment(image: XCUIScreen.main.screenshot().image)
            resultShot.name = "expanded-\(current)-result-\(longestType.id)"
            resultShot.lifetime = .keepAlways
            add(resultShot)

            for _ in 0..<3 where !expanded.staticTexts["result.disclaimer"].isHittable {
                expanded.swipeUp()
            }
            assertFits(
                expanded.staticTexts["result.disclaimer"],
                label: value("ui.disclaimer", locale: current), in: expanded,
                "\(current) disclaimer"
            )
            expanded.terminate()
        }
    }

    // MARK: - Report flow

    private func anyElement(_ identifier: String, in target: XCUIApplication? = nil) -> XCUIElement {
        (target ?? app!).descendants(matching: .any).matching(identifier: identifier).firstMatch
    }

    private func completeCurrentQuiz(_ type: String) throws {
        for index in try XCTUnwrap(tree.path(to: type), "no path to \(type)") {
            let option = app.buttons["option.\(index)"]
            XCTAssertTrue(option.waitForExistence(timeout: 5), "option \(index) missing")
            option.tap()
        }
    }

    private func completePresentAndPast() throws {
        app.launch()
        enterQuiz()
        try completeCurrentQuiz("INTJ")
        let continueNext = app.buttons["result.continueNext"]
        XCTAssertTrue(continueNext.waitForExistence(timeout: 5), "continue to past missing")
        continueNext.tap()
        XCTAssertTrue(app.staticTexts["quiz.contextStep"].waitForExistence(timeout: 5), "past quiz did not start")
        try completeCurrentQuiz("ENTJ")
        XCTAssertEqual(app.staticTexts["result.contextProgress"].label, try progressText(2))
    }

    /// Taps a report entry button, letting the dot-stage animation settle
    /// first (taps during that window can drop the sheet presentation),
    /// and retries once if the sheet did not appear.
    private func tapReportEntry(_ button: XCUIElement, signal: String) {
        Thread.sleep(forTimeInterval: 1.5)
        button.tap()
        if !anyElement(signal).waitForExistence(timeout: 4) {
            button.tap()
            if !anyElement(signal).waitForExistence(timeout: 10) {
                XCTFail("report sheet did not present after retry")
            }
        }
    }

    private func scrollReportUp(times: Int = 3) {
        let scroll = app.scrollViews.firstMatch
        for _ in 0..<times {
            if scroll.exists {
                scroll.swipeUp()
            } else {
                app.swipeUp()
            }
        }
    }

    private func relaunchWithoutReset() {
        app.terminate()
        app.launchArguments.removeAll { $0 == "-uiTestResetLocalData" }
        app.launch()
    }

    func testResultBackReturnsToPicker() throws {
        app.launch()
        enterQuiz()
        for index in try XCTUnwrap(tree.path(to: "INTJ")) {
            app.buttons["option.\(index)"].tap()
        }
        let back = app.buttons["result.back"]
        XCTAssertTrue(back.waitForExistence(timeout: 5), "result back button missing")
        XCTAssertEqual(back.label, try localized("ui.context.back"))
        back.tap()
        XCTAssertTrue(app.buttons["context.present.primary"].waitForExistence(timeout: 5), "did not return to picker")
        XCTAssertTrue(app.staticTexts["context.present.type"].exists, "completed result missing from picker")
    }

    func testReportAdTimeoutUnlocksOnlyOnRetry() throws {
        app.launchArguments.append("-uiTestAdTimeout")
        try completePresentAndPast()
        tapReportEntry(app.buttons["result.viewReport"], signal: "report.unlockAd")
        app.buttons["report.unlockAd"].tap()
        let retry = app.alerts.buttons["report.unlockRetry"].firstMatch
        XCTAssertTrue(retry.waitForExistence(timeout: 6))
        XCTAssertFalse(app.buttons["report.savePhoto"].exists)
        retry.tap()
        XCTAssertTrue(anyElement("report.axis.EI").waitForExistence(timeout: 8))
        XCTAssertFalse(app.buttons["report.unlockAd"].exists)
        XCTAssertFalse(app.alerts.firstMatch.exists)
    }

    func testReportAdFailureRetryUnlocksInPlace() throws {
        app.launchArguments.append("-uiTestAdUnavailable")
        try completePresentAndPast()
        tapReportEntry(app.buttons["result.viewReport"], signal: "report.unlockAd")

        let unlockAd = app.buttons["report.unlockAd"]
        XCTAssertTrue(unlockAd.waitForExistence(timeout: 5))
        let timeline = anyElement("timeline.axis.EI")
        XCTAssertTrue(timeline.waitForExistence(timeout: 5))
        let timelineFrameBefore = timeline.frame

        unlockAd.tap()
        let retry = app.alerts.buttons["report.adRetry"].firstMatch
        XCTAssertTrue(retry.waitForExistence(timeout: 10), "ad failure prompt missing")
        XCTAssertTrue(app.alerts.staticTexts[try localized("ui.ad.unavailable")].exists)
        XCTAssertFalse(app.buttons["report.savePhoto"].exists, "report unlocked before grace retry")

        retry.tap()
        XCTAssertTrue(anyElement("report.unlocked").waitForExistence(timeout: 3), "unlock notice missing")
        XCTAssertTrue(anyElement("report.axis.EI").waitForExistence(timeout: 10), "grace unlock did not reveal report")
        XCTAssertFalse(app.buttons["report.unlockAd"].exists)
        let timelineFrameAfter = anyElement("timeline.axis.EI").frame
        XCTAssertEqual(timelineFrameBefore.minY, timelineFrameAfter.minY, accuracy: 4, "unlock reset the scroll position")
    }

    func testComparisonPaletteAcrossThreeContexts() throws {
        func capture(_ name: String) {
            let shot = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
            shot.name = name
            shot.lifetime = .keepAlways
            add(shot)
        }

        // The two non-present columns must match one another, including
        // the underline on E when compared with the present I.
        for comparison in ["ENTJ", "INTJ"] {
            app.launch()
            enterQuiz()
            for (index, type) in ["INTJ", comparison, comparison].enumerated() {
                try completeCurrentQuiz(type)
                XCTAssertTrue(app.staticTexts["result.\(type)"].waitForExistence(timeout: 5))
                if index < 2 { app.buttons["result.continueNext"].tap() }
            }
            tapReportEntry(app.buttons["result.viewReport"], signal: "report.unlockAd")
            XCTAssertTrue(anyElement("timeline.axis.EI").waitForExistence(timeout: 5))
            capture("palette-report-\(comparison)")
            app.buttons["report.close"].tap()
            app.buttons["result.back"].tap()
            for (context, type) in [("present", "INTJ"), ("past", comparison), ("social", comparison)] {
                let label = app.staticTexts["context.\(context).type"]
                XCTAssertTrue(label.waitForExistence(timeout: 5))
                XCTAssertEqual(label.label, type)
            }
            capture("palette-home-\(comparison)")
            app.terminate()
        }
    }

    func testReportEntryLockedPreviewAfterTwoContexts() throws {
        try completePresentAndPast()

        XCTAssertFalse(app.buttons["result.switchContext"].exists, "switch button must be removed")
        let viewReport = app.buttons["result.viewReport"]
        XCTAssertTrue(viewReport.waitForExistence(timeout: 5), "report entry missing on result")
        XCTAssertEqual(viewReport.label, try localized("ui.report.view"))
        tapReportEntry(viewReport, signal: "report.unlockAd")
        // Locked rows have no detail section to scroll to, so they are not buttons.
        XCTAssertTrue(anyElement("timeline.axis.EI").waitForExistence(timeout: 15), "timeline missing")
        XCTAssertFalse(app.buttons["timeline.axis.EI"].exists, "locked timeline row must not be a button")
        let unlockAd = app.buttons["report.unlockAd"]
        XCTAssertTrue(unlockAd.waitForExistence(timeout: 5), "unlock ad button missing")
        XCTAssertEqual(unlockAd.label, try localized("ui.report.unlockAd"))
        XCTAssertFalse(anyElement("report.axis.EI").exists, "axis detail must stay locked")
        XCTAssertFalse(app.buttons["report.savePhoto"].exists, "save photo hidden until unlocked")

        app.buttons["report.close"].tap()
        XCTAssertTrue(viewReport.waitForExistence(timeout: 5), "not back on result after closing report")

        relaunchWithoutReset()
        let pickerReport = app.buttons["context.viewReport"]
        XCTAssertTrue(pickerReport.waitForExistence(timeout: 5), "picker report entry missing")
        tapReportEntry(pickerReport, signal: "report.unlockAd")
        XCTAssertTrue(app.buttons["report.unlockAd"].waitForExistence(timeout: 5), "locked preview from picker missing")
    }

    func testReportSummaryComparesPastPresentThenAddsOthers() throws {
        try completePresentAndPast()
        tapReportEntry(app.buttons["result.viewReport"], signal: "report.unlockAd")

        let lead = anyElement("report.lead")
        XCTAssertTrue(lead.waitForExistence(timeout: 10), "2/3 summary missing")
        let timeline = anyElement("timeline.axis.EI")
        XCTAssertTrue(timeline.waitForExistence(timeout: 5), "timeline missing")
        XCTAssertLessThan(lead.frame.minY, timeline.frame.minY, "summary must precede the 4-axis chart")
        let twoContextSummary = lead.label
        XCTAssertTrue(twoContextSummary.contains("INTJ"), twoContextSummary)
        XCTAssertTrue(twoContextSummary.contains("ENTJ"), twoContextSummary)
        app.buttons["report.close"].tap()

        let continueNext = app.buttons["result.continueNext"]
        XCTAssertTrue(continueNext.waitForExistence(timeout: 5), "continue to third context missing")
        continueNext.tap()
        XCTAssertTrue(app.staticTexts["quiz.contextStep"].waitForExistence(timeout: 5), "third quiz did not start")
        try completeCurrentQuiz("INTJ")

        XCTAssertTrue(app.staticTexts["result.INTJ"].waitForExistence(timeout: 5), "third result missing")
        tapReportEntry(app.buttons["result.viewReport"], signal: "report.unlockAd")
        XCTAssertTrue(lead.waitForExistence(timeout: 10), "3/3 summary missing")
        let threeContextSummary = lead.label
        XCTAssertNotEqual(threeContextSummary, twoContextSummary)
        XCTAssertTrue(
            threeContextSummary.contains(twoContextSummary),
            "3/3 summary should extend the 2/3 summary: \(threeContextSummary)"
        )
    }

    func testResultActionHierarchyAcrossStages() throws {
        app.launch()
        enterQuiz()
        try completeCurrentQuiz("INTJ")
        let continueNext = app.buttons["result.continueNext"]
        let generate = app.buttons["result.generateCard"]
        let retake = app.buttons["result.retake"]
        XCTAssertTrue(continueNext.waitForExistence(timeout: 5), "1/3 primary continue missing")
        XCTAssertTrue(generate.exists, "1/3 card missing")
        XCTAssertTrue(retake.exists, "1/3 retake missing")
        XCTAssertFalse(app.buttons["result.viewReport"].exists, "1/3 report must wait for second context")
        XCTAssertLessThan(continueNext.frame.minY, generate.frame.minY, "1/3 continue must lead the actions")
        XCTAssertLessThan(generate.frame.minY, retake.frame.minY, "1/3 card must precede retake")

        continueNext.tap()
        XCTAssertTrue(app.staticTexts["quiz.contextStep"].waitForExistence(timeout: 5), "past quiz did not start")
        try completeCurrentQuiz("ENTJ")
        XCTAssertTrue(continueNext.waitForExistence(timeout: 5), "2/3 primary continue missing")
        let viewReport = app.buttons["result.viewReport"]
        XCTAssertTrue(viewReport.waitForExistence(timeout: 5), "2/3 preliminary report missing")
        XCTAssertLessThan(continueNext.frame.minY, viewReport.frame.minY, "2/3 continue must lead the actions")
        XCTAssertLessThan(viewReport.frame.minY, generate.frame.minY, "2/3 report must stay above card")

        continueNext.tap()
        XCTAssertTrue(app.staticTexts["quiz.contextStep"].waitForExistence(timeout: 5), "third quiz did not start")
        try completeCurrentQuiz("INTJ")
        XCTAssertTrue(app.staticTexts["result.INTJ"].waitForExistence(timeout: 5), "3/3 result missing")
        XCTAssertTrue(viewReport.waitForExistence(timeout: 5), "3/3 report missing")
        XCTAssertFalse(continueNext.exists, "3/3 must not offer another context")
        XCTAssertLessThan(viewReport.frame.minY, generate.frame.minY, "3/3 report must be the primary action")
        XCTAssertLessThan(generate.frame.minY, retake.frame.minY, "3/3 card must precede retake")
    }

    func testSameTypeReportUnlocksDedicatedAnalysis() throws {
        app.launch()
        enterQuiz()
        try completeCurrentQuiz("INTJ")
        let continueNext = app.buttons["result.continueNext"]
        XCTAssertTrue(continueNext.waitForExistence(timeout: 5), "continue to past missing")
        continueNext.tap()
        XCTAssertTrue(app.staticTexts["quiz.contextStep"].waitForExistence(timeout: 5), "past quiz did not start")
        try completeCurrentQuiz("INTJ")
        XCTAssertEqual(app.staticTexts["result.contextProgress"].label, try progressText(2))

        tapReportEntry(app.buttons["result.viewReport"], signal: "report.unlockAd")
        let lead = anyElement("report.lead")
        XCTAssertTrue(lead.waitForExistence(timeout: 10), "same-type summary missing")
        XCTAssertTrue(lead.label.contains("INTJ"), lead.label)
        XCTAssertFalse(anyElement("report.sameType").exists, "same-type analysis must wait for unlock")
        XCTAssertFalse(anyElement("report.timeNarrative").exists, "zero-change narrative must wait for unlock")
        let lockedSummary = lead.label
        app.buttons["report.close"].tap()

        app.terminate()
        app.launchArguments.removeAll { $0 == "-uiTestResetLocalData" }
        app.launchArguments.append("-uiTestUnlockAllReports")
        app.launch()
        tapReportEntry(app.buttons["context.viewReport"], signal: "report.sameType")
        let sameType = anyElement("report.sameType")
        XCTAssertTrue(sameType.waitForExistence(timeout: 10), "2/3 same-type analysis missing after unlock")
        XCTAssertTrue(sameType.label.contains("INTJ"), sameType.label)
        XCTAssertNotEqual(sameType.label, lockedSummary, "unlocked analysis must add new reading")
        app.buttons["report.close"].tap()

        let social = app.buttons["context.social.primary"]
        XCTAssertTrue(social.waitForExistence(timeout: 5), "third context entry missing")
        social.tap()
        XCTAssertTrue(app.staticTexts["quiz.contextStep"].waitForExistence(timeout: 5), "third quiz did not start")
        try completeCurrentQuiz("INTJ")
        tapReportEntry(app.buttons["result.viewReport"], signal: "report.perspective")
        XCTAssertTrue(anyElement("report.sameType").waitForExistence(timeout: 10), "3/3 same-type analysis missing after unlock")
        XCTAssertTrue(anyElement("report.perspective").waitForExistence(timeout: 10), "3/3 perspective missing")
    }

    func testDifferentTypeReportUnlocksAxisAndPerspective() throws {
        app.launchArguments.append("-uiTestUnlockAllReports")
        app.launch()
        enterQuiz()
        try completeCurrentQuiz("INTJ")
        let continueNext = app.buttons["result.continueNext"]
        XCTAssertTrue(continueNext.waitForExistence(timeout: 5), "continue to past missing")
        continueNext.tap()
        XCTAssertTrue(app.staticTexts["quiz.contextStep"].waitForExistence(timeout: 5), "past quiz did not start")
        try completeCurrentQuiz("ENTJ")
        tapReportEntry(app.buttons["result.viewReport"], signal: "report.axis.EI")
        XCTAssertTrue(anyElement("report.axis.EI").waitForExistence(timeout: 10), "2/3 different-type axis reading missing after unlock")
        XCTAssertFalse(anyElement("report.sameType").exists, "different types must not show same-type analysis")
        app.buttons["report.close"].tap()

        continueNext.tap()
        XCTAssertTrue(app.staticTexts["quiz.contextStep"].waitForExistence(timeout: 5), "third quiz did not start")
        try completeCurrentQuiz("ENFP")
        tapReportEntry(app.buttons["result.viewReport"], signal: "report.perspective")
        XCTAssertTrue(anyElement("report.axis.EI").waitForExistence(timeout: 10), "3/3 axis reading missing after unlock")
        XCTAssertTrue(anyElement("report.perspective").waitForExistence(timeout: 10), "3/3 perspective missing after unlock")
    }

    func testUnlockOthersStartsThirdQuiz() throws {
        try completePresentAndPast()
        relaunchWithoutReset()

        tapReportEntry(app.buttons["context.viewReport"], signal: "report.unlockAd")
        scrollReportUp(times: 2)
        let unlockOthers = app.buttons["timeline.unlockOthers"]
        XCTAssertTrue(unlockOthers.waitForExistence(timeout: 5), "unlock others prompt missing")
        unlockOthers.tap()

        XCTAssertTrue(
            app.staticTexts["quiz.contextStep"].waitForExistence(timeout: 5),
            "third quiz did not start from timeline prompt"
        )
        XCTAssertEqual(
            app.staticTexts["quiz.contextStep"].label,
            try stepText(3)
        )
    }

    func testUnlockedReportShowsAxisDetailAndSaveSection() throws {
        app.launchArguments.append("-uiTestUnlockAllReports")
        try completePresentAndPast()

        tapReportEntry(app.buttons["result.viewReport"], signal: "report.axis.EI")
        XCTAssertTrue(anyElement("report.axis.EI").waitForExistence(timeout: 15), "axis detail missing when unlocked")
        XCTAssertFalse(app.buttons["report.unlockAd"].exists)
        XCTAssertFalse(anyElement("report.perspective").exists, "perspective must wait for third context")

        // Unchanged axes have no detail section, so they must not be buttons.
        XCTAssertFalse(app.buttons["timeline.axis.SN"].exists, "unchanged axis must not render a dead button")

        // Dimension linkage: tapping the EI timeline row scrolls to its section.
        let timelineRow = app.buttons["timeline.axis.EI"]
        XCTAssertTrue(timelineRow.waitForExistence(timeout: 15), "timeline row missing")
        timelineRow.tap()
        let section = anyElement("report.axis.EI")
        XCTAssertTrue(section.waitForExistence(timeout: 5))
        let screen = app.windows.firstMatch.frame
        XCTAssertTrue(section.frame.minY >= screen.minY && section.frame.maxY <= screen.maxY + 1, "axis section not scrolled into view")

        scrollReportUp()
        XCTAssertTrue(app.buttons["report.savePhoto"].waitForExistence(timeout: 5), "save photo missing when unlocked")
    }

    func testRetakePromptAppearsAfterUnlockedReportViewed() throws {
        app.launchArguments.append("-uiTestUnlockAllReports")
        try completePresentAndPast()

        app.buttons["result.viewReport"].tap()
        XCTAssertTrue(anyElement("report.axis.EI").waitForExistence(timeout: 5))
        app.buttons["report.close"].tap()

        relaunchWithoutReset()
        app.buttons["context.present.secondary"].tap()
        let alert = app.alerts.firstMatch
        XCTAssertTrue(alert.waitForExistence(timeout: 10), "retake warning missing for unlocked viewer")
        XCTAssertTrue(alert.buttons[try localized("ui.report.retakeSave")].exists)
        XCTAssertTrue(alert.buttons[try localized("ui.report.retakeDirect")].exists)
        alert.buttons[try localized("ui.context.discard.cancel")].tap()
        XCTAssertTrue(app.staticTexts["context.progress"].waitForExistence(timeout: 5))
    }

    func testRetakeNoPromptWhenReportLocked() throws {
        try completePresentAndPast()

        app.buttons["result.viewReport"].tap()
        XCTAssertTrue(app.buttons["report.unlockAd"].waitForExistence(timeout: 5))
        app.buttons["report.close"].tap()

        relaunchWithoutReset()
        app.buttons["context.present.secondary"].tap()
        XCTAssertTrue(
            app.staticTexts["quiz.contextStep"].waitForExistence(timeout: 5),
            "retake quiz did not start directly"
        )
        XCTAssertFalse(app.alerts.firstMatch.waitForExistence(timeout: 2), "no retake prompt expected while locked")
    }

    func testAIPurchasePromptForFreeUser() throws {
        try completePresentAndPast()
        tapReportEntry(app.buttons["result.viewReport"], signal: "report.unlockAd")

        scrollReportUp(times: 2)
        let aiOpen = app.buttons["report.aiOpen"]
        XCTAssertTrue(aiOpen.waitForExistence(timeout: 10), "AI report entry missing")
        aiOpen.tap()

        let restore = app.buttons["pro.restore"]
        XCTAssertTrue(restore.waitForExistence(timeout: 15), "purchase sheet missing for free user")
        app.buttons["pro.close"].tap()
        XCTAssertTrue(aiOpen.waitForExistence(timeout: 10), "did not return to device report")
    }

    func testAIFormUnauthorizedWithForcePro() throws {
        app.launchArguments.append("-uiTestForcePro")
        try completePresentAndPast()
        tapReportEntry(app.buttons["result.viewReport"], signal: "report.axis.EI")

        scrollReportUp(times: 2)
        let aiOpen = app.buttons["report.aiOpen"]
        XCTAssertTrue(aiOpen.waitForExistence(timeout: 10), "AI report entry missing")
        aiOpen.tap()

        let generate = app.buttons["ai.form.generate"]
        XCTAssertTrue(generate.waitForExistence(timeout: 15), "AI form missing for pro user")
        generate.tap()

        let agree = app.buttons[try localized("ui.ai.consentAgree")]
        XCTAssertTrue(agree.waitForExistence(timeout: 10), "consent prompt missing")
        agree.tap()

        let unauthorized = app.staticTexts[try localized("ui.ai.unauthorized")]
        XCTAssertTrue(
            unauthorized.waitForExistence(timeout: 30),
            "expected unauthorized error for fake transaction"
        )
    }

    func testAIGenerateSuccessWithForceProAndDevKey() throws {
        let devKeyFile = "/private/var/folders/2s/1qg0pfd16jx9r04hfmj9gbp80000gn/T/opencode/ai-devkey.txt"
        let devKey = ProcessInfo.processInfo.environment["AI_REPORT_DEV_KEY"]
            ?? (try? String(contentsOfFile: devKeyFile, encoding: .utf8))?
                .trimmingCharacters(in: .whitespacesAndNewlines)
        guard let devKey, !devKey.isEmpty else {
            throw XCTSkip("AI_REPORT_DEV_KEY not available (env or local devkey file)")
        }
        app.launchArguments.append(contentsOf: ["-uiTestForcePro", "-uiTestAIReportDevKey", devKey])
        try completePresentAndPast()
        tapReportEntry(app.buttons["result.viewReport"], signal: "report.axis.EI")

        scrollReportUp(times: 2)
        let aiOpen = app.buttons["report.aiOpen"]
        XCTAssertTrue(aiOpen.waitForExistence(timeout: 10), "AI report entry missing")
        aiOpen.tap()

        let generate = app.buttons["ai.form.generate"]
        XCTAssertTrue(generate.waitForExistence(timeout: 15), "AI form missing")
        generate.tap()

        let agree = app.buttons[try localized("ui.ai.consentAgree")]
        XCTAssertTrue(agree.waitForExistence(timeout: 10), "consent prompt missing")
        agree.tap()

        XCTAssertTrue(
            anyElement("ai.report").waitForExistence(timeout: 120),
            "AI report page missing after generation"
        )
        XCTAssertTrue(app.buttons["ai.report.close"].waitForExistence(timeout: 10), "AI report close missing")
    }

    private func assertFits(
        _ element: XCUIElement,
        label expected: String,
        in app: XCUIApplication,
        _ message: String
    ) {
        XCTAssertTrue(element.waitForExistence(timeout: 5), "\(message): missing")
        XCTAssertEqual(element.label, expected, "\(message): text changed or truncated")
        let screen = app.windows.firstMatch.frame
        for _ in 0..<4 where element.frame.maxY > screen.maxY + 1 {
            app.scrollViews.firstMatch.swipeUp(velocity: .slow)
        }
        if element.elementType == .button {
            XCTAssertTrue(element.isHittable, "\(message): not tappable")
        }
        let frame = element.frame
        XCTAssertGreaterThan(frame.width, 0, "\(message): zero width")
        XCTAssertGreaterThan(frame.height, 0, "\(message): zero height")
        XCTAssertGreaterThanOrEqual(frame.minX, screen.minX - 1, "\(message): clipped left")
        XCTAssertLessThanOrEqual(frame.maxX, screen.maxX + 1, "\(message): clipped right")
        XCTAssertGreaterThanOrEqual(frame.minY, screen.minY - 1, "\(message): clipped top")
        XCTAssertLessThanOrEqual(frame.maxY, screen.maxY + 1, "\(message): clipped bottom")
    }

    private func value(_ key: String, locale: String) -> String {
        if let value = try? localized(key, locale: locale) {
            return value
        }
        if let fallback = try? localized(key, locale: "en") {
            return fallback
        }
        return key
    }

    private func localized(_ key: String, locale: String? = nil) throws -> String {
        let json = try JSONSerialization.jsonObject(
            with: Data(contentsOf: catalogURL)
        ) as? [String: Any]
        let entry = (json?["strings"] as? [String: Any])?[key] as? [String: Any]
        let localization = (entry?["localizations"] as? [String: Any])?[locale ?? self.locale] as? [String: Any]
        let unit = localization?["stringUnit"] as? [String: Any]
        guard let value = unit?["value"] as? String else {
            throw MissingLocalization(key: key, locale: locale ?? self.locale!)
        }
        return value
    }
}

private struct MissingLocalization: Error {
    let key: String
    let locale: String
}

private struct QuizTreeFixture: Decodable {
    let root: String
    let nodes: [Node]
    let types: [Result]

    struct Node: Decodable {
        let id: String
        let questionKey: String
        let options: [Option]
    }

    struct Option: Decodable {
        let labelKey: String
        let next: String
    }

    struct Result: Decodable {
        let id: String
        let titleKey: String
        let textKey: String
        let analysisKey: String
    }

    func node(id: String) -> Node? {
        nodes.first { $0.id == id }
    }

    /// Option indices from root to any node or result id.
    func path(to id: String) -> [Int]? {
        var queue: [(String, [Int])] = [(root, [])]
        while !queue.isEmpty {
            let (current, path) = queue.removeFirst()
            if current == id { return path }
            guard let node = node(id: current) else { continue }
            for (index, option) in node.options.enumerated() {
                queue.append((option.next, path + [index]))
            }
        }
        return nil
    }
}
