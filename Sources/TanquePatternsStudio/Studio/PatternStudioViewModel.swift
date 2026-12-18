import SwiftUI
import AppKit
import Observation
import UniformTypeIdentifiers
import ConstructionKit
import RenderingKit

enum StudioMode: String, CaseIterable, Codable, Sendable {
    case parametric = "Parametric"
    case educational = "Educational"
}

@MainActor
@Observable
final class PatternStudioViewModel {
    let theme: TanqueTheme
    let exportService: PatternExportService
    let sessionStore: PatternStudioSessionStore

    // Parametric mode state
    var mode: StudioMode = .parametric
    var repeatUnit: RepeatUnitType = .square
    var contactAngle: Double = ParametricPatternEngine.defaultContactAngle
    private(set) var parametricResult: ParametricPatternResult = .empty

    // Educational mode state
    var selectedPattern: PatternDefinition
    var construction: ConstructionResult
    var currentStep: Int

    var showsGuides = true
    var showsAnnotations = true
    var zoomScale = 1.0
    var panOffset = CGSize.zero
    var errorMessage: String?
    var currentSessionURL: URL?

    // Canvas data source — switches between parametric and educational
    var activeConstructionResult: ConstructionResult {
        switch mode {
        case .parametric: parametricResult.asConstructionResult()
        case .educational: construction
        }
    }

    var activeCurrentStep: Int {
        switch mode {
        case .parametric: 1
        case .educational: currentStep
        }
    }

    @ObservationIgnored
    private var playbackTask: Task<Void, Never>?
    @ObservationIgnored
    private var autosaveTask: Task<Void, Never>?
    @ObservationIgnored
    private var suppressAutosave = false

    init(
        theme: TanqueTheme = .obsidian,
        exportService: PatternExportService = PatternExportService(),
        sessionStore: PatternStudioSessionStore = PatternStudioSessionStore()
    ) {
        self.theme = theme
        self.exportService = exportService
        self.sessionStore = sessionStore
        self.selectedPattern = .eightPointStar
        self.construction = Self.placeholderResult
        self.currentStep = 0

        rebuildConstruction(resetViewport: false, autosaveAfterRebuild: false)
        recomputeParametric()
        restoreLastSessionIfAvailable()
    }

    deinit {
        playbackTask?.cancel()
        autosaveTask?.cancel()
    }

    var stepCount: Int {
        construction.steps.count
    }

    var availablePatterns: [PatternDefinition] {
        PatternDefinition.allCases
    }

    var currentStepRecord: ConstructionStepRecord? {
        construction.step(at: currentStep)
    }

    var isPlaying: Bool {
        playbackTask != nil
    }

    var highlightedEntityIDs: Set<String> {
        guard mode == .educational else { return [] }
        return Set(currentStepRecord?.focusEntityIDs ?? [])
    }

    var sessionDisplayName: String {
        currentSessionURL?.lastPathComponent ?? "Untitled Session"
    }

    func setMode(_ newMode: StudioMode) {
        mode = newMode
        scheduleAutosave()
    }

    func setContactAngle(_ degrees: Double) {
        let range = repeatUnit.contactAngleRange
        contactAngle = max(range.lowerBound, min(range.upperBound, degrees))
        recomputeParametric()
        scheduleAutosave()
    }

    func setRepeatUnit(_ unit: RepeatUnitType) {
        repeatUnit = unit
        contactAngle = unit.defaultContactAngle
        recomputeParametric()
        scheduleAutosave()
    }

    func selectPattern(_ pattern: PatternDefinition) {
        guard selectedPattern != pattern else {
            return
        }

        selectedPattern = pattern
        rebuildConstruction(resetViewport: true)
    }

    func goToStep(_ step: Int) {
        currentStep = min(max(step, 0), stepCount)
        if currentStep == stepCount {
            stopPlayback()
        }
        scheduleAutosave()
    }

    func rewind() {
        stopPlayback()
        currentStep = 0
        scheduleAutosave()
    }

    func stepBackward() {
        stopPlayback()
        currentStep = max(currentStep - 1, 0)
        scheduleAutosave()
    }

    func stepForward() {
        stopPlayback()
        currentStep = min(currentStep + 1, stepCount)
        scheduleAutosave()
    }

    func togglePlayback() {
        isPlaying ? stopPlayback() : startPlayback()
    }

    func resetView() {
        zoomScale = 1
        panOffset = .zero
        scheduleAutosave()
    }

    func commitPan(_ offset: CGSize) {
        panOffset.width += offset.width
        panOffset.height += offset.height
        scheduleAutosave()
    }

    func commitZoom(_ zoomFactor: Double) {
        zoomScale = min(max(zoomScale * zoomFactor, 0.5), 12)
        scheduleAutosave()
    }

    func setShowsGuides(_ showsGuides: Bool) {
        self.showsGuides = showsGuides
        scheduleAutosave()
    }

    func setShowsAnnotations(_ showsAnnotations: Bool) {
        self.showsAnnotations = showsAnnotations
        scheduleAutosave()
    }

    func newSession() {
        applySession(
            PatternStudioSession(
                selectedPattern: .eightPointStar,
                currentStep: nil,
                showsGuides: true,
                showsAnnotations: true,
                zoomScale: 1,
                panX: 0,
                panY: 0
            ),
            currentSessionURL: nil
        )
        scheduleAutosave()
    }

    func openSession() {
        let panel = NSOpenPanel()
        panel.title = "Open Session"
        panel.allowedContentTypes = [.json]
        panel.allowsMultipleSelection = false

        guard panel.runModal() == .OK, let url = panel.url else {
            return
        }

        do {
            let session = try sessionStore.load(from: url)
            applySession(session, currentSessionURL: url)
            scheduleAutosave()
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    func saveSession() {
        guard let currentSessionURL else {
            saveSessionAs()
            return
        }

        persistSession(to: currentSessionURL)
    }

    func saveSessionAs() {
        let panel = NSSavePanel()
        panel.title = "Save Session"
        panel.nameFieldStringValue = suggestedSessionName
        panel.allowedContentTypes = [.json]

        guard panel.runModal() == .OK, let url = panel.url else {
            return
        }

        currentSessionURL = url
        persistSession(to: url)
    }

    func exportCurrentImage() {
        let result = activeConstructionResult
        let step = activeCurrentStep
        let slug = exportSlug
        let showsGuides = showsGuides
        let showsAnnotations = showsAnnotations
        let theme = theme

        Task {
            do {
                try await exportService.exportPNG(
                    result: result,
                    slug: slug,
                    step: step,
                    showsGuides: showsGuides,
                    showsAnnotations: showsAnnotations,
                    theme: theme
                )
            } catch {
                errorMessage = error.localizedDescription
            }
        }
    }

    func exportCurrentSVG() {
        let result = activeConstructionResult
        let step = activeCurrentStep
        let slug = exportSlug
        let showsGuides = showsGuides
        let showsAnnotations = showsAnnotations
        let theme = theme

        Task {
            do {
                try await exportService.exportSVG(
                    result: result,
                    slug: slug,
                    step: step,
                    showsGuides: showsGuides,
                    showsAnnotations: showsAnnotations,
                    theme: theme
                )
            } catch {
                errorMessage = error.localizedDescription
            }
        }
    }

    /// Filename slug for the current export — mode-aware.
    private var exportSlug: String {
        switch mode {
        case .parametric:
            let angleDeg = Int(contactAngle.rounded())
            return "tanquepatterns2-\(repeatUnit.rawValue)-\(angleDeg)deg"
        case .educational:
            return "\(selectedPattern.exportSlug)-step-\(max(currentStep, 1))"
        }
    }

    private func recomputeParametric() {
        parametricResult = ParametricPatternEngine.build(
            repeatUnit: repeatUnit,
            contactAngle: contactAngle
        )
    }

    private func rebuildConstruction(resetViewport: Bool, autosaveAfterRebuild: Bool = true) {
        stopPlayback()

        do {
            construction = try selectedPattern.makeSequence(radius: 1).build()
            currentStep = construction.steps.count
            errorMessage = nil
            if resetViewport {
                zoomScale = 1
                panOffset = .zero
            }
            if autosaveAfterRebuild {
                scheduleAutosave()
            }
        } catch {
            construction = Self.placeholderResult
            currentStep = 0
            errorMessage = error.localizedDescription
        }
    }

    private func startPlayback() {
        guard stepCount > 0 else {
            return
        }

        if currentStep >= stepCount {
            currentStep = 0
        }

        playbackTask?.cancel()
        playbackTask = Task { [weak self] in
            while !Task.isCancelled {
                try? await Task.sleep(for: .seconds(1.1))
                guard let self else {
                    return
                }

                await MainActor.run {
                    if self.currentStep >= self.stepCount {
                        self.stopPlayback()
                    } else {
                        self.currentStep += 1
                    }
                }
            }
        }
    }

    private func stopPlayback() {
        playbackTask?.cancel()
        playbackTask = nil
    }

    private func restoreLastSessionIfAvailable() {
        guard let session = try? sessionStore.load(from: sessionStore.lastSessionURL) else {
            return
        }

        applySession(session, currentSessionURL: nil)
    }

    private func applySession(_ session: PatternStudioSession, currentSessionURL: URL?) {
        performWithoutAutosave {
            mode = session.mode ?? .parametric
            repeatUnit = session.repeatUnit ?? .square
            contactAngle = session.contactAngle ?? ParametricPatternEngine.defaultContactAngle
            selectedPattern = session.selectedPattern
            rebuildConstruction(resetViewport: false, autosaveAfterRebuild: false)
            recomputeParametric()
            showsGuides = session.showsGuides
            showsAnnotations = session.showsAnnotations
            zoomScale = min(max(session.zoomScale, 0.5), 12)
            panOffset = CGSize(width: session.panX, height: session.panY)
            self.currentSessionURL = currentSessionURL
            currentStep = min(max(session.currentStep ?? stepCount, 0), stepCount)
        }
    }

    private func sessionSnapshot() -> PatternStudioSession {
        PatternStudioSession(
            mode: mode,
            repeatUnit: repeatUnit,
            contactAngle: contactAngle,
            selectedPattern: selectedPattern,
            currentStep: currentStep,
            showsGuides: showsGuides,
            showsAnnotations: showsAnnotations,
            zoomScale: zoomScale,
            panX: panOffset.width,
            panY: panOffset.height
        )
    }

    private func persistSession(to url: URL) {
        do {
            let snapshot = sessionSnapshot()
            try sessionStore.save(snapshot, to: url)
            try sessionStore.save(snapshot, to: sessionStore.lastSessionURL)
            errorMessage = nil
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    private func scheduleAutosave() {
        guard !suppressAutosave else {
            return
        }

        let snapshot = sessionSnapshot()
        let currentSessionURL = currentSessionURL
        let sessionStore = sessionStore

        autosaveTask?.cancel()
        autosaveTask = Task {
            try? await Task.sleep(for: .milliseconds(350))
            guard !Task.isCancelled else {
                return
            }

            do {
                try sessionStore.save(snapshot, to: sessionStore.lastSessionURL)
                if let currentSessionURL {
                    try sessionStore.save(snapshot, to: currentSessionURL)
                }
            } catch {
                await MainActor.run {
                    self.errorMessage = error.localizedDescription
                }
            }
        }
    }

    private func performWithoutAutosave(_ body: () -> Void) {
        suppressAutosave = true
        body()
        suppressAutosave = false
    }

    private var suggestedSessionName: String {
        "\(selectedPattern.exportSlug)-session.json"
    }

    private static let placeholderResult = ConstructionResult(
        title: "Construction Failure",
        summary: "The requested pattern failed to initialize.",
        steps: [],
        entities: [],
        bounds: .zero,
        snapTargets: [],
        annotations: []
    )
}
