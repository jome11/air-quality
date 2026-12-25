# Task List - Update 2 MVVM Feature-First & OSM Locations & AI Analysis

- `[/]` Update `pubspec.yaml` with `flutter_map` and `latlong2`
- `[ ]` Create Core API Client, Constants, and Theme Extensions matching the new Visual Design Reset (flat surfaces, 1px borders, zero gradients)
- `[ ]` Refactor Domain Models & Repositories (abstract interface + ApiRepository + MockRepository with mock analysis & locations)
- `[ ]` Implement Feature-First MVVM structure:
  - `[ ]` Overview feature (ViewModel, View, widgets)
  - `[ ]` Compare feature (ViewModel, View, widgets)
  - `[ ]` History feature (ViewModel, View, widgets)
  - `[ ]` Alerts feature (ViewModel, View, widgets)
  - `[ ]` Locations feature (OSM map with markers & detail cards, Add/Edit/Delete form, Nominatim geocoding search, Admin Key dialog)
  - `[ ]` Analysis feature (AI Analysis screen, time range, location selectors, cache, disclaimers, copy/regenerate)
  - `[ ]` About feature (Views)
- `[ ]` Set up App Shell, Router, and Navigation matching the new design tokens
- `[ ]` Add unit tests for models and viewmodels
- `[ ]` Update README.md with MVVM structure, Admin Key notes, OSM tile & Nominatim usage notes
- `[ ]` Verify build and unit tests
