*** Settings ***
Documentation     Akzeptanztests für die Rabattberechnung (ATDD-Beispiel).
Resource          resources/rabatt.resource


*** Test Cases ***
VIP-Kunde erhält Rabatt
    [Documentation]    Als Vertrieb möchte ich für VIP-Kunden 10 % Rabatt,
    ...                damit der Endpreis korrekt ist.
    Given Ein Produkt mit Grundpreis 100.00
    And Der Kunde ist in Gruppe VIP
    When Der Endpreis wird berechnet
    Then Der Endpreis soll 90.00 sein

Standardkunde zahlt Grundpreis
    [Documentation]    Ohne Rabattregel bleibt der Grundpreis unverändert.
    Given Ein Produkt mit Grundpreis 100.00
    And Der Kunde ist in Gruppe Standard
    When Der Endpreis wird berechnet
    Then Der Endpreis soll 100.00 sein
