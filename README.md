# SpatialSketch

A native 3D drawing studio for iPadOS and iOS.

## Technology
- Swift and SwiftUI for the app interface
- UIKit for precise touch and Apple Pencil input
- Metal and MetalKit for real-time 3D rendering
- RealityKit / ARKit planned for later spatial and AR features
- XcodeGen project specification

## Initial milestone
1. Native app shell for iPhone and iPad
2. MetalKit-backed workspace
3. 3D coordinate grid and perspective camera
4. Editable 3D stroke model and touch input
5. Adaptive interface

## Build
Requires macOS, Xcode 15+, and XcodeGen.

```sh
brew install xcodegen
xcodegen generate
open SpatialSketch.xcodeproj
```

The repository source is not yet device-tested. Build and signing must be performed using Xcode or a compatible macOS CI service.
