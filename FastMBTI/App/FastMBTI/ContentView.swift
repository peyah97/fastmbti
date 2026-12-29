import SwiftUI
import UIKit
import Photos
import WidgetKit
import FastMBTICore

enum Screen: Equatable {
    case picker
    case quiz
    case result
}

struct ActiveQuiz {
    let context: Context
    var engine: QuizEngine
}

struct ResultSnapshot {
    let context: Context
    let result: ResultType
    let completedCount: Int
}

enum DotStage: Equatable {
    case hidden
    case picker(Context)
    case quiz
    case result
}

@MainActor
@Observable
final class AppModel {
    static let reportEnabledLocales: Set<String> = ["zh-Hant", "en"]

    let tree: QuizTree?
    private let store: LocalDataStore
    var loadError: String?
    var screen: Screen = .picker
    var results = ContextResults()
    var unlockedReports: Set<String> = []
    var active: ActiveQuiz?
    var resultSnapshot: ResultSnapshot?
    var pendingStart: Context?
    var hasPlayedIntro = UserDefaults.standard.bool(forKey: LocalDataStore.Key.contextIntroPlayed) {
        didSet {
            UserDefaults.standard.set(hasPlayedIntro, forKey: LocalDataStore.Key.contextIntroPlayed)
        }
    }

    /// In-app language (persisted in App Group so the widget follows it).
    var appLanguage: AppLanguage = AppLanguageStore.current() {
        didSet {
            AppLanguageStore.set(appLanguage)
            ContextCopy.locale = appLanguage.locale
            WidgetTimelineRefresh.reload(for: .present)
        }
    }

    var hasViewedReport: Bool {
        get { store.loadHasViewedReport() }
        set { store.saveHasViewedReport(newValue) }
    }

    var isReportEnabled: Bool {
        Self.reportEnabledLocales.contains(appLanguage.rawValue)
    }

    init() {
        let store = LocalDataStore()
        self.store = store

        #if DEBUG
        if ProcessInfo.processInfo.arguments.contains("-uiTestResetLocalData") {
            store.resetAll()
            if let language = UserDefaults.standard.stringArray(forKey: "AppleLanguages")?.first,
               let selected = AppLanguage(rawValue: language) {
                AppLanguageStore.set(selected)
                appLanguage = selected
            }
            hasPlayedIntro = false
        }
        if ProcessInfo.processInfo.arguments.contains("-uiTestUnlockAllReports") {
            store.saveUnlockedReports(["*"])
        }
        #endif
        store.prepareForLaunch()

        do {
            tree = try QuizTree.load()
            loadError = nil
        } catch {
            tree = nil
            loadError = error.localizedDescription
        }

        ContextCopy.locale = appLanguage.locale
        results = store.loadContextResults()
        if let present = results[.present],
           QuoteCycle.restorePresentIfNeeded(present, defaults: QuoteCycle.sharedDefaults()) {
            WidgetTimelineRefresh.reload(for: .present)
        }
        unlockedReports = store.loadUnlockedReports()

        if let progress = store.loadQuizProgress(),
           let tree,
           let engine = try? QuizEngine(tree: tree, restoring: progress) {
            active = ActiveQuiz(context: progress.context, engine: engine)
            screen = .quiz
        } else {
            store.clearQuizProgress()
        }
    }

    var completedCount: Int {
        results.completedCount
    }

    var nextFocus: Context? {
        if let active {
            return active.context
        }
        return Context.allCases.first { results[$0] == nil }
    }

    func result(for context: Context) -> ResultType? {
        guard let typeID = results[context]?.typeID else { return nil }
        return tree?.result(id: typeID)
    }

    /// Nil means this run is a retake, so the UI shows "Retake" instead of n/3.
    func step(for context: Context) -> Int? {
        guard results[context] == nil else { return nil }
        return min(completedCount + 1, 3)
    }

    @discardableResult
    func start(_ context: Context) -> Bool {
        guard tree != nil else { return false }

        if let active {
            if active.context == context {
                resultSnapshot = nil
                screen = .quiz
                return true
            }
            pendingStart = context
            return false
        }

        guard canStart(context) else { return false }

        begin(context)
        return true
    }

    /// Sequential gate: an unfinished context opens only after every earlier
    /// context in `allCases` order is completed. Retakes always allowed.
    func canStart(_ context: Context) -> Bool {
        guard results[context] == nil else { return true }
        guard let index = Context.allCases.firstIndex(of: context) else { return false }
        return Context.allCases[..<index].allSatisfy { results[$0] != nil }
    }

    func resume() {
        guard active != nil else { return }
        resultSnapshot = nil
        screen = .quiz
    }

    /// Fallback-widget tap (`fastmbti://`) lands on the picker; any
    /// in-flight quiz stays resumable from there.
    func showPickerFromWidgetLink() {
        resultSnapshot = nil
        screen = .picker
    }

    func restartActive(_ context: Context) {
        guard active?.context == context else { return }
        begin(context)
    }

    func retake(_ context: Context) {
        if let active, active.context != context {
            pendingStart = context
        } else {
            begin(context)
        }
    }

    @discardableResult
    func answer(_ index: Int) -> Bool {
        guard var active else { return false }

        guard (try? active.engine.answer(optionAt: index)) != nil else {
            return false
        }
        self.active = active

        if active.engine.isFinished, let result = active.engine.currentResult {
            results.record(result.id, for: active.context)
            store.saveContextResults(results)
            QuoteCycle.record(typeID: result.id, context: active.context, defaults: QuoteCycle.sharedDefaults())
            WidgetTimelineRefresh.reload(for: active.context)
            store.clearQuizProgress()
            resultSnapshot = ResultSnapshot(
                context: active.context,
                result: result,
                completedCount: results.completedCount
            )
            self.active = nil
            screen = .result
        } else {
            saveProgress(active)
        }

        return true
    }

    private func saveProgress(_ quiz: ActiveQuiz) {
        store.saveQuizProgress(QuizProgress(context: quiz.context, currentID: quiz.engine.currentID,
                                            path: quiz.engine.path))
    }

    func previousQuestion() {
        guard var active, active.engine.canGoBack else { return }
        active.engine.previousQuestion()
        self.active = active
        saveProgress(active)
    }

    func isUnlocked(_ typeID: String) -> Bool {
        store.loadUnlockedTypes().contains(typeID)
    }

    static func reportUnlockKey(past: String, present: String) -> String {
        "\(past.uppercased())-\(present.uppercased())"
    }

    func isReportUnlocked(past: String, present: String) -> Bool {
        #if DEBUG
        // "*" is a UI-test-only wildcard (see DEBUG launch args in init).
        if unlockedReports.contains("*") { return true }
        #endif
        return unlockedReports.contains(Self.reportUnlockKey(past: past, present: present))
    }

    func unlockReport(past: String, present: String) {
        unlockedReports.insert(Self.reportUnlockKey(past: past, present: present))
        store.saveUnlockedReports(unlockedReports)
    }

    /// One unlocked type covers every output path (save / Wallet).
    func unlock(_ typeID: String) {
        var types = store.loadUnlockedTypes()
        types.insert(typeID)
        store.saveUnlockedTypes(types)
    }

    func showResult(for context: Context) {
        guard let result = result(for: context) else { return }
        resultSnapshot = ResultSnapshot(
            context: context,
            result: result,
            completedCount: results.completedCount
        )
        screen = .result
    }

    func backToPicker() {
        screen = .picker
    }

    func switchContext() {
        screen = .picker
    }

    func discardAndStart() {
        guard let context = pendingStart else { return }
        pendingStart = nil
        active = nil
        begin(context)
    }

    func cancelPending() {
        pendingStart = nil
    }

    private func begin(_ context: Context) {
        guard let tree, let engine = try? QuizEngine(tree: tree) else { return }
        store.clearQuizProgress()
        active = ActiveQuiz(context: context, engine: engine)
        resultSnapshot = nil
        screen = .quiz
    }
}

struct ContentView: View {
    @State private var model = AppModel()
    @StateObject private var store = StoreManager()
    @State private var rewardService = RewardService()

    // Single sheet slot: stacking multiple .sheet modifiers on one view is
    // unreliable in SwiftUI (only one presents, selection is undefined).
    private enum PresentedSheet: Identifiable {
        case purchase
        case card(UIImage)
        case report(Report)
        case widgetGuide
        var id: String {
            switch self {
            case .purchase: return "purchase"
            case .card: return "card"
            case .report: return "report"
            case .widgetGuide: return "widgetGuide"
            }
        }
    }

    @State private var presentedSheet: PresentedSheet?
    @State private var isUnlockingReport = false
    @State private var reportAdTimedOut = false
    @State private var reportAdAlertMessage: String?
    @State private var pendingRetake: Context?
    @State private var showPhotoDeniedAlert = false
    @State private var showPhotoFailedAlert = false
    @State private var cardErrorMessage: String?
    @State private var isLoadingCard = false
    @State private var cardWaitID: UUID?
    @State private var cardWaitTask: Task<Void, Never>?
    @State private var cardTimedOut = false
    #if DEBUG
    @State private var simulateSlowCard = ProcessInfo.processInfo.arguments.contains("-uiTestSlowFirstCard")
    #endif
    @State private var artworkPrefetchTask: Task<Result<UIImage, ArtworkLoadError>, Never>?
    @State private var artworkPrefetchCombo: String?
    @State private var photoAlertContinuation: (() -> Void)?
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    @State private var dotStage: DotStage = .hidden
    @State private var dotPulse = false
    @State private var routeFrames: [Context: CGRect] = [:]
    @State private var resultTypeFrame: CGRect = .null
    @State private var introCancelled = false

    private var motionDisabled: Bool {
        #if DEBUG
        if ProcessInfo.processInfo.arguments.contains("-uiTestDisableAnimations") {
            return true
        }
        #endif
        return reduceMotion
    }

    var body: some View {
        GeometryReader { proxy in
            ZStack {
                content
                    .safeAreaInset(edge: .bottom) {
                        if usesTestBanner {
                            Text(verbatim: "Test banner")
                                .frame(maxWidth: .infinity)
                                .frame(height: AdMobConfig.bannerHeight)
                                .background(.gray.opacity(0.2))
                                .accessibilityIdentifier("test.banner")
                        } else if showsBanner {
                            AdBannerView(adUnitID: AdMobConfig.bannerUnitID)
                                .id(AdConsent.shared.revision)
                                .frame(height: AdMobConfig.bannerHeight)
                        }
                    }
                    .allowsHitTesting(!isLoadingCard)
                    .accessibilityHidden(isLoadingCard)
                lightDot(in: proxy.size)
                if isLoadingCard {
                    VStack(spacing: 20) {
                        ProgressView()
                            .controlSize(.large)
                            .tint(PaperTheme.accent)
                            .accessibilityLabel(ContextCopy.string("ui.card.generating"))
                            .accessibilityIdentifier("card.spinner")
                        Text(ContextCopy.string("ui.card.generating"))
                            .font(.headline)
                            .foregroundStyle(PaperTheme.ink)
                            .accessibilityIdentifier("card.loading")
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .background(PaperTheme.canvas.ignoresSafeArea())
                    .task(id: cardWaitID) {
                        guard let id = cardWaitID else { return }
                        do { try await Task.sleep(for: .seconds(45)) } catch { return }
                        guard cardWaitID == id else { return }
                        cardWaitTask?.cancel()
                        cardWaitTask = nil
                        cardWaitID = nil
                        artworkPrefetchTask?.cancel()
                        artworkPrefetchTask = nil
                        isLoadingCard = false
                        cardTimedOut = true
                    }
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .coordinateSpace(name: "root")
            .onPreferenceChange(RouteNodeFrameKey.self) { frames in
                routeFrames = frames
                guard model.screen == .picker else { return }

                if !model.hasPlayedIntro,
                   model.results.completedCount == 0,
                   model.active == nil,
                   frames.count == Context.allCases.count {
                    Task { await playIntro() }
                } else if dotStage == .hidden {
                    moveDotToPickerFocus()
                }
            }
            .onPreferenceChange(ResultTypeFrameKey.self) { frame in
                resultTypeFrame = frame
                if model.screen == .result, dotStage == .result {
                    setDot(.result, animated: false)
                }
            }
            .task(id: model.screen) {
                await screenChanged()
            }
            .onOpenURL { _ in
                model.showPickerFromWidgetLink()
            }
            .environment(\.locale, model.appLanguage.locale)
            .alert(
                Text(ContextCopy.string("ui.context.discard.title")),
                isPresented: discardAlertBinding,
                presenting: model.pendingStart
            ) { _ in
                Button(ContextCopy.string("ui.context.discard.confirm"), role: .destructive) {
                    model.discardAndStart()
                }
                Button(ContextCopy.string("ui.context.discard.cancel"), role: .cancel) {
                    model.cancelPending()
                }
            } message: { context in
                let unfinished = model.active?.context ?? context
                Text(
                    String(
                        format: ContextCopy.string("ui.context.discard.message"),
                        ContextCopy.string(unfinished.titleKey)
                    )
                )
            }
        }
        .paperScreen()
        .task { await store.start() }
        .task(id: store.isPro) {
            if !store.isPro { await AdConsent.shared.updateOnce() }
        }
        .sheet(item: $presentedSheet, onDismiss: { cancelReportAdWait() }) { sheet in
            switch sheet {
            case .purchase:
                PurchaseView(store: store) { presentedSheet = nil }
            case .card(let image):
                CardView(
                    image: image,
                    onClose: { presentedSheet = nil },
                    onAddToWallet: { name in
                        await WalletService.addPass(combo: walletCombo(), name: name)
                    }
                )
                .onAppear { isLoadingCard = false }
            case .report(let report):
                    DeviceReportView(
                        report: report,
                        isUnlocked: store.isPro || model.isReportUnlocked(past: report.past, present: report.present),
                        isUnlocking: isUnlockingReport,
                        store: store,
                        onUnlockAd: { unlockReportViaAd() },
                        onSavePhoto: { saveReportPhoto() },
                        onClose: {
                            cancelReportAdWait()
                            presentedSheet = nil
                        },
                        onStartOthers: {
                            cancelReportAdWait()
                            presentedSheet = nil
                            _ = model.start(.social)
                        }
                    )
                    // Photo alerts must attach inside the sheet: an alert on
                    // the covered root view does not present over the sheet.
                    .reportPhotoAlerts(
                        denied: sheetPhotoDeniedAlertBinding,
                        failed: sheetPhotoFailedAlertBinding
                    )
                    .reportUnlockAlerts(
                        timedOut: $reportAdTimedOut,
                        failure: $reportAdAlertMessage,
                        onRetry: { unlockReportViaAd() }
                    )
            case .widgetGuide:
                WidgetGuideView { presentedSheet = nil }
            }
        }
        .alert(
            Text(ContextCopy.string("ui.report.retakeWarning")),
            isPresented: retakeAlertBinding,
            presenting: pendingRetake
        ) { context in
            Button(ContextCopy.string("ui.report.retakeSave")) {
                pendingRetake = nil
                saveReportPhoto(retakeContext: context)
            }
            Button(ContextCopy.string("ui.report.retakeDirect"), role: .destructive) {
                pendingRetake = nil
                model.retake(context)
            }
            Button(ContextCopy.string("ui.context.discard.cancel"), role: .cancel) {
                pendingRetake = nil
            }
        }
        .reportPhotoAlerts(
            denied: photoDeniedAlertBinding,
            failed: photoFailedAlertBinding
        )
        .alert(ContextCopy.string("ui.card.timeout"), isPresented: $cardTimedOut) {
            Button(ContextCopy.string("ui.retry")) { generateCard() }
                .accessibilityIdentifier("card.retry")
            Button(ContextCopy.string("ui.cancel"), role: .cancel) {}
        }
        .alert(ContextCopy.string("ui.card.title"), isPresented: Binding(
            get: { cardErrorMessage != nil },
            set: { if !$0 { cardErrorMessage = nil } }
        )) {
            Button(ContextCopy.string("ui.close"), role: .cancel) {}
        } message: {
            Text(cardErrorMessage ?? "")
        }
        .onChange(of: showPhotoDeniedAlert) { _, presented in
            guard !presented else { return }
            let continuation = photoAlertContinuation
            photoAlertContinuation = nil
            continuation?()
        }
    }

    private var retakeAlertBinding: Binding<Bool> {
        Binding(
            get: { pendingRetake != nil },
            set: { isPresented in
                if !isPresented { pendingRetake = nil }
            }
        )
    }

    private var sheetIsReport: Bool {
        if case .report = presentedSheet { return true }
        return false
    }

    // Root bindings are gated off while the report sheet is up (the sheet's
    // own copies present instead), and vice versa.
    private var photoDeniedAlertBinding: Binding<Bool> {
        Binding(get: { showPhotoDeniedAlert && !sheetIsReport }, set: { showPhotoDeniedAlert = $0 })
    }

    private var photoFailedAlertBinding: Binding<Bool> {
        Binding(get: { showPhotoFailedAlert && !sheetIsReport }, set: { showPhotoFailedAlert = $0 })
    }

    private var sheetPhotoDeniedAlertBinding: Binding<Bool> {
        Binding(get: { showPhotoDeniedAlert && sheetIsReport }, set: { showPhotoDeniedAlert = $0 })
    }

    private var sheetPhotoFailedAlertBinding: Binding<Bool> {
        Binding(get: { showPhotoFailedAlert && sheetIsReport }, set: { showPhotoFailedAlert = $0 })
    }

    /// Delay photo alerts that follow the retake alert so the second alert
    /// is not presented while the first is still dismissing (SwiftUI drops it).
    private func presentPhotoAlert(denied: Bool, delayedForRetake: Bool) {
        if delayedForRetake {
            Task { @MainActor in
                try? await Task.sleep(nanoseconds: 450_000_000)
                if denied { self.showPhotoDeniedAlert = true } else { self.showPhotoFailedAlert = true }
            }
        } else if denied {
            showPhotoDeniedAlert = true
        } else {
            showPhotoFailedAlert = true
        }
    }

    private var usesTestBanner: Bool {
        #if DEBUG
        ProcessInfo.processInfo.arguments.contains("-uiTestBannerLayout") &&
            (model.screen == .quiz || model.screen == .result)
        #else
        false
        #endif
    }

    /// Banner only on quiz/result, never on the picker (welcome) screen.
    private var showsBanner: Bool {
        !store.isPro && AdConsent.shared.canRequestAds &&
            (model.screen == .quiz || model.screen == .result)
    }

    private var discardAlertBinding: Binding<Bool> {
        Binding(
            get: { model.pendingStart != nil },
            set: { isPresented in
                if !isPresented {
                    model.cancelPending()
                }
            }
        )
    }

    @ViewBuilder
    private var content: some View {
        if let loadError = model.loadError {
            VStack(spacing: 12) {
                Text(ContextCopy.string("ui.context.load_error"))
                    .font(.headline)
                Text(loadError)
                    .font(.footnote)
                    .foregroundStyle(PaperTheme.muted)
                    .multilineTextAlignment(.center)
            }
            .padding()
        } else if model.tree == nil {
            ProgressView()
        } else {
            switch model.screen {
            case .picker:
                ContextPicker(
                    model: model,
                    onStart: { context in
                        startFromPicker(context)
                    },
                    onContinue: { _ in
                        model.resume()
                    },
                    onRestart: { context in
                        model.restartActive(context)
                    },
                    onViewResult: { context in
                        model.showResult(for: context)
                    },
                    onRetake: { context in
                        requestRetake(context)
                    },
                    onViewReport: {
                        openDeviceReport()
                    },
                    onOpenWidgetGuide: {
                        presentedSheet = .widgetGuide
                    }
                )
                .task { startArtworkPrefetch() }

            case .quiz:
                if let active = model.active {
                    QuizView(
                        engine: active.engine,
                        context: active.context,
                        step: model.step(for: active.context),
                        home: model.backToPicker,
                        previous: model.previousQuestion,
                        answer: { index in
                            handleAnswer(index)
                        }
                    )
                }

            case .result:
                if let snapshot = model.resultSnapshot {
                    ResultView(
                        result: snapshot.result,
                        context: snapshot.context,
                        completedCount: snapshot.completedCount,
                        store: store,
                        nextContext: nextIncomplete(after: snapshot.context),
                        onContinue: {
                            if let next = nextIncomplete(after: snapshot.context) {
                                _ = model.start(next)
                            }
                        },
                        showsReport: snapshot.completedCount >= 2 && model.isReportEnabled,
                        onViewReport: {
                            openDeviceReport()
                        },
                        retake: {
                            requestRetake(snapshot.context)
                        },
                        openPurchase: {
                            presentedSheet = .purchase
                        },
                        generateCard: {
                            generateCard()
                        },
                        isUnlocked: model.isUnlocked(snapshot.result.id),
                        onBack: { model.backToPicker() }
                    )
                    .task { startArtworkPrefetch() }
                }
            }
        }
    }

    private func startFromPicker(_ context: Context) {
        introCancelled = true

        if let active = model.active, active.context != context {
            _ = model.start(context)
            return
        }

        guard !motionDisabled, routeFrames[context] != nil else {
            _ = model.start(context)
            return
        }

        setDot(.picker(context))
        Task { @MainActor in
            try? await Task.sleep(nanoseconds: 120_000_000)
            _ = model.start(context)
        }
    }

    private func handleAnswer(_ index: Int) {
        guard model.answer(index) else { return }
        pulseDot()
    }

    /// Fetches (once per combo) the artwork backing the generated card,
    /// starting when the result screen appears so it is usually ready
    /// by the time the user taps Generate.
    private func artworkTask() -> Task<Result<UIImage, ArtworkLoadError>, Never> {
        let combo = walletCombo()
        if artworkPrefetchCombo == combo, let task = artworkPrefetchTask {
            return task
        }
        let task = Task<Result<UIImage, ArtworkLoadError>, Never> {
            #if DEBUG
            // Isolate the timeout/retry test from the live artwork service.
            if (ProcessInfo.processInfo.arguments.contains("-uiTestSlowFirstCard") ||
                ProcessInfo.processInfo.arguments.contains("-uiTestAdTimeout")),
               let fixture = UIImage(systemName: "photo") {
                if simulateSlowCard {
                    simulateSlowCard = false
                    do { try await Task.sleep(for: .seconds(60)) }
                    catch { return .failure(.networkUnavailable) }
                }
                return .success(fixture)
            }
            #endif
            return await WalletService.artworkImage(combo: combo)
        }
        artworkPrefetchCombo = combo
        artworkPrefetchTask = task
        return task
    }

    private func startArtworkPrefetch() {
        guard !walletCombo().isEmpty else { return }
        _ = artworkTask()
    }

    private func generateCard() {
        guard !isLoadingCard, let snapshot = model.resultSnapshot else { return }
        let combo = walletCombo()
        guard !combo.isEmpty else { return }
        isLoadingCard = true
        let prefetchTask = artworkTask()
        let typeID = snapshot.result.id
        let title = ContextCopy.string(snapshot.result.titleKey)
        let showCard = {
            presentCard(combo: combo, prefetched: prefetchTask, typeID: typeID, title: title)
        }
        if store.isPro || model.isUnlocked(typeID) {
            showCard()
            return
        }
        rewardService.request { outcome in
            switch outcome {
            case .rewarded, .graceUnlock:
                model.unlock(typeID)
                showCard()
            case .timedOut:
                isLoadingCard = false
                cardTimedOut = true
            case .unavailable:
                isLoadingCard = false
                cardErrorMessage = ContextCopy.string("ui.ad.unavailable")
            case .cancelled:
                isLoadingCard = false
            }
        }
    }

    private func presentCard(
        combo: String,
        prefetched: Task<Result<UIImage, ArtworkLoadError>, Never>,
        typeID: String,
        title: String
    ) {
        cardWaitID = UUID()
        cardWaitTask = Task { @MainActor in
            // Start after ad dismissal so time behind the ad never counts.
            #if DEBUG
            let revealDelay = ProcessInfo.processInfo.arguments.contains("-uiTestSlowCardReveal")
                ? 4000 : 1200
            #else
            let revealDelay = 1200
            #endif
            let revealTime = ContinuousClock.now.advanced(by: .milliseconds(revealDelay))
            var result = await prefetched.value
            guard !Task.isCancelled else { return }
            // Stage-3 (triple) combo artwork is not uploaded yet (B7 staged
            // plan); fall back to the present-context single artwork so the
            // generated card still presents. Wallet add keeps the full combo.
            if case .failure(.notReady) = result,
               combo.split(separator: "-").count > 2,
               let presentType = model.results[.present]?.typeID {
                result = await WalletService.artworkImage(combo: presentType)
            }
            guard !Task.isCancelled else { return }
            cardWaitID = nil
            cardWaitTask = nil
            switch result {
            case .success(let image):
                let cardImage = CardRenderer.renderGeneratedCard(
                    artwork: image,
                    typeID: typeID,
                    title: title
                )
                try? await Task.sleep(until: revealTime, clock: .continuous)
                presentedSheet = .card(cardImage)
            case .failure(let error):
                isLoadingCard = false
                artworkPrefetchTask = nil
                let key: String
                switch error {
                case .notReady: key = "ui.wallet.notReady"
                case .networkUnavailable: key = "ui.wallet.networkError"
                case .failed: key = "ui.wallet.failed"
                }
                cardErrorMessage = ContextCopy.string(key)
            }
        }
    }

    /// Wallet combo in test order (present-past-social), completed only.
    private func walletCombo() -> String {
        [Context.present, .past, .social]
            .compactMap { model.results[$0]?.typeID }
            .joined(separator: "-")
    }

    private func nextIncomplete(after context: Context) -> Context? {
        guard let index = Context.allCases.firstIndex(of: context) else { return nil }
        return Context.allCases[(index + 1)...].first { model.results[$0] == nil }
    }

    private func currentReport() -> Report? {
        guard let past = model.results[.past]?.typeID,
              let present = model.results[.present]?.typeID else { return nil }
        let others = model.results[.social]?.typeID
        let locale = model.appLanguage.rawValue
        return try? ReportEngine.generate(past: past, present: present, others: others, localeIdentifier: locale)
    }

    private func openDeviceReport() {
        guard model.isReportEnabled, let report = currentReport() else { return }
        cancelReportAdWait()
        model.hasViewedReport = true
        // Yield one runloop turn so the sheet presentation is not coalesced
        // with the result-screen dot animation transaction (which dropped
        // presentations when tapped inside that window).
        Task { @MainActor in
            await Task.yield()
            presentedSheet = .report(report)
        }
    }

    private func unlockReportViaAd() {
        guard case .report(let report) = presentedSheet else { return }
        guard store.isPro == false, !isUnlockingReport else { return }

        isUnlockingReport = true
        reportAdAlertMessage = nil
        rewardService.request { outcome in
            isUnlockingReport = false
            switch outcome {
            case .rewarded, .graceUnlock:
                model.unlockReport(past: report.past, present: report.present)
            case .timedOut:
                reportAdTimedOut = true
            case .cancelled:
                reportAdAlertMessage = ContextCopy.string("ui.ad.no_reward")
            case .unavailable:
                reportAdAlertMessage = ContextCopy.string("ui.ad.unavailable")
            }
        }
    }

    private func cancelReportAdWait() {
        if isUnlockingReport { rewardService.cancelLoad() }
        isUnlockingReport = false
        reportAdTimedOut = false
        reportAdAlertMessage = nil
    }

    /// Silent save (no CardView interstitial): success or permission denial
    /// continues a pending retake; other write failures cancel it.
    private func saveReportPhoto(retakeContext: Context? = nil) {
        guard let report = currentReport() else { return }
        let image = CardRenderer.renderReport(
            report: report,
            isUnlocked: store.isPro || model.isReportUnlocked(past: report.past, present: report.present)
        )
        // PHAsset creation from UIImage ignores any file name, so no temp
        // file is written (the previous write leaked one file per save).

        PHPhotoLibrary.requestAuthorization(for: .readWrite) { status in
            Task { @MainActor in
                switch status {
                case .authorized, .limited:
                    PHPhotoLibrary.shared().performChanges({
                        PHAssetChangeRequest.creationRequestForAsset(from: image)
                    }) { success, _ in
                        Task { @MainActor in
                            if success {
                                if let retakeContext { model.retake(retakeContext) }
                            } else {
                                photoAlertContinuation = nil
                                presentPhotoAlert(denied: false, delayedForRetake: retakeContext != nil)
                            }
                        }
                    }
                default:
                    photoAlertContinuation = retakeContext.map { context in
                        { [model] in model.retake(context) }
                    }
                    presentPhotoAlert(denied: true, delayedForRetake: retakeContext != nil)
                }
            }
        }
    }

    private func requestRetake(_ context: Context) {
        let pairUnlocked: Bool = {
            guard let past = model.results[.past]?.typeID,
                  let present = model.results[.present]?.typeID else { return false }
            return model.isReportUnlocked(past: past, present: present)
        }()
        guard model.hasViewedReport,
              store.isPro || pairUnlocked,
              model.results[context] != nil,
              model.completedCount >= 2 else {
            model.retake(context)
            return
        }
        pendingRetake = context
    }

    @MainActor
    private func screenChanged() async {
        switch model.screen {
        case .picker:
            if !model.hasPlayedIntro,
               model.results.completedCount == 0,
               model.active == nil,
               routeFrames.count == Context.allCases.count {
                await playIntro()
            } else {
                moveDotToPickerFocus()
            }

        case .quiz:
            resultTypeFrame = .null
            setDot(.quiz)

        case .result:
            if resultTypeFrame.isNull {
                try? await Task.sleep(nanoseconds: 80_000_000)
            }
            setDot(.result)
            try? await Task.sleep(nanoseconds: 550_000_000)
            if model.screen == .result {
                setDot(.hidden)
            }
        }
    }

    @MainActor
    private func playIntro() async {
        guard !model.hasPlayedIntro,
              model.screen == .picker,
              model.results.completedCount == 0,
              model.active == nil,
              routeFrames.count == Context.allCases.count else {
            return
        }

        model.hasPlayedIntro = true

        guard !motionDisabled else {
            moveDotToPickerFocus()
            return
        }

        for context in Context.allCases {
            guard model.screen == .picker, !introCancelled else { return }
            withAnimation(.easeInOut(duration: 0.3)) {
                dotStage = .picker(context)
            }
            try? await Task.sleep(nanoseconds: 320_000_000)
        }

        guard model.screen == .picker, !introCancelled else { return }
        withAnimation(.easeInOut(duration: 0.3)) {
            dotStage = .picker(model.nextFocus ?? .past)
        }
    }

    @MainActor
    private func moveDotToPickerFocus() {
        guard model.screen == .picker, !routeFrames.isEmpty else { return }
        let focus = model.nextFocus ?? .social
        guard routeFrames[focus] != nil else { return }
        setDot(.picker(focus))
    }

    @MainActor
    private func setDot(_ stage: DotStage, animated: Bool = true) {
        if animated && !motionDisabled {
            withAnimation(.easeInOut(duration: 0.45)) {
                dotStage = stage
            }
        } else {
            dotStage = stage
        }
    }

    private func pulseDot() {
        guard !motionDisabled else { return }

        withAnimation(.spring(response: 0.22, dampingFraction: 0.55)) {
            dotPulse = true
        }

        Task { @MainActor in
            try? await Task.sleep(nanoseconds: 180_000_000)
            withAnimation(.easeOut(duration: 0.2)) {
                dotPulse = false
            }
        }
    }

    @ViewBuilder
    private func lightDot(in size: CGSize) -> some View {
        if let point = dotPoint(in: size) {
            Circle()
                .fill(PaperTheme.accent)
                .frame(width: 10, height: 10)
                .shadow(color: PaperTheme.accent.opacity(0.4), radius: 9)
                .scaleEffect(dotPulse ? 1.35 : 1)
                .position(point)
                .allowsHitTesting(false)
                .accessibilityHidden(true)
                .transition(.opacity)
        }
    }

    private func dotPoint(in size: CGSize) -> CGPoint? {
        switch dotStage {
        case .hidden:
            return nil

        case .picker(let context):
            guard let frame = routeFrames[context] else { return nil }
            return CGPoint(x: frame.midX, y: frame.midY)

        case .quiz:
            return CGPoint(x: size.width / 2, y: 14)

        case .result:
            if !resultTypeFrame.isNull {
                return CGPoint(x: resultTypeFrame.midX, y: resultTypeFrame.minY - 10)
            }
            return CGPoint(x: size.width / 2, y: size.height * 0.24)
        }
    }
}

private extension View {
    /// Photo denied/failed alerts shared by the root view and the report
    /// sheet (bindings are gated so only one copy presents at a time).
    func reportPhotoAlerts(denied: Binding<Bool>, failed: Binding<Bool>) -> some View {
        self
            .alert(
                Text(ContextCopy.string("ui.report.savePhoto")),
                isPresented: denied
            ) {
                Button(ContextCopy.string("ui.report.openSettings")) {
                    if let url = URL(string: UIApplication.openSettingsURLString) {
                        UIApplication.shared.open(url)
                    }
                }
                Button(ContextCopy.string("ui.close"), role: .cancel) {}
            } message: {
                Text(ContextCopy.string("ui.report.photoDenied"))
            }
            .alert(
                Text(ContextCopy.string("ui.report.savePhoto")),
                isPresented: failed
            ) {
                Button(ContextCopy.string("ui.close"), role: .cancel) {}
            } message: {
                Text(ContextCopy.string("ui.report.photoFailed"))
            }
    }

    /// Report-sheet alerts for rewarded-ad loading: 15s timeout and per-failure
    /// retry prompt (grace unlock still fires on the second consecutive miss).
    func reportUnlockAlerts(
        timedOut: Binding<Bool>,
        failure: Binding<String?>,
        onRetry: @escaping () -> Void
    ) -> some View {
        self
            .alert(
                Text(ContextCopy.string("ui.report.unlockTimeout")),
                isPresented: timedOut
            ) {
                Button(ContextCopy.string("ui.retry")) { onRetry() }
                    .accessibilityIdentifier("report.unlockRetry")
                Button(ContextCopy.string("ui.cancel"), role: .cancel) {}
            }
            .alert(
                Text(ContextCopy.string("ui.ad.failedTitle")),
                isPresented: Binding(
                    get: { failure.wrappedValue != nil },
                    set: { if !$0 { failure.wrappedValue = nil } }
                )
            ) {
                Button(ContextCopy.string("ui.retry")) {
                    failure.wrappedValue = nil
                    onRetry()
                }
                .accessibilityIdentifier("report.adRetry")
                Button(ContextCopy.string("ui.cancel"), role: .cancel) {
                    failure.wrappedValue = nil
                }
            } message: {
                Text(failure.wrappedValue ?? "")
            }
    }
}

#Preview("zh-Hant") {
    ContentView()
        .environment(\.locale, Locale(identifier: "zh-Hant"))
}

#Preview("en") {
    ContentView()
        .environment(\.locale, Locale(identifier: "en"))
}
