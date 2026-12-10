---
name: fakevision
description: Drive the FakeVision fake-Studio 3D environment through its Luau API and CLI. Use to build and edit a 3D scene of Parts, move the camera, take PNG screenshots to see the scene, and send simulated mouse/keyboard input.
---

# FakeVision

FakeVision is a Luau 3D scene engine. You build a scene, render it to a PNG, look at the PNG, and adjust.

## Setup (once)

Run `sh scripts/install.sh`. This installs Lune and Selene. Confirm with `lune --version`.

## Commands

Run from the project root:

- `lune run main.luau -- demo` renders a sample scene to `out/frame_1.png`.
- `lune run main.luau -- session <file>` runs a command file, one command per line.
- `make lint` runs Selene. Run it after editing any `.luau` file.

## Session command reference

Vectors use `[x,y,z]` with no spaces.

- `part <Name> [x,y,z] [sx,sy,sz] [r,g,b]` creates a Part in Workspace.
- `set <id> <Prop> <value>` sets a property. Use `Position`, `Size`, `Color`.
- `camera [x,y,z] [tx,ty,tz] <fov>` sets the camera position, the point it looks at, and field of view.
- `shot [width] [height]` renders a PNG to `out/frame_N.png`. Default 320x240. Look at the output image before deciding the next step.
- `tree` prints the scene tree as JSON-like output.
- `destroy <id>` removes an instance and its children.
- `input move|click|key <args>` queues input. `step` applies it.
- `run scripts/<file>.luau` runs a script in a separate Lune process. Paths outside `scripts/` are rejected.

## Working loop

1. Build the scene with `part` commands.
2. Set the camera so the objects are in frame.
3. `shot`, then view the PNG.
4. Adjust with `set` or `camera`, then `shot` again.

Ids printed by `tree` and by the API are needed for `set` and `destroy`. Inspect them before editing.

## Limits

The renderer draws flat-shaded boxes only. There are no textures, shadows, or lighting models. Input events update mouse and key state but drive no UI yet.
