# Touch Typing Overlay Specification

## Purpose

Build a minimal always-on-top desktop overlay that helps a user learn touch typing by showing a supplied QWERTY keyboard diagram with finger usage. The app is intentionally narrow in scope and should only support displaying the diagram, resizing it proportionally, adjusting opacity, and dismissing the overlay.

## Product Scope

The application is a lightweight desktop utility, not a full typing tutor. It does not track keystrokes, teach lessons, record progress, or manage multiple diagrams.

In scope:

- Display one supplied keyboard diagram image.
- Keep the overlay above normal application windows.
- Allow the user to adjust image opacity.
- Allow the user to scale the overlay proportionally.
- Allow the user to reposition the overlay by dragging it.
- Reveal controls only when the pointer hovers over the image bounds.
- Allow the user to dismiss the overlay.

Out of scope:

- Typing detection or training logic.
- Multiple diagrams or asset switching.
- Keyboard shortcuts beyond anything optionally needed for recovery.
- Settings screens.
- Drag handles, lesson modes, analytics, or onboarding.

## Target Platform

Primary target: macOS.

Recommended implementation approach: native macOS app using SwiftUI with AppKit window configuration where needed for transparent, always-on-top, borderless window behavior.

Always-on-top scope for MVP: the overlay must float above standard application windows on the current desktop. Support for fullscreen apps or cross-Space overlay behavior is explicitly out of scope for v1.

## Core UX Model

The app presents a single floating overlay window with a fully transparent background and one visible content element: the supplied keyboard diagram image.

The image itself remains visible at a user-controlled partial opacity. The window background remains fully transparent at all times.

The persistent hover and click target is the rectangular bounds of the image. Exact alpha-shaped hit testing is not required for v1.

When the pointer enters the image bounds, a small control layer appears. When the pointer leaves the image bounds and the controls, that control layer hides.

## Functional Requirements

### 1. Overlay Window

- The app uses a single primary overlay window.
- The window must stay always on top of normal application windows.
- The window background must be fully transparent.
- The window should be borderless or visually chrome-free.
- The window should not show any extra panels, inspectors, or menus in the main experience.

### 2. Asset Contract

- The supplied diagram asset should use a transparent background.
- The supplied diagram asset should be tightly cropped to the visible keyboard shape.
- The supplied diagram asset should not include large transparent padding around the keyboard.
- The asset should have a single fixed aspect ratio that remains unchanged during rendering.

### 3. Diagram Display

- The overlay displays one user-supplied image asset.
- The app does not generate the diagram.
- The image should render without distortion.
- Scaling must preserve the image aspect ratio.
- The image should be centered in the overlay window.

### 4. Hover Behavior

- The hover target is the rectangular image frame.
- When the pointer enters the image bounds, the control layer becomes visible.
- When the pointer exits the image bounds and the control layer, the control layer hides.
- Hover does not change the image opacity automatically unless later requested.

### 5. Opacity Control

- The user can increase or decrease the image opacity.
- Opacity applies to the image, not the transparent window background.
- The chosen opacity should update immediately.
- Recommended default opacity: 0.45.
- Recommended allowed range: 0.20 to 1.00.

### 6. Size Control

- The user can increase or decrease the overlay size.
- Size changes must be proportional.
- The image must never stretch independently on each axis.
- Recommended implementation: scale controls rather than freeform edge resizing for v1.
- Recommended scale range: 0.50x to 2.00x relative to the base asset size.

### 7. Window Movement

- The user can reposition the overlay by dragging the image area.
- Dragging should move the entire overlay window.
- Dragging should not interfere with the hover controls while they are being manipulated.
- The last valid on-screen position should be persisted between launches.

### 8. Dismissal

- The user can dismiss the overlay from the hover-visible control layer.
- Dismissing the overlay closes the app, unless a later version adds a menu bar presence.

## Interaction Specification

### Default State

- Window is visible and always on top.
- Window background is fully transparent.
- Keyboard diagram is visible at the current user-selected opacity.
- Control layer is hidden.

### Hover State

- Pointer enters rectangular image bounds.
- Control layer fades or appears over the image.
- Control layer includes only the controls needed for the MVP.

### Exit Hover State

- Pointer leaves both the image bounds and any visible control region.
- Control layer hides.
- Image remains visible at the current opacity.

## Control Layer

The control layer should remain minimal and should only include:

- Opacity decrease button.
- Opacity increase button.
- Scale down button.
- Scale up button.
- Dismiss button.

Required v1 control design:

- Small compact floating controls anchored near the top or bottom center of the image.
- Use discrete buttons only for opacity and scale adjustment.
- Do not use a slider in v1.

## State Persistence

Persistence is recommended for v1 because it is low effort and improves usability.

Persist on app close:

- Last selected opacity.
- Last selected scale.
- Last window position.

If persistence is omitted initially, the app should still function with stable defaults.

## Recovery Rules

- On launch, restore the last saved opacity, scale, and window position if available.
- If the saved window position would place the overlay fully or mostly off-screen, recenter it into a visible on-screen position.
- The app must not allow opacity below the defined minimum.
- The dismiss control must remain available whenever the user hovers the image bounds.

## Window Movement

- The overlay is draggable by click-and-drag on the image area.
- Dragging is part of the MVP, not a deferred enhancement.

Reason:

- A floating overlay is not practical if it cannot be repositioned.
- This is a small addition with high usability value and reduces the chance of a poor first implementation.

## Non-Functional Requirements

- The app should launch quickly.
- The app should feel lightweight and unobtrusive.
- The overlay should not intercept more screen area than necessary.
- The overlay should render smoothly during hover and opacity changes.
- The app should not require network access.
- The app should work offline.

## Recommended Technical Design

### UI Layer

- SwiftUI view for the image and hover-visible control layer.
- Transparent container with image centered and scaled.

### Window Layer

- AppKit-backed window configuration for:
  - always-on-top behavior
  - transparent background
  - borderless presentation
  - shadow enabled or disabled based on visual preference

### State Model

Maintain a small state model containing:

- current opacity
- current scale
- hover visibility state
- window position if movement is supported

### Asset Handling

- Bundle one default placeholder image during development.
- Replace it with the supplied final diagram asset.
- Validate during integration that the final asset is tightly cropped and uses transparency as expected.

## Suggested Defaults

- Default opacity: 45%
- Minimum opacity: 20%
- Maximum opacity: 100%
- Default scale: 100%
- Minimum scale: 50%
- Maximum scale: 200%

## MVP Acceptance Criteria

The MVP is complete when all of the following are true:

- Launching the app shows a transparent always-on-top overlay.
- The supplied keyboard diagram is visible within the overlay.
- The background outside the image is fully transparent.
- The image remains visible at user-adjustable partial opacity.
- Hovering the image bounds reveals the controls.
- The user can increase and decrease opacity.
- The user can increase and decrease size proportionally.
- The user can reposition the overlay by dragging the image area.
- The user can dismiss the app.
- The image is not distorted during scaling.
- The app restores the last valid visible position on relaunch.

## Deferred Items

These are explicitly deferred beyond the MVP:

- Alpha-aware hit testing for the oval shape.
- Multiple overlays or image switching.
- Keyboard event monitoring.
- Auto-hide based on active application.
- Click-through transparent regions beyond the simple rectangular image bounds model.
- Advanced settings UI.
- Menu bar integration.
