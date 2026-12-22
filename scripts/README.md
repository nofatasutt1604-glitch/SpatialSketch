# Prototype notes

The current workspace is intentionally a minimal proof of concept:
- Perspective 3D camera with orbit, pan, and zoom.
- Ground grid and colored XYZ axes.
- Initial line-strip drawing on the XZ ground plane.
- Desktop mouse and basic single-touch drawing paths.

Known limitations:
- Android multi-touch navigation and stylus pressure are not implemented yet.
- Strokes are currently simple line strips, not a production brush system.
- There is no undo/redo, layers, save format, selection, or export yet.
- Validate parser/runtime behavior with the current stable Godot 4 release before expanding the engine.
