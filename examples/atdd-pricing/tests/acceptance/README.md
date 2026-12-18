# Akzeptanztests (Robot Framework / ATDD)

Dieses Verzeichnis enthält fachliche Akzeptanztests als Robot-Framework-Suites.

## Ausführen

Aus dem Beispielverzeichnis `examples/atdd-pricing`:

```bash
uv sync
uv run robot --pythonpath src -d reports tests/acceptance
```

`reports/` enthält die Robot-Ausgaben und wird durch die `.gitignore` des
Projekts ignoriert.

## Struktur

- `*.robot` — fachliche Akzeptanzszenarien (Given/When/Then)
- `resources/*.resource` — wiederverwendbare Keywords/Variablen
- `lib/*.py` — kleine Glue-Keyword-Library zum Testobjekt unter
  `examples/atdd-pricing/src/`
