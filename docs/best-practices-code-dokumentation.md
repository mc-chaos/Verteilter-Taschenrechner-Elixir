# Best Practices für Source-Code-Dokumentation (Code-nahe Doku)

Dokumentation direkt am Code (`@moduledoc`, `@doc`, Docstrings, JavaDoc,
rustdoc, JSDoc) dient primär als **API-Referenz und Entwickler-Leitfaden
direkt in der IDE**. Sie bildet die Brücke zwischen dem rohen Quelltext und
dem sachkundigen Dritten, der Module, Funktionen oder Prozesse aufrufen oder
warten muss.

In diesem Elixir-Projekt ist ExDoc der Doku-Generator: Die Apps führen `ex_doc`
als Dev-Abhängigkeit und konfigurieren `docs: [main: "..."]` in ihrer `mix.exs`.
`@moduledoc` und `@doc` in `lib/` sind die Quelle, aus der ExDoc die statische
Referenz baut; der Entwickler liest sie meist direkt per **Mouse-Over** oder in
`iex` über `h/1`. Erzeugen lässt sich die Doku projektlokal mit
`MIX_HOME=.tools/mix mix docs` (in der jeweiligen App unter `apps/<app>/`).

---

## 1. Die plakativen Fragen auf Code-Ebene

Eine Funktion `calculate_discount(user, cart)` verrät durch ihre Signatur nur
Typen, aber nicht die Geschäftsregeln. Code-Doku muss beantworten:

* **„Was muss vorher wahr sein, damit das hier funktioniert?“** (Vorbedingungen
  / Preconditions: z. B. *„`cart` darf nicht leer sein und muss bereits
  validierte Preise enthalten.“*)
* **„Was verändert diese Funktion heimlich im Hintergrund?“** (Seiteneffekte:
  z. B. *„Schreibt einen Audit-Log-Eintrag, sendet eine Telemetry-Meldung und
  leert einen ETS-Cache.“*)
* **„Wie reagiere ich auf Fehler?“** (Fehlerfälle: Nicht nur *welcher* Fehler
  fliegt oder welches `{:error, reason}`-Tupel zurückkommt, sondern *wann* und
  *wie* der Aufrufer es behandeln soll.)
* **„Ist das hier prozess-sicher / idempotent / teuer?“** (Laufzeitverhalten:
  z. B. *„Macht einen externen HTTP-Call – nicht in Schleifen aufrufen!“* oder
  *„Greift auf einen GenServer zu und serialisiert damit alle Aufrufe.“*)
* **„Warum steht hier dieser seltsame Code?“** (Inline-Kommentare für Wartung:
  z. B. *„Workaround für Bug #412 in der Payment-API; kann entfernt werden,
  sobald v2 live ist.“*)

---

## 2. Best Practices für die Nutzung (Public API / Schnittstellen)

Für den Dritten, der deine Module und Funktionen in einer anderen App oder in
einer Umbrella-App aufruft (Black-Box-Sicht):

* **Der „Contract“ (Vertrag) statt Implementierungsdetails:** Beschreibe *was*
  die Funktion garantiert, nicht *wie* sie es intern berechnet. Wenn du intern
  von einer Liste auf eine Map wechselst, darf die Doku nicht veralten.
* **Ausführbare Code-Beispiele (Doctests):** In Elixir sind Beispiele in
  `@doc` mit `iex>` besonders wertvoll. Sie zeigen sofort, wie Funktionen
  aufgerufen werden – und werden als Doctest mit
  `MIX_HOME=.tools/mix mix test` automatisch auf Korrektheit geprüft:

  ```elixir
  @doc """
  Adds two integers and returns the exact sum (arbitrary precision).

  ## Examples

      iex> CalcAdd.add(2, 3)
      5

  """
  ```

* **Klare Grenzen bei Parametern und Rückgabewerten:** Dokumentiere Einheiten
  (Sekunden vs. Millisekunden), erlaubte Wertebereiche (z. B. `0..100`) und das
  Verhalten bei `nil` (wird `nil` zurückgegeben, ein `{:error, reason}`-Tupel
  oder eine Exception geworfen?). Typspezifikationen (`@spec`) ergänzen die
  Prosa, ersetzen sie aber nicht.
* **Modul- und App-Übersichten (`@moduledoc`):** Nutze `@moduledoc` für eine
  kurze Übersicht je Modul: *„Dieses Modul kümmert sich um X. Starte mit
  Funktion Y.“* Prozesse und Supervision beschreibst du bei ihrem Modul, nicht
  im Aufrufer.
* **Deprecation-Hinweise mit Migrationspfad:** Schreibe bei `@deprecated` nicht
  nur „Veraltet“, sondern immer, welche neue Funktion stattdessen genutzt
  werden soll.

---

## 3. Best Practices für die Wartung (Private Funktionen & Inline-Kommentare)

Für den Dritten, der den Code öffnen, verstehen und ändern muss (White-Box-Sicht):

* **Keine Wiederholung der Signatur:** Vermeide „Kommentar-Rauschen“ wie
  `# Setzt den Namen` über `def set_name(name)`. Das trainiert Entwickler
  darauf, Kommentare zu ignorieren. `@doc false` hält private Helfer aus der
  ExDoc-Referenz heraus.
* **Invariante Bedingungen dokumentieren:** Erkläre bei komplexen Modulen oder
  Algorithmen, welche Zustände zu jedem Zeitpunkt gültig sein müssen (z. B.
  *„`start_index` ist immer kleiner oder gleich `end_index`“*).
* **RegEx, Bit-Operationen und komplexe Ecto-/SQL-Queries erklären:** Alles,
  was nicht auf einen Blick lesbar ist, bekommt einen kurzen Kommentar
  darüber, was das fachliche Ziel des Ausdrucks ist (bei RegEx idealerweise
  mit einem Beispiel-Match).
* **Doku-Prüfungen in der Pipeline aktivieren:** Nutze ExDoc-Warnungen,
  Doctests in ExUnit (`MIX_HOME=.tools/mix mix test`) und die
  Formatprüfung (`MIX_HOME=.tools/mix mix format --check-formatted`). So wird
  sichergestellt, dass öffentliche Funktionen dokumentiert sind und Beispiele
  nicht veralten. In anderen Sprachen übernehmen das Werkzeuge wie `clippy`
  (Rust), `ruff`/`flake8-docstrings` (Python), `checkstyle` (Java) oder
  `eslint-plugin-jsdoc` (JS/TS).

---

## Vergleich: Worauf es je nach Zielgruppe ankommt

| Aspekt | Fokus: Nutzung (Andere App) | Fokus: Wartung (Code-Änderung) |
| :--- | :--- | :--- |
| **Wo?** | Öffentliche Module, Funktionen, Callbacks, Structs | Private Hilfsfunktionen, komplexe Logikblöcke |
| **Was?** | Vor-/Nachbedingungen, Fehlerfälle, Einheiten, Beispiele | Warum ein Algorithmus gewählt wurde, Edge-Cases, Workarounds |
| **Tabu** | Interne Implementierungsdetails verraten | Offensichtlichen Code in Prosa übersetzen |
