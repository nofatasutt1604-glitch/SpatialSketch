import SwiftUI

@main
struct SpatialSketchApp: App {
    var body: some Scene {
        WindowGroup {
            WorkspaceView()
                .preferredColorScheme(.dark)
        }
    }
}
