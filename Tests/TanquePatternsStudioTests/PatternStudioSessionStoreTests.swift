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
