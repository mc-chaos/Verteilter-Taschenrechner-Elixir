*** Settings ***
Library    ../lib/RabattLibrary.py


*** Keywords ***
Ein Produkt mit Grundpreis ${grundpreis}
    RabattLibrary.Ein Produkt Mit Grundpreis    ${grundpreis}

Der Kunde ist in Gruppe ${kundengruppe}
    RabattLibrary.Der Kunde Ist In Gruppe    ${kundengruppe}

Der Endpreis wird berechnet
    RabattLibrary.Der Endpreis Wird Berechnet

Der Endpreis soll ${erwarteter_endpreis} sein
    RabattLibrary.Der Endpreis Soll Sein    ${erwarteter_endpreis}
