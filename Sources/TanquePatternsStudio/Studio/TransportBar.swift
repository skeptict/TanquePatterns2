import SwiftUI
import Observation

struct TransportBar: View {
    @Bindable var viewModel: PatternStudioViewModel

    var body: some View {
        HStack(spacing: 18) {
            // Title + mode-sensitive summary
            VStack(alignment: .leading, spacing: 4) {
                Text("TanquePatterns 2")
                    .font(.system(size: 24, weight: .semibold, design: .serif))
                    .foregroundStyle(viewModel.theme.gold)

                Group {
                    switch viewModel.mode {
                    case .parametric:
                        Text("\(viewModel.repeatUnit.symmetryLabel) PARAMETRIC — \(viewModel.repeatUnit.title) Grid")
                    case .educational:
                        Text(viewModel.construction.summary)
                            .lineLimit(2)
                    }
                }
                .font(.system(size: 11, weight: .medium, design: .monospaced))
                .foregroundStyle(viewModel.theme.frost.opacity(0.7))

                Text(viewModel.sessionDisplayName.uppercased())
                    .font(.system(size: 10, weight: .semibold, design: .monospaced))
                    .foregroundStyle(viewModel.theme.frost.opacity(0.48))
                    .lineLimit(1)
            }

            Spacer(minLength: 24)

            // Mode-conditional primary controls
            switch viewModel.mode {
            case .parametric:
                parametricControls
            case .educational:
                educationalControls
            }

            // Shared visibility + export controls
            HStack(spacing: 10) {
                toggleChip("Guides", isOn: viewModel.showsGuides) {
                    viewModel.setShowsGuides(!viewModel.showsGuides)
                }
                toggleChip("Overlay", isOn: viewModel.showsAnnotations) {
                    viewModel.setShowsAnnotations(!viewModel.showsAnnotations)
                }
                commandButton("Reset View", action: viewModel.resetView)
                commandButton("Export SVG", action: viewModel.exportCurrentSVG)
                commandButton("Export PNG", action: viewModel.exportCurrentImage)
            }
        }
        .padding(.horizontal, 24)
        .padding(.vertical, 18)
        .background(viewModel.theme.chrome)
    }

    // MARK: Parametric controls

    private var parametricControls: some View {
        let range = viewModel.repeatUnit.contactAngleRange

        return VStack(alignment: .leading, spacing: 8) {
            Slider(
                value: Binding(
                    get: { viewModel.contactAngle },
                    set: { viewModel.setContactAngle($0) }
                ),
                in: range
            )
            .tint(viewModel.theme.gold)

            HStack {
                Text(angleLabel)
                Spacer()
                Text(zoomLabel)
            }
            .font(.system(size: 11, weight: .medium, design: .monospaced))
            .foregroundStyle(viewModel.theme.frost.opacity(0.72))
        }
        .frame(width: 300)
    }

    // MARK: Educational controls

    private var educationalControls: some View {
        HStack(spacing: 18) {
            HStack(spacing: 10) {
                chromeButton(systemName: "backward.end.fill", action: viewModel.rewind)
                chromeButton(systemName: "chevron.left", action: viewModel.stepBackward)
                chromeButton(systemName: viewModel.isPlaying ? "pause.fill" : "play.fill", action: viewModel.togglePlayback)
                chromeButton(systemName: "chevron.right", action: viewModel.stepForward)
            }

            VStack(alignment: .leading, spacing: 8) {
                Slider(
                    value: Binding(
                        get: { Double(viewModel.currentStep) },
                        set: { viewModel.goToStep(Int($0.rounded())) }
                    ),
                    in: 0...Double(max(viewModel.stepCount, 1)),
                    step: 1
                )
                .tint(viewModel.theme.gold)

                HStack {
                    Text(stepLabel)
                    Spacer()
                    Text(zoomLabel)
                }
                .font(.system(size: 11, weight: .medium, design: .monospaced))
                .foregroundStyle(viewModel.theme.frost.opacity(0.72))
            }
            .frame(width: 300)
        }
    }

    // MARK: Labels

    private var angleLabel: String {
        String(format: "θ = %.1f°", viewModel.contactAngle)
    }

    private var stepLabel: String {
        String(format: "STEP %02d / %02d", viewModel.currentStep, viewModel.stepCount)
    }

    private var zoomLabel: String {
        String(format: "ZOOM %.2fx", viewModel.zoomScale)
    }

    // MARK: Component builders

    private func chromeButton(systemName: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: systemName)
                .font(.system(size: 13, weight: .medium))
                .foregroundStyle(viewModel.theme.gold)
                .frame(width: 34, height: 34)
                .background(
                    RoundedRectangle(cornerRadius: 10, style: .continuous)
                        .fill(viewModel.theme.panel)
                        .stroke(viewModel.theme.border, lineWidth: 1)
                )
                .contentShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
        }
        .buttonStyle(.plain)
    }

    private func commandButton(_ title: String, action: @escaping () -> Void) -> some View {
        Button(title, action: action)
            .buttonStyle(.plain)
            .font(.system(size: 11, weight: .semibold, design: .monospaced))
            .foregroundStyle(viewModel.theme.frost.opacity(0.88))
            .padding(.horizontal, 14)
            .padding(.vertical, 10)
            .background(
                RoundedRectangle(cornerRadius: 11, style: .continuous)
                    .fill(viewModel.theme.panel)
                    .stroke(viewModel.theme.border, lineWidth: 1)
            )
            .contentShape(RoundedRectangle(cornerRadius: 11, style: .continuous))
    }

    private func toggleChip(_ label: String, isOn: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(label)
                .font(.system(size: 11, weight: .semibold, design: .monospaced))
                .foregroundStyle(isOn ? viewModel.theme.gold : viewModel.theme.frost.opacity(0.65))
                .padding(.horizontal, 14)
                .padding(.vertical, 10)
                .background(
                    RoundedRectangle(cornerRadius: 11, style: .continuous)
                        .fill(isOn ? viewModel.theme.gold.opacity(0.14) : viewModel.theme.panel)
                        .stroke(isOn ? viewModel.theme.gold.opacity(0.3) : viewModel.theme.border, lineWidth: 1)
                )
                .contentShape(RoundedRectangle(cornerRadius: 11, style: .continuous))
        }
        .buttonStyle(.plain)
    }
}
