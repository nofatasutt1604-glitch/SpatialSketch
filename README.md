# SpatialSketch

An independent 3D drawing application inspired by the spatial drawing workflow of Feather 3D.

## Target platforms
- Android phones and tablets
- Desktop: Windows and Linux (macOS is intentionally out of scope)

Apple platforms (iOS, iPadOS, and macOS) are not project targets.

## Core interaction principle: finger-first drawing

The app must be immediately usable on an ordinary Android phone, including devices with no active-stylus digitizer or stylus support.

- One finger: draw a stroke directly in the 3D workspace.
- Two fingers: pan and pinch to zoom the camera. Drawing is suspended while two or more fingers are down.
- Desktop mouse: left button draws, right button orbits, middle button pans, and the wheel zooms.
- Stylus input is optional enhancement only. No essential tool or workflow may require a stylus or pressure sensitivity.
- Brush size, opacity, smoothing, and other controls must remain usable through ordinary touch UI.

The usability goal is similar to finger-based drawing apps such as ibis Paint: users can start drawing with the input method already available on their device. This is a design reference, not a copy of its branding or assets.

## Technology
- Godot 4.x and GDScript
- Godot 3D renderer for the workspace, camera, guides, and geometry
- Android touch input and desktop mouse/keyboard input
- Optional stylus pressure support may be added later behind a capability check

## Current foundation
- Cross-platform Godot project structure
- 3D perspective camera and orbit/pan/zoom controls
- World grid and XYZ axes
- Initial freehand stroke prototype on the ground plane
- One-finger drawing and two-finger pan/pinch navigation
- Desktop mouse input

## Open the project
Install Godot 4.x, clone this repository, then import the folder containing `project.godot`.

Run the main scene with F6/F5 or export an Android/Windows/Linux build using Godot's export templates.

## Roadmap
1. Stabilize finger-first viewport navigation and 3D stroke input
2. Brush engine: size, color, opacity, smoothing, with optional pressure response
3. 3D guides, drawing planes, symmetry, and transforms
4. Selection, layers, undo/redo, and project serialization
5. Liquify-like spatial deformation and advanced tools
6. Export formats and asset interchange
7. Android and desktop UX, performance, and release testing

## Important
This is an independent implementation. It does not include Feather's proprietary source code, assets, or branding. The current repository is an early prototype and has not yet been built or tested on physical Android or desktop devices.
