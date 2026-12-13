import SwiftUI
import UIKit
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
    static let reportEnabledLocales: Set<String> = ["zh-Hant"]

    let tree: QuizTree?
    private let store: LocalDataStore
    var loadError: String?
    var screen: Screen = .picker
    var results = ContextResults()
    var active: ActiveQuiz?
    var resultSnapshot: ResultSnapshot?
    var pendingStart: Context?
    var hasPlayedIntro = UserDefaults.standard.bool(forKey: LocalDataStore.Key.contextIntroPlayed) {
        didSet {
            UserDefaults.standard.set(hasPlayedIntro, forKey: LocalDataStore.Key.contextIntroPlayed)
        }
    }

    var hasViewedReport: Bool {
        get { store.loadHasViewedReport() }
        set { store.saveHasViewedReport(newValue) }
    }

    var isReportEnabled: Bool {
        guard let locale = Bundle.main.preferredLocalizations.first else { return false }
        return Self.reportEnabledLocales.contains(locale)
    }

    init() {
        let store = LocalDataStore()
        self.store = store

        #if DEBUG
        if ProcessInfo.processInfo.arguments.contains("-uiTestResetLocalData") {
            store.resetAll()
            hasPlayedIntro = false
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

        results = store.loadContextResults()

        if let progress = store.loadQuizProgress(),
           let tree,
           !tree.isResult(progress.currentID),
           tree.node(id: progress.currentID) != nil,
           let engine = try? QuizEngine(tree: tree, startingAt: progress.currentID) {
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

        begin(context)
        return true
    }

    func resume() {
        guard active != nil else { return }
        resultSnapshot = nil
        screen = .quiz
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
            store.clearQuizProgress()
            resultSnapshot = ResultSnapshot(
                context: active.context,
                result: result,
                completedCount: results.completedCount
            )
            self.active = nil
            screen = .result
        } else {
            store.saveQuizProgress(
                QuizProgress(context: active.context, currentID: active.engine.currentID)
            )
        }

        return true
    }

    func isUnlocked(_ typeID: String) -> Bool {
        store.loadUnlockedTypes().contains(typeID)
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
    @State private var store = StoreManager()
    @State private var showPurchase = false
    @State private var rewardService = RewardService()
    @State private var generatedCard: UIImage?
    @State private var showCard = false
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
                        if showsBanner {
                            AdBannerView(adUnitID: AdMobConfig.bannerUnitID)
                                .frame(height: AdMobConfig.bannerHeight)
                        }
                    }
                lightDot(in: proxy.size)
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
        .task { await store.start() }
        .sheet(isPresented: $showPurchase) {
            PurchaseView(store: store) { showPurchase = false }
        }
        .sheet(isPresented: $showCard) {
            if let image = generatedCard {
                CardView(
                    image: image,
                    onSave: { saveCard(image) },
                    onClose: { showCard = false }
                )
            }
        }
    }

    /// Banner only on quiz/result, never on the picker (welcome) screen.
    private var showsBanner: Bool {
        !store.isPro && (model.screen == .quiz || model.screen == .result)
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
                    .foregroundStyle(.secondary)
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
                        model.retake(context)
                    }
                )

            case .quiz:
                if let active = model.active {
                    QuizView(
                        engine: active.engine,
                        context: active.context,
                        step: model.step(for: active.context),
                        back: {
                            model.backToPicker()
                        },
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
                        switchContext: {
                            model.switchContext()
                        },
                        retake: {
                            model.retake(snapshot.context)
                        },
                        openPurchase: {
                            showPurchase = true
                        },
                        generateCard: {
                            generateCard()
                        },
                        isUnlocked: model.isUnlocked(snapshot.result.id)
                    )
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

    private func generateCard() {
        guard let snapshot = model.resultSnapshot else { return }
        let typeID = snapshot.result.id
        if store.isPro || model.isUnlocked(typeID) {
            presentCard()
            return
        }
        Task { @MainActor in
            await rewardService.loadAdIfNeeded()
            rewardService.showAd(
                onReward: {
                    model.unlock(typeID)
                    presentCard()
                },
                onFailure: {
                    // Grace unlock after two consecutive ad failures.
                    model.unlock(typeID)
                    presentCard()
                }
            )
        }
    }

    private func presentCard() {
        guard let snapshot = model.resultSnapshot else { return }
        generatedCard = CardRenderer.render(
            typeID: snapshot.result.id,
            title: ContextCopy.string(snapshot.result.titleKey),
            text: ContextCopy.string(snapshot.result.textKey),
            context: ContextCopy.string(snapshot.context.titleKey)
        )
        showCard = true
    }

    private func saveCard(_ image: UIImage) {
        UIImageWriteToSavedPhotosAlbum(image, nil, nil, nil)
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
                .fill(Color.yellow)
                .frame(width: 10, height: 10)
                .shadow(color: Color.yellow.opacity(0.65), radius: 9)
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

#Preview("zh-Hant") {
    ContentView()
        .environment(\.locale, Locale(identifier: "zh-Hant"))
}

#Preview("en") {
    ContentView()
        .environment(\.locale, Locale(identifier: "en"))
}
