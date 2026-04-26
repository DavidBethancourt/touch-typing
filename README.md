# Touch Typing Overlay

## What This App Is For

Touch Typing Overlay is a small macOS overlay app for practicing keyboard finger placement while working in other applications.

It displays a floating keyboard reference diagram that stays above normal windows. The diagram is meant to act as a visual guide for standard QWERTY touch typing finger usage.

The app is intentionally simple. It does not track typing, run lessons, score performance, or show progress. Its only job is to keep the keyboard reference visible and unobtrusive.

## What The App Does

- Shows a supplied keyboard diagram as an always-on-top overlay.
- Keeps the background transparent.
- Lets you adjust the diagram opacity.
- Lets you scale the diagram proportionally.
- Shows controls only when you hover over the diagram.
- Lets you drag the overlay to a different position.
- Remembers the last opacity, size, and position.

## Included Diagram

The app currently uses this bundled SVG asset:

- `Sources/touch-typing/Resources/keyboard-diagram.svg`

SVG is used so scaling stays crisp instead of becoming blurry like a raster image.

## How To Run The App

From the project root, run:

```bash
swift run
```

If the project is already built, you can also run the executable directly:

```bash
./.build/debug/touch-typing
```

## How To Use The App

When the app launches, the keyboard diagram appears in a transparent floating window.

Move your mouse over the diagram to reveal the controls.

The hover controls let you:

- decrease opacity
- increase opacity
- scale down
- scale up
- close the app

You can drag the overlay by clicking and dragging on the diagram area.

When you close and relaunch the app, it restores the last saved opacity, scale, and position. If the saved position is no longer visible on screen, the app recenters the overlay.

## Current Scope

This is an MVP desktop utility. It does not currently include:

- typing lessons
- keypress tracking
- menu bar integration
- multiple diagrams
- alpha-aware hit testing for the oval SVG shape

## Platform

This app currently targets macOS.