# SpatialSketch

An independent 3D drawing application inspired by the spatial drawing workflow of Feather 3D.

## Target platforms
- Android phones and tablets
- Desktop: Windows and Linux (macOS is intentionally out of scope)

Apple platforms (iOS, iPadOS, and macOS) are not project targets.

## Technology
- Godot 4.x and GDScript
- Godot 3D renderer for the workspace, camera, guides, and geometry
- Android touch input and desktop mouse/keyboard input
- Android stylus pressure support will be added through a platform input adapter after device testing

## Current foundation
- Cross-platform Godot project structure
- 3D perspective camera and orbit/pan/zoom controls
- World grid and XYZ axes
- Initial freehand stroke prototype on the ground plane
- Touch and mouse input paths

## Open the project
Install Godot 4.x, clone this repository, then import the folder containing `project.godot`.

Run the main scene with F6/F5 or export an Android/Windows/Linux build using Godot's export templates.

## Roadmap
1. Stabilize viewport navigation and 3D stroke input
2. Brush engine: size, color, opacity, smoothing, pressure response
3. 3D guides, drawing planes, symmetry, and transforms
4. Selection, layers, undo/redo, and project serialization
5. Liquify-like spatial deformation and advanced tools
6. Export formats and asset interchange
7. Android and desktop UX, performance, and release testing

## Important
This is an independent implementation. It does not include Feather's proprietary source code, assets, or branding. The current repository is an early prototype and has not yet been built or tested on physical Android or desktop devices.
