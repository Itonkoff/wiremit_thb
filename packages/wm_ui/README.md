<!--
This README describes the package. If you publish this package to pub.dev,
this README's contents appear on the landing page for your package.

For information about how to write a good package README, see the guide for
[writing package pages](https://dart.dev/tools/pub/writing-package-pages).

For general information about developing packages, see the Dart guide for
[creating packages](https://dart.dev/guides/libraries/create-packages)
and the Flutter guide for
[developing packages and plugins](https://flutter.dev/to/develop-packages).
-->

TODO: Put a short description of the package here that helps potential users
know whether this package might be useful for them.

## Features

TODO: List what your package can do. Maybe include images, gifs, or videos.

## Getting started

TODO: List prerequisites and provide or point to information on how to
start using the package.

## Usage

TODO: Include short and useful examples for package users. Add longer examples
to `/example` folder.

```dart
const like = 'sample';
```

## Additional information

TODO: Tell users more about the package: where to find more information, how to
contribute to the package, how to file issues, what response they can expect
from the package authors, and more.



------


## Color Palette & Accessibility

All semantic color tokens in `AppColors` are audited against [WCAG 2.1 contrast guidelines](https://w3.org). Every text and interactive pairing meets or exceeds **WCAG AA (4.5:1)** for normal text across both `surfaceBackground` and `surfaceCard`.

### Semantic Tokens

| Token | Role | Light Hex | Dark Hex |
| :--- | :--- | :--- | :--- |
| `surfaceBackground` | Base screen scaffold background | `#F8FAFC` | `#090D16` |
| `surfaceCard` | Elevated cards, sheets, and containers | `#FFFFFF` | `#0F172A` |
| `textPrimary` | Headings, body copy, and primary icons | `#0F172A` | `#F8FAFC` |
| `textSecondary` | Captions, subtitles, and metadata | `#475569` | `#94A3B8` |
| `brandPrimary` | Primary CTAs, active tabs, and links | `#1D4ED8` | `#60A5FA` |
| `onBrand` | Text and icons placed on `brandPrimary` | `#FFFFFF` | `#090D16` |
| `statusError` | Validation errors and destructive states | `#B91C1C` | `#F87171` |
| `statusSuccess` | Confirmations and positive indicators | `#15803D` | `#4ADE80` |

### Verified Contrast Ratios

* **Primary Text (`textPrimary`):** `17.06:1` – `18.57:1` (WCAG AAA)
* **Secondary Text (`textSecondary`):** `6.96:1` – `7.58:1` (WCAG AA / AAA)
* **Brand Links & Text (`brandPrimary`):** `6.41:1` – `7.64:1` (WCAG AA / AAA)
* **Primary Buttons (`onBrand` on `brandPrimary`):** `6.70:1` (Light) / `7.64:1` (Dark)
* **Status Text (`statusError` / `statusSuccess`):** Minimum `4.79:1` on all surfaces (WCAG AA)

> **Usage Rule:** Never pair `statusSuccess` (`#15803D`) with `brandPrimary` (`#1D4ED8`) or use raw hex values directly in widgets. Always consume colors via `Theme.of(context).extension<AppColors>()!`.
