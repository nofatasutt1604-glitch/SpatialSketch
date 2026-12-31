# SpatialSketch Flutter MVP

A new Flutter implementation for Android and Windows. The earlier Godot prototype remains at the repository root as a reference and has not been overwritten.

## First interactive prototype
- Adaptive mobile/desktop workspace.
- Perspective ground grid and XYZ guides.
- Freehand drawing and smoothed curve mode on a virtual 3D ground plane.
- Two-pointer pan/pinch navigation and a dedicated orbit tool.
- Brush color/size controls, undo/redo, project rename.
- Local JSON save and open using the platform documents directory.

## Run
From this directory:
```bash
flutter pub get
flutter run -d windows
# or run on a connected Android device:
flutter run
```

Build:
```bash
flutter build windows
flutter build apk
```

## Scope
This is a viewport/input/UI MVP, not a production 3D mesh engine. Strokes are saved as 3D points on the XZ ground plane and projected with a perspective camera. Later work: editable Bezier handles, multiple drawing planes, depth placement, mesh extrusion, layers, and GLB/OBJ export.
