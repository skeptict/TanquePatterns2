import SwiftUI
import Observation

struct AppRootView: View {
    @Bindable var viewModel: PatternStudioViewModel

    init(viewModel: PatternStudioViewModel) {
        self.viewModel = viewModel
    }

    var body: some View {
        VStack(spacing: 0) {
            TransportBar(viewModel: viewModel)

            Rectangle()
                .fill(viewModel.theme.border)
                .frame(height: 1)

            HStack(spacing: 0) {
                InspectorSidebar(viewModel: viewModel)
                    .frame(width: 320)

                Rectangle()
                    .fill(viewModel.theme.border)
                    .frame(width: 1)

                PatternViewportView(viewModel: viewModel)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
        }
        .background(viewModel.theme.background.ignoresSafeArea())
        .alert(
            "Operation Failed",
            isPresented: Binding(
                get: { viewModel.errorMessage != nil },
                set: { isPresented in
                    if !isPresented {
                        viewModel.errorMessage = nil
                    }
                }
            )
        ) {
            Button("Dismiss", role: .cancel) {
                viewModel.errorMessage = nil
            }
        } message: {
            Text(viewModel.errorMessage ?? "")
        }
    }
}
