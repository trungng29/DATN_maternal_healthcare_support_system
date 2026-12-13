# Repository rules

## Color policy — required by the user

- Never introduce pink, pale red, red, rose, salmon, magenta or purple/pink tints in this mobile application. This applies to backgrounds, text, icons, borders, badges, error/validation states, destructive actions, loading spinners, pull-to-refresh and native resources.
- Use the shared `AppColors` palette from `lib/app/theme/app_theme.dart`. Primary/attention/error styling uses `blue`/`attention`; light surfaces use `blueSoft`/`surface`. Green success and amber warnings remain available. Preserve error messages, icons and action labels so meaning never relies only on color.
- Use `AppRefreshIndicator` for every pull-to-refresh control. Its spinner is blue on a white surface. Keep `ProgressIndicatorThemeData` explicitly configured for all other progress indicators.
- Define every Material color-scheme role explicitly. Do not let seed-generated error, tertiary, fixed or surface roles reintroduce forbidden tints. Configure the scheme before constructing `ThemeData`.
- Website branding synchronization must respect this policy. Do not import the website danger token. `tool/sync_website_brand.ps1` must reject forbidden imported colors before writing files. This user rule takes precedence over matching website colors exactly.
- Do not add forbidden color literals, named Flutter/Cupertino colors, or aliases such as `AppColors.red`. Do not bypass the check with RGB/HSL constructors, dynamic colors, inline styles or new assets.
- Run `flutter test test/color_policy_test.dart` after any palette, theme, refresh/loading, asset or brand-sync change, plus `flutter analyze` and relevant existing tests. Do not weaken or remove the policy tests to accept a new color.

## Preserve existing work

- Preserve UI components and placeholders when an API is unavailable. Record missing backend integration in `IMPLEMENTATION_LOG.md`.
- Preserve unrelated uncommitted changes. Document material implementation changes and actual verification in `IMPLEMENTATION_LOG.md`.
