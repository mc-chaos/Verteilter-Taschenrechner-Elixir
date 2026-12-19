# PDR-0003: Bilingual web UI with an EN/DE switch

## Date/Author

- **Date:** 2026-12-19
- **Author:** governance

## Task ID

`TASK-51.4`

## Status

`accepted`

## Context

FR-018 asks for a bilingual web UI with English as the default
([SPECS.md](../SPECS.md) section 4). German is the second product language, so
the interface must be usable in both languages, not just the documentation.

The frontend is a Phoenix LiveView application: one HTTP request renders the
page, then a websocket carries later events. A language choice must therefore
survive both the initial render and the LiveView connection. A pure URL
parameter is linkable but is lost on the next navigation; a pure cookie is
remembered but cannot be linked or tested easily.

## Decision

- **English is the default, German the second UI language.**
- **`Frontend.Locale` resolves the locale** in the browser pipeline
  (`router.ex:12`): `?lang=en` or `?lang=de` wins, then the session value, then
  the default `"en"`. It stores the result in the session and assigns it, and
  sets the Gettext locale for the request (`locale.ex:29-41`).
- **The root layout renders the language switch:** `<html lang={@locale}>`
  and a `nav.locale-switch` with the links `?lang=en` ("English") and
  `?lang=de` ("Deutsch"), each carrying its own `lang` and `aria-current` for
  the active choice (`layouts.ex:19,30-33`).
- **The LiveView reads the locale from the session on mount** and sets it for
  Gettext (`calculator_live.ex:21-22`).
- **Translations live in the Gettext catalogs**
  `apps/frontend/priv/gettext/{en,de}/LC_MESSAGES/default.po`; the templates use
  `gettext/1`.

## Consequences

- Positive: the language is linkable (`?lang=de`), remembered across requests,
  and testable at the rendered-HTML level.
- Positive: English stays the default, so existing URLs keep their meaning.
- Negative: the switch is a page navigation with two links, not a client-side
  toggle. A LiveView keeps its language until the next page load.
- Negative: the German catalog must be kept in sync with the templates.
- Risks: a missing German entry silently falls back to English. A test parses
  the templates and asserts a non-empty German entry for every `gettext` key
  (`localization_test.exs:51-65`).

## Alternatives

- **`Accept-Language` negotiation only** — rejected: the user could not
  override the browser language, and the result is hard to test
  deterministically.
- **Client-side JavaScript dictionary** — rejected: it duplicates the strings
  outside Gettext and does not cover server-rendered HTML.
- **Separate routes per language (`/de`, `/en`)** — rejected: the query
  parameter plus session is the smaller change and keeps one route.

## References

- [SPECS.md](../SPECS.md) FR-018
- `apps/frontend/lib/frontend/locale.ex`
- `apps/frontend/lib/frontend/layouts.ex`
- `apps/frontend/lib/frontend/live/calculator_live.ex`
- `apps/frontend/test/frontend/localization_test.exs`
- `test/e2e/tests/calculator.spec.js` (language switch test)
