import SwiftUI
import Observation

public struct TanquePatternsStudioScene: Scene {
    @State private var viewModel = PatternStudioViewModel()

    public init() {}

    public var body: some Scene {
        WindowGroup("TanquePatterns 2") {
            AppRootView(viewModel: viewModel)
                .preferredColorScheme(.dark)
        }
        .defaultSize(width: 1480, height: 920)
        .windowStyle(.hiddenTitleBar)
        .commands {
            PatternStudioCommands(viewModel: viewModel)
        }
    }
}

private struct PatternStudioCommands: Commands {
    @Bindable var viewModel: PatternStudioViewModel

    var body: some Commands {
        CommandGroup(after: .newItem) {
            Button("New Session") {
                viewModel.newSession()
            }
            .keyboardShortcut("n", modifiers: [.command, .shift])

            Button("Open Session…") {
                viewModel.openSession()
            }
            .keyboardShortcut("o", modifiers: [.command])

            Divider()

            Button("Save Session") {
                viewModel.saveSession()
            }
            .keyboardShortcut("s", modifiers: [.command])

            Button("Save Session As…") {
                viewModel.saveSessionAs()
            }
            .keyboardShortcut("s", modifiers: [.command, .shift])
        }

        CommandMenu("Export") {
            Button("Export PNG") {
                viewModel.exportCurrentImage()
            }
            .keyboardShortcut("e", modifiers: [.command])

            Button("Export SVG") {
                viewModel.exportCurrentSVG()
            }
            .keyboardShortcut("e", modifiers: [.command, .shift])
        }
    }
}
