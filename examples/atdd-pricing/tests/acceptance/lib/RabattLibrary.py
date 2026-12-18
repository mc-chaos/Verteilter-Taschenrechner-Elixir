"""Robot-Keyword-Library für die Rabatt-Demo (ATDD)."""

from __future__ import annotations

import sys
from pathlib import Path

# Ermöglicht direkten Import des Demo-Testobjekts ohne Paketinstallation.
_SRC = Path(__file__).resolve().parents[3] / "src"
if str(_SRC) not in sys.path:
    sys.path.insert(0, str(_SRC))

from pricing_demo.pricing import berechne_endpreis  # noqa: E402


class RabattLibrary:
    """Fachliche Keywords für Rabatt-Akzeptanztests."""

    def __init__(self) -> None:
        self._grundpreis: float | None = None
        self._kundengruppe: str | None = None
        self._endpreis: float | None = None

    def ein_produkt_mit_grundpreis(self, grundpreis: float) -> None:
        self._grundpreis = float(grundpreis)

    def der_kunde_ist_in_gruppe(self, kundengruppe: str) -> None:
        self._kundengruppe = kundengruppe

    def der_endpreis_wird_berechnet(self) -> None:
        if self._grundpreis is None or self._kundengruppe is None:
            raise ValueError("Grundpreis und Kundengruppe müssen gesetzt sein")
        self._endpreis = berechne_endpreis(self._grundpreis, self._kundengruppe)

    def der_endpreis_soll_sein(self, erwarteter_endpreis: float) -> None:
        if self._endpreis is None:
            raise AssertionError("Endpreis wurde noch nicht berechnet")
        expected = float(erwarteter_endpreis)
        if self._endpreis != expected:
            raise AssertionError(
                f"Erwarteter Endpreis {expected:.2f}, erhalten {self._endpreis:.2f}"
            )
