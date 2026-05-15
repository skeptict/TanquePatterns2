import SwiftUI
import Observation
import ConstructionKit

struct InspectorSidebar: View {
    @Bindable var viewModel: PatternStudioViewModel

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                // Mode switcher
                Picker("Mode", selection: Binding(
                    get: { viewModel.mode },
                    set: { viewModel.setMode($0) }
                )) {
                    ForEach(StudioMode.allCases, id: \.self) { mode in
                        Text(mode.rawValue).tag(mode)
                    }
                }
                .pickerStyle(.segmented)
                .padding(.horizontal, 4)

                switch viewModel.mode {
                case .parametric:
                    parametricContent
                case .educational:
                    educationalContent
                }
            }
            .padding(20)
        }
        .background(viewModel.theme.panel)
    }

    // MARK: Parametric

    private var parametricContent: some View {
        VStack(alignment: .leading, spacing: 18) {
            panelSection("Repeat Unit") {
                HStack(spacing: 8) {
                    repeatUnitButton(.square)
                    // Hexagon placeholder (Phase 2)
                    repeatUnitButton(nil, label: "Hexagon", symmetry: "6-FOLD")
                }
            }

            panelSection("Contact Angle") {
                VStack(alignment: .leading, spacing: 12) {
                    Text(String(format: "θ = %.1f°", viewModel.contactAngle))
                        .font(.system(size: 28, weight: .bold, design: .monospaced))
                        .foregroundStyle(viewModel.theme.gold)

                    let range = viewModel.repeatUnit.contactAngleRange
                    Slider(
                        value: Binding(
                            get: { viewModel.contactAngle },
                            set: { viewModel.setContactAngle($0) }
                        ),
                        in: range
                    )
                    .tint(viewModel.theme.gold)

                    // Preset angles
                    HStack(spacing: 6) {
                        ForEach([15.0, 22.5, 30.0, 45.0], id: \.self) { preset in
                            presetButton(angle: preset)
                        }
                    }

                    Text("Angle at which pattern lines cross each edge of the repeat unit.")
                        .font(.system(size: 11, weight: .medium, design: .monospaced))
                        .foregroundStyle(viewModel.theme.frost.opacity(0.56))
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
        }
    }

    private func repeatUnitButton(_ unit: RepeatUnitType?, label: String? = nil, symmetry: String? = nil) -> some View {
        let isActive = unit.map { $0 == viewModel.repeatUnit } ?? false
        let isEnabled = unit != nil
        let displayLabel = label ?? unit?.title ?? ""
        let displaySymmetry = symmetry ?? unit?.symmetryLabel ?? ""

        return Button {
            if let unit { viewModel.setRepeatUnit(unit) }
        } label: {
            VStack(alignment: .leading, spacing: 4) {
                Text(displaySymmetry)
                    .font(.system(size: 10, weight: .bold, design: .monospaced))
                    .foregroundStyle(isActive ? viewModel.theme.gold : viewModel.theme.frost.opacity(isEnabled ? 0.52 : 0.28))

                Text(displayLabel)
                    .font(.system(size: 13, weight: .semibold, design: .serif))
                    .foregroundStyle(isActive ? viewModel.theme.frost : viewModel.theme.frost.opacity(isEnabled ? 0.82 : 0.36))
            }
            .padding(12)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .fill(isActive ? viewModel.theme.gold.opacity(0.12) : Color.clear)
                    .stroke(
                        isActive ? viewModel.theme.gold.opacity(0.28) : viewModel.theme.border.opacity(isEnabled ? 0.45 : 0.2),
                        lineWidth: 1
                    )
            )
        }
        .buttonStyle(.plain)
        .disabled(!isEnabled)
    }

    private func presetButton(angle: Double) -> some View {
        let isActive = abs(viewModel.contactAngle - angle) < 0.5

        return Button {
            viewModel.setContactAngle(angle)
        } label: {
            Text(String(format: "%.1f°", angle))
                .font(.system(size: 10, weight: .bold, design: .monospaced))
                .foregroundStyle(isActive ? viewModel.theme.gold : viewModel.theme.frost.opacity(0.65))
                .padding(.horizontal, 10)
                .padding(.vertical, 7)
                .background(
                    RoundedRectangle(cornerRadius: 9, style: .continuous)
                        .fill(isActive ? viewModel.theme.gold.opacity(0.14) : viewModel.theme.panel)
                        .stroke(isActive ? viewModel.theme.gold.opacity(0.3) : viewModel.theme.border, lineWidth: 1)
                )
        }
        .buttonStyle(.plain)
    }

    // MARK: Educational

    private var educationalContent: some View {
        VStack(alignment: .leading, spacing: 18) {
            panelSection("Constructions") {
                VStack(alignment: .leading, spacing: 8) {
                    ForEach(viewModel.availablePatterns) { pattern in
                        patternButton(pattern)
                    }
                }
            }

            panelSection("Pattern") {
                Text(viewModel.construction.title)
                    .font(.system(size: 20, weight: .semibold, design: .serif))
                    .foregroundStyle(viewModel.theme.gold)

                Text(viewModel.sessionDisplayName.uppercased())
                    .font(.system(size: 10, weight: .bold, design: .monospaced))
                    .foregroundStyle(viewModel.theme.frost.opacity(0.48))

                Text("\(viewModel.selectedPattern.symmetryLabel) PROCEDURAL CONSTRUCTION")
                    .font(.system(size: 10, weight: .bold, design: .monospaced))
                    .foregroundStyle(viewModel.theme.frost.opacity(0.48))

                Text(viewModel.construction.summary)
                    .font(.system(size: 12, weight: .medium, design: .monospaced))
                    .foregroundStyle(viewModel.theme.frost.opacity(0.74))
                    .fixedSize(horizontal: false, vertical: true)

                Text(viewModel.selectedPattern.note)
                    .font(.system(size: 11, weight: .medium, design: .monospaced))
                    .foregroundStyle(viewModel.theme.frost.opacity(0.56))
                    .fixedSize(horizontal: false, vertical: true)
            }

            panelSection("Current Step") {
                if let step = viewModel.currentStepRecord {
                    Text(String(format: "%02d", step.index))
                        .font(.system(size: 28, weight: .bold, design: .monospaced))
                        .foregroundStyle(viewModel.theme.gold)

                    Text(step.title)
                        .font(.system(size: 15, weight: .semibold, design: .serif))
                        .foregroundStyle(viewModel.theme.frost)

                    Text(step.detail)
                        .font(.system(size: 12, weight: .medium, design: .monospaced))
                        .foregroundStyle(viewModel.theme.frost.opacity(0.72))
                        .fixedSize(horizontal: false, vertical: true)
                } else {
                    Text("Use the transport controls to replay the construction from the beginning.")
                        .font(.system(size: 12, weight: .medium, design: .monospaced))
                        .foregroundStyle(viewModel.theme.frost.opacity(0.72))
                }
            }

            panelSection("Sequence") {
                VStack(alignment: .leading, spacing: 8) {
                    timelineButton(index: 0, title: "Blank Field", detail: "No geometry shown yet.")

                    ForEach(viewModel.construction.steps) { step in
                        timelineButton(index: step.index, title: step.title, detail: step.detail)
                    }
                }
            }
        }
    }

    // MARK: Shared helpers

    private func panelSection<Content: View>(_ title: String, @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(title.uppercased())
                .font(.system(size: 10, weight: .bold, design: .monospaced))
                .foregroundStyle(viewModel.theme.frost.opacity(0.48))

            content()
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .fill(viewModel.theme.chrome)
                .stroke(viewModel.theme.border, lineWidth: 1)
        )
    }

    private func timelineButton(index: Int, title: String, detail: String) -> some View {
        let isActive = viewModel.currentStep == index

        return Button {
            viewModel.goToStep(index)
        } label: {
            VStack(alignment: .leading, spacing: 5) {
                HStack(alignment: .firstTextBaseline) {
                    Text(String(format: "%02d", index))
                        .font(.system(size: 11, weight: .bold, design: .monospaced))
                        .foregroundStyle(isActive ? viewModel.theme.gold : viewModel.theme.frost.opacity(0.5))

                    Text(title)
                        .font(.system(size: 13, weight: .semibold, design: .serif))
                        .foregroundStyle(isActive ? viewModel.theme.frost : viewModel.theme.frost.opacity(0.82))
                        .multilineTextAlignment(.leading)
                }

                Text(detail)
                    .font(.system(size: 11, weight: .medium, design: .monospaced))
                    .foregroundStyle(viewModel.theme.frost.opacity(isActive ? 0.74 : 0.56))
                    .fixedSize(horizontal: false, vertical: true)
            }
            .padding(12)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .fill(isActive ? viewModel.theme.gold.opacity(0.12) : Color.clear)
                    .stroke(isActive ? viewModel.theme.gold.opacity(0.28) : viewModel.theme.border.opacity(0.45), lineWidth: 1)
            )
        }
        .buttonStyle(.plain)
    }

    private func patternButton(_ pattern: PatternDefinition) -> some View {
        let isActive = pattern == viewModel.selectedPattern

        return Button {
            viewModel.selectPattern(pattern)
        } label: {
            VStack(alignment: .leading, spacing: 5) {
                HStack(alignment: .firstTextBaseline) {
                    Text(pattern.symmetryLabel)
                        .font(.system(size: 10, weight: .bold, design: .monospaced))
                        .foregroundStyle(isActive ? viewModel.theme.gold : viewModel.theme.frost.opacity(0.52))

                    Text(pattern.title)
                        .font(.system(size: 13, weight: .semibold, design: .serif))
                        .foregroundStyle(isActive ? viewModel.theme.frost : viewModel.theme.frost.opacity(0.82))
                        .multilineTextAlignment(.leading)
                }

                Text(pattern.note)
                    .font(.system(size: 11, weight: .medium, design: .monospaced))
                    .foregroundStyle(viewModel.theme.frost.opacity(isActive ? 0.72 : 0.56))
                    .fixedSize(horizontal: false, vertical: true)
            }
            .padding(12)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .fill(isActive ? viewModel.theme.gold.opacity(0.12) : Color.clear)
                    .stroke(isActive ? viewModel.theme.gold.opacity(0.28) : viewModel.theme.border.opacity(0.45), lineWidth: 1)
            )
        }
        .buttonStyle(.plain)
    }
}
