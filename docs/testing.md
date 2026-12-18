# Testkonzept

[README](../README.md) → [docs/index.md](index.md) → **testing.md**

## 1. Zweck und Geltungsbereich

Dieses Dokument legt verbindlich fest, wie Tests ausgewählt, gestaltet und vor
einem Merge nachgewiesen werden. Es ergänzt den
[Dokumentations-Index](index.md) und die [Grundprinzipien](principles.md),
insbesondere das Prinzip „Spec vor Code“.

Die Testebenen sind Mittel zur Risikoreduktion, keine Pflichtliste für jedes
Projekt. Fehlt eine Ebene, muss die Projektentscheidung begründen, warum sie
nicht zum Risiko und Zuschnitt des Systems passt.

## 2. Testebenen

### Unit-Tests

- **Prüfen:** Eine kleine Einheit isoliert, etwa eine Funktion oder
  Komponentenlogik, einschließlich ihrer relevanten Randfälle.
- **Prüfen ausdrücklich nicht:** Zusammenspiel mit realen externen Systemen
  oder den vollständigen nutzerrelevanten Ablauf.
- **Sinnvoll:** Bei deterministischer Logik, Validierungen, Berechnungen und
  Fehlerbehandlung. Sie liefern schnelles, gezieltes Feedback.

### Integrationstests

- **Prüfen:** Das Zusammenspiel mehrerer Komponenten oder eine konkrete Grenze
  zu einem externen System anhand des vereinbarten Vertrags.
- **Prüfen ausdrücklich nicht:** Alle Abläufe und Umgebungen des Gesamtsystems
  oder sämtliche nutzerseitigen Interaktionen.
- **Sinnvoll:** Wenn Fehler an Schnittstellen, in Konfiguration oder beim
  Zusammenspiel wahrscheinlich sind. Externe Abhängigkeiten können durch
  kontrollierte Testinstanzen oder geeignete Testdoubles geprüft werden.

### End-to-End-Tests

- **Prüfen:** Einen nutzerrelevanten Ablauf durch die wesentlichen Komponenten
  über die vorgesehenen Schnittstellen.
- **Prüfen ausdrücklich nicht:** Jede interne Verzweigung oder alle
  Fehlerkombinationen im Detail.
- **Sinnvoll:** Für kritische Abläufe, deren Erfolg vom Zusammenwirken mehrerer
  Komponenten abhängt. Die Auswahl soll auf wenige aussagekräftige Abläufe
  begrenzt bleiben.

Nicht jedes Projekt benötigt alle drei Ebenen. Eine fehlende Ebene und die
Begründung dafür werden in der projektspezifischen Testkonvention oder einer
nachvollziehbaren Architekturentscheidung dokumentiert.

## 3. Auswahl der Testebene

Wähle die kleinste Ebene, die das Risiko der Änderung belastbar prüft:

- **Reine Logik:** Unit-Test; Integrationstest nur, wenn der Vertrag oder das
  Zusammenspiel betroffen ist.
- **Grenze zu einem externen System:** Integrationstest für den Vertrag und
  relevante Fehlerfälle. Unit-Tests können die interne Entscheidungslogik
  ergänzen.
- **Nutzerrelevanter Ablauf:** End-to-End-Test für den kritischen Durchstich;
  ergänzende Tests prüfen einzelne Regeln gezielter.

Neue nicht-triviale Logik braucht mindestens einen Test, der ohne die
entsprechende Änderung fehlschlägt. Der Test muss das erwartete Verhalten
prüfen, nicht die konkrete Implementierung nachbilden.

## 4. Der rote Test

Ein **roter Test** ist ein reproduzierbarer Test, der vor der Implementierung
ausgeführt wird und wegen des noch fehlenden oder fehlerhaften Verhaltens
fehlschlägt. Er belegt, dass die Anforderung tatsächlich geprüft wird.

Vor der Implementierung werden der ausgeführte Befehl und die aussagekräftige
Ausgabe festgehalten:

```text
Befehl: {{runner-befehl}} {{test-auswahl}}
Erwarteter Zustand: fehlgeschlagen
Ausgabe: {{relevante-fehlerausgabe}}
```

Der rote Test muss vor der Implementierung existieren; er darf nicht erst
nachträglich an das bereits gebaute Verhalten angepasst werden. Der Nachweis
gehört zu den Gate-Nachweisen in
[Projektstart, Abschnitt 6](project-start.md#6-task-abschluss-und-nachweise).

### Roter Test bei neu angelegten Crates

Abschnitt 4 verlangt einen Test, der **vor** der Implementierung existiert
und ohne sie fehlschlägt. Das setzt einen Codebestand voraus, gegen den der
Test laufen kann. Bei einem Crate, das auf der Basis noch nicht existiert,
ist die Bedingung in dieser Form nicht erfüllbar: Es kann dort keinen Test
geben, der gegen die Basis kompiliert.

Für ein neu angelegtes Crate gilt deshalb der gleichwertige Nachweis:

1. Die Tests werden **zuerst** geschrieben und ausgeführt. Der Lauf schlägt
    fehl, in der Regel beim Kompilieren, weil die Bibliothek noch fehlt.
2. Befehl, Exit-Code und die konkrete Compiler-Ausgabe werden festgehalten.
3. Der Nachweis wird versioniert abgelegt, nicht unter `tmp/`.

Die nachträgliche Rekonstruktion — die Suite auf die Basis kopieren und
laufen lassen — bestätigt, dass die Suite gegen die Basis nicht kompiliert.
Sie ersetzt **nicht** die Aussage „der Test existierte vor der
Implementierung"; diese ist nur durch den Ablauf belegbar, nicht durch ein
Artefakt.

Ein Prüfer soll daraus keinen Mangel ableiten, wenn die Bibliothek auf der
Basis nachweislich fehlt. Der Mangel wäre sonst eine Forderung, die keine
Subagent erfüllen kann.

## 5. Testort und Namenskonvention

Projektspezifische Konvention:

- **Ablage:** `test/` mit einem Unterverzeichnis je Ebene (`test/unit/`,
  `test/integration/`, `test/e2e/`).
- **Dateiname:** `<name>_test.exs`
- **Abweichungen oder zusätzliche Regeln:** Property-Tests mit StreamData
  (`ExUnitProperties`) liegen im selben Baum; End-to-End-Tests laufen mit
  Playwright.

Das Projekt trägt hier seine tatsächlichen Verzeichnisse und Namensregeln ein.
Die Platzhalter sind keine Festlegung auf eine Sprache oder ein Framework.

## 6. Werkzeuge und Befehle

Das Projekt dokumentiert die konkret gewählten Werkzeuge und Befehle:

- **Testframework:** `ExUnit`
- **Assertion-Bibliothek:** `ExUnit.Assertions` (eingebaut), Property-Tests mit
  `StreamData`
- **Runner-Befehl:** `mix test` (mit `MIX_HOME=$PWD/.tools/mix` für die
  projektlokale Mix-Installation)
- **Befehl für Hook oder CI:** `mix test`

Die Gate-Konfiguration muss denselben dokumentierten Prüfauftrag ausführen.
Werkzeug- und Befehlsnamen sind projektspezifisch; dieses Konzept schreibt
keine Sprache, Laufzeit oder Implementierung vor.

## 7. Testdaten und Mocking

- Testdaten sind deterministisch, nachvollziehbar und auf den Testfall
  beschränkt.
- Echte Secrets, Zugangsdaten und personenbezogene Daten gehören weder in
  Testdateien noch in Testausgaben. Verwende ausschließlich geeignete
  Platzhalter oder synthetische Daten.
- Mocks und andere Testdoubles werden an Systemgrenzen eingesetzt, nicht
  wahllos für interne Zusammenarbeit. So bleiben Tests aussagekräftig, ohne
  Implementierungsdetails unnötig festzuschreiben.
- Tests müssen ihre benötigten Daten und Vorbedingungen selbst kontrollieren;
  sie dürfen nicht stillschweigend von einem zufälligen lokalen Zustand
  abhängen.

## 8. Abdeckung

Projektvorgabe: **Mindestschwelle `{{coverage-schwelle}}`**.

Eine Unterschreitung braucht eine dokumentierte Entscheidung mit Begründung
und Umfang. Coverage ist ein Hinweis auf geprüften Code, kein Beleg dafür,
dass die geprüften Erwartungen fachlich richtig sind. Nach den
[Grundprinzipien](principles.md#gate-manipulation) gelten Coverage-Ausnahmen
ohne dokumentierte Entscheidung bereits als Regelverstoß.

## 9. Tests im Gate und Nachweis

Vor einem Merge müssen die für die Änderung relevanten Tests erfolgreich
laufen. Das Projekt legt fest, welche Unit-, Integrations- und
End-to-End-Tests im Hook oder in der CI verpflichtend sind; eine ausgelassene
Ebene ist nach Abschnitt 2 begründet.

Für den Gate-Nachweis werden mindestens festgehalten:

- der tatsächlich ausgeführte Befehl,
- der Exit-Code,
- die aussagekräftige Log-Ausgabe oder ein dauerhafter Verweis darauf,
- der Stand, auf dem der Lauf ausgeführt wurde.

Der Nachweis muss zum geprüften Änderungsstand gehören. Ein früherer Lauf oder
ein Ergebnis von einem anderen Stand ersetzt ihn nicht.

### Nachweis an eine Invariante binden, nicht an eine Revision

Ein Nachweis, der den aktuellen HEAD nennt, veraltet mit jedem Commit, der
nur Voten, Nachweise oder Dokumentation hinzufuegt. Der Nachweis wird dann
zum Anlass fuer eine weitere Gate-Runde, obwohl sich am geprueften Code nichts
geaendert hat.

Ein Nachweis nennt deshalb:

- die Revision, die die geprueften Dateien zuletzt geaendert hat,
- den Befehl, der ihre Unveraendertheit belegt, samt Ausgabe,
- die Regel, dass er neu zu erzeugen ist, sobald sich eine der geprueften
  Dateien aendert.

Ein pruefender Agent, der eine Revision statt einer Invariante nennt, liefert
einen Nachweis, der beim naechsten Commit ungueltig wird. Das ist ein Befund.

### Nachweise müssen versioniert sein

Ein Protokoll, das nur unter `tmp/`, `/tmp` oder in einem anderen
ignorierten Verzeichnis liegt, ist **kein** dauerhafter Verweis. Der
Prüfer kann es nicht zitieren, und nach einem Klon existiert es nicht mehr.
Nachweise gehören deshalb versioniert ins Repository, nach
`docs/nachweise/<task-id>.md`. Das Votum selbst steht als Kommentar im
Backlog-Task.

Ein Nachweis, der eine Revision nennt, veraltet bei jedem weiteren Commit.
Besser ist es, ihn an eine Invariante zu binden: Nenne die Revision, die
die geprüften Dateien zuletzt geändert hat, den Befehl, der ihre
Unverändertheit belegt, und die Regel, dass der Nachweis neu zu erzeugen ist,
sobald sich eine der geprüften Dateien ändert.

```text
Letzte Aenderung der geprueften Dateien: <revision>
Befehl: git diff --name-only <revision>..HEAD -- <gepruefte Pfade>
Ausgabe: (leer)
Regel: Aendert ein Commit eine der geprueften Dateien, ist dieser
        Nachweis neu zu erzeugen.
```

Inhalt in Codeblöcken muss ebenfalls gerade eingerückt sein. Das
Normalisierungsskript fasst Codeblöcke bewusst nicht an, weil eine
Verschiebung um ein Leerzeichen ASCII-Diagramme zerstören würde.

Die allgemeinen Gate-Nachweise sind in
[Projektstart](project-start.md#6-task-abschluss-und-nachweise) beschrieben.

Die projektweite Abnahme mit den zugehörigen Durchlauf- und
Nachweis-Kriterien steht im [Abnahme-Katalog](abnahme.md).
