"""Einfache Preisberechnung für Akzeptanztest-Demos."""


def berechne_endpreis(grundpreis: float, kundengruppe: str) -> float:
    """Berechne den Endpreis anhand der Kundengruppe.

    VIP-Kunden erhalten 10 % Rabatt. Andere Kundengruppen zahlen den Grundpreis.
    """
    rabatt = 0.10 if kundengruppe.strip().lower() == "vip" else 0.0
    endpreis = grundpreis * (1 - rabatt)
    return round(endpreis, 2)
