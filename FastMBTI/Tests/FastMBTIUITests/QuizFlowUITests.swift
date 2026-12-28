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
                tap("context.adPrivacy")
                tap("Consent")
                tap("context.adPrivacy")
                tap("Do not consent")
            } else {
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
        XCTAssertTrue(retry.waitForExistence(timeout: 20))
        XCTAssertGreaterThanOrEqual(Date().timeIntervalSince(start), 15)
        XCTAssertTrue(app.alerts.buttons[try localized("ui.cancel")].exists)
        retry.tap()
        XCTAssertTrue(app.buttons["card.save"].waitForExistence(timeout: 18))
    }

    func testGenerateCardShowsMasterArtwork() throws {
        app.launchArguments.append("-uiTestForcePro")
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
        let saveExists = save.waitForExistence(timeout: 30)
        let shot = XCTAttachment(image: XCUIScreen.main.screenshot().image)
        shot.name = "generated-card-INTJ"
        shot.lifetime = .keepAlways
        add(shot)
        XCTAssertTrue(saveExists, "generated card sheet missing (Worker /artwork load)")

        save.tap()
        let savedText = app.staticTexts[try localized("ui.card.saved")]
        let savedExists = savedText.waitForExistence(timeout: 15)
        let savedShot = XCTAttachment(image: XCUIScreen.main.screenshot().image)
        savedShot.name = "generated-card-saved"
        savedShot.lifetime = .keepAlways
        add(savedShot)
        XCTAssertTrue(savedExists, "saved confirmation missing after Save to Photos")
    }

    /// en / zh-Hant with Dynamic Type `AccessibilityXL` as the concrete proxy
    /// for the spec's "button +30%, title +40%" expansion check.
    func testExpansionInTwoLocales() throws {
        for current in ["en", "zh-Hant"] {
            let expanded = XCUIApplication()
            expanded.launchArguments = Self.arguments(for: current) + [
                "-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityXL"
            ]
            expanded.launch()
            enterQuiz(in: expanded)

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
                expanded.buttons["option.\(index)"].tap()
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
                expanded.buttons["option.\(index)"].tap()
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
