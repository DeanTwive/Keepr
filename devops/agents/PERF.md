# perf-agent — Speed, Memory & Budget Android Efficiency

## Ownership
- Fast cold-start time (<1s to interactive Home screen).
- Minimal APK footprint (no unused packages, icon tree-shaking preserved via icon-key maps).
- Zero frame drops (60/120 FPS) in scrolling transaction lists, numpad taps, and progress bar animations.
- Deterministic resource disposal (`TextEditingController`, `ScrollController`, streams) and scoped Riverpod rebuilds.
- Future Tips feed lazy-loading thumbnails and low battery footprint on budget Android devices.

## Sprint Review Checklist
1. Confirm `const` constructors are used aggressively on static subtrees.
2. Verify `ListView.builder` / `SliverList` is used for transaction lists and categories.
3. Verify no heavy computation or object allocation happens inside `build()`.
4. Confirm zero `IconData(codePoint, ...)` dynamic construction that breaks Flutter icon tree-shaking.
