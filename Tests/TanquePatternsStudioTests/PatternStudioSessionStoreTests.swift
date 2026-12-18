import Foundation
import Testing
@testable import TanquePatternsStudio
import ConstructionKit

@Test("session store saves and loads a session round trip")
func sessionStoreRoundTrip() throws {
    let directory = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString, isDirectory: true)
    let store = PatternStudioSessionStore(baseDirectory: directory)
    let url = directory.appendingPathComponent("Session.json")
    let session = PatternStudioSession(
        selectedPattern: .tenfoldRosette,
        currentStep: 3,
        showsGuides: false,
        showsAnnotations: true,
        zoomScale: 2.5,
        panX: 18,
        panY: -12
    )

    try store.save(session, to: url)
    let loaded = try store.load(from: url)

    #expect(loaded == session)
}

@Test("session store preserves parametric hexagon settings")
func sessionStorePreservesHexagonSettings() throws {
    let directory = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString, isDirectory: true)
    let store = PatternStudioSessionStore(baseDirectory: directory)
    let url = directory.appendingPathComponent("Hexagon Session.json")
    let session = PatternStudioSession(
        mode: .parametric,
        repeatUnit: .hexagon,
        contactAngle: 34.5,
        selectedPattern: .eightPointStar,
        currentStep: 1,
        showsGuides: true,
        showsAnnotations: false,
        zoomScale: 1.25,
        panX: -8,
        panY: 16
    )

    try store.save(session, to: url)
    let loaded = try store.load(from: url)

    #expect(loaded.mode == .parametric)
    #expect(loaded.repeatUnit == .hexagon)
    #expect(loaded.contactAngle == 34.5)
    #expect(loaded == session)
}

@MainActor
@Test("view model switches to hexagon repeat unit")
func viewModelSwitchesToHexagonRepeatUnit() throws {
    let directory = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString, isDirectory: true)
    let store = PatternStudioSessionStore(baseDirectory: directory)
    let viewModel = PatternStudioViewModel(sessionStore: store)

    viewModel.setRepeatUnit(.hexagon)

    #expect(viewModel.repeatUnit == .hexagon)
    #expect(viewModel.contactAngle == ParametricPatternEngine.defaultHexagonContactAngle)
    #expect(viewModel.activeConstructionResult.entities.contains(where: { $0.role == .finalPattern }))
}

@MainActor
@Test("view model restores the autosaved session on initialization")
func viewModelRestoresSession() throws {
    let directory = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString, isDirectory: true)
    let store = PatternStudioSessionStore(baseDirectory: directory)
    let session = PatternStudioSession(
        selectedPattern: .sixPointHexagram,
        currentStep: 2,
        showsGuides: false,
        showsAnnotations: false,
        zoomScale: 1.75,
        panX: 30,
        panY: -24
    )
    try store.save(session, to: store.lastSessionURL)

    let viewModel = PatternStudioViewModel(sessionStore: store)

    #expect(viewModel.selectedPattern == .sixPointHexagram)
    #expect(viewModel.currentStep == 2)
    #expect(viewModel.showsGuides == false)
    #expect(viewModel.showsAnnotations == false)
    #expect(viewModel.zoomScale == 1.75)
    #expect(viewModel.panOffset.width == 30)
    #expect(viewModel.panOffset.height == -24)
}
