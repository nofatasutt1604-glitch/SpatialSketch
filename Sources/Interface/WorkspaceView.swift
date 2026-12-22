import SwiftUI

struct WorkspaceView: View {
    @State private var selectedTool: WorkspaceTool = .draw

    var body: some View {
        GeometryReader { geometry in
            VStack(spacing: 0) {
                header
                MetalWorkspaceView()
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                toolbar(compact: geometry.size.width < 600)
            }
            .background(Color(red: 0.035, green: 0.045, blue: 0.06))
        }
    }

    private var header: some View {
        HStack {
            Text("SpatialSketch").font(.headline.weight(.semibold))
            Spacer()
            Button {} label: { Image(systemName: "square.3.layers.3d") }
                .accessibilityLabel("Layers")
            Button {} label: { Image(systemName: "slider.horizontal.3") }
                .accessibilityLabel("Settings")
        }
        .font(.title3)
        .padding()
        .background(.white.opacity(0.045))
    }

    private func toolbar(compact: Bool) -> some View {
        HStack {
            ForEach(WorkspaceTool.allCases) { tool in
                Button {
                    selectedTool = tool
                } label: {
                    VStack(spacing: 5) {
                        Image(systemName: tool.symbol)
                        if !compact { Text(tool.title).font(.caption) }
                    }
                    .foregroundStyle(selectedTool == tool ? .cyan : .white.opacity(0.7))
                    .frame(maxWidth: .infinity)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
            }
        }
        .padding()
        .background(.white.opacity(0.055))
    }
}

private enum WorkspaceTool: String, CaseIterable, Identifiable {
    case draw, select, guides, layers
    var id: String { rawValue }
    var title: String {
        switch self {
        case .draw: "Draw"
        case .select: "Select"
        case .guides: "Guides"
        case .layers: "Layers"
        }
    }
    var symbol: String {
        switch self {
        case .draw: "pencil.tip"
        case .select: "cursorarrow"
        case .guides: "square.grid.3x3"
        case .layers: "square.3.layers.3d"
        }
    }
}
