import SwiftUI
import Observation
import RenderingKit

struct PatternViewportView: View {
    @Bindable var viewModel: PatternStudioViewModel

    @State private var transientPan = CGSize.zero
    @State private var transientZoom = 1.0

    var body: some View {
        let zoom = viewModel.zoomScale * transientZoom
        let pan = viewModel.panOffset + transientPan

        PatternCanvas(
            result: viewModel.activeConstructionResult,
            currentStep: viewModel.activeCurrentStep,
            highlightedEntityIDs: viewModel.highlightedEntityIDs,
            showsGuides: viewModel.showsGuides,
            showsAnnotations: viewModel.showsAnnotations,
            zoom: zoom,
            pan: pan,
            theme: viewModel.theme
        )
        .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 24, style: .continuous)
                .stroke(viewModel.theme.border, lineWidth: 1)
        )
        .padding(22)
        .gesture(dragGesture.simultaneously(with: magnificationGesture))
    }

    private var dragGesture: some Gesture {
        DragGesture()
            .onChanged { value in
                transientPan = value.translation
            }
            .onEnded { value in
                viewModel.commitPan(value.translation)
                transientPan = .zero
            }
    }

    private var magnificationGesture: some Gesture {
        MagnificationGesture()
            .onChanged { value in
                transientZoom = value
            }
            .onEnded { value in
                viewModel.commitZoom(value)
                transientZoom = 1
            }
    }
}

private func + (lhs: CGSize, rhs: CGSize) -> CGSize {
    CGSize(width: lhs.width + rhs.width, height: lhs.height + rhs.height)
}
