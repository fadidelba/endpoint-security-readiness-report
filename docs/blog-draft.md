# Vollständig verschlüsselt – und trotzdem nicht geschützt

Bei meinem zweiten lokalen Windows-Lab wollte ich drei Sicherheitsmerkmale
einer privaten Windows-11-VM strukturiert prüfen: TPM, Secure Boot und
BitLocker. Der interessante Befund war kein fehlendes TPM und keine
deaktivierte Verschlüsselung. Das Laufwerk war zu 100 Prozent verschlüsselt –
und der BitLocker-Schutz trotzdem aus.

## Das Ziel

Ein einzelnes PowerShell-Objekt sollte beantworten:

- Ist ein TPM vorhanden und bereit?
- Ist Secure Boot aktiviert?
- Ist das Systemlaufwerk vollständig verschlüsselt und aktiv geschützt?

Der Report sollte diese Bereiche einzeln und insgesamt bewerten, eine CSV
erzeugen und keine Key- oder Recovery-Informationen anzeigen.

## Sichere Datenauswahl

Der Live-Check verwendet `Get-Tpm`, `Confirm-SecureBootUEFI` und
`Get-BitLockerVolume`. Aus deren Ergebnissen übernimmt das Skript nur
ungefährliche Statusfelder. TPM-OwnerAuth, BitLocker-Key-Protektoren,
Recovery Passwords und Recovery Keys werden nicht abgefragt.

Die Regel für BitLocker ist bewusst strenger als „verschlüsselt“:

```powershell
$bitLockerState = if (
    $BitLockerProtectionStatus -eq 'On' -and
    $BitLockerVolumeStatus -eq 'FullyEncrypted'
) {
    'Ready'
}
else {
    'ActionRequired'
}
```

## Sieben Tests vor dem Live-Lauf

Der Testlauf simuliert einen bereiten Zustand sowie drei negative Zustände:
TPM nicht bereit, Secure Boot aus und BitLocker-Schutz aus. Zusätzlich prüft
er den CSV-Roundtrip, einen ungültigen Zielordner und das Fehlen sensibler
Eigenschaften.

Der Endlauf auf `LAB-WIN-001` bestand alle sieben Tests.

## Der tatsächliche Befund

Der Live-Report lieferte:

```text
TpmState                      : Ready
SecureBootState               : Ready
BitLockerProtectionStatus     : Off
BitLockerVolumeStatus         : FullyEncrypted
BitLockerEncryptionMethod     : XtsAes128
BitLockerEncryptionPercentage : 100
BitLockerState                : ActionRequired
OverallState                  : ActionRequired
```

TPM und Secure Boot waren wie erwartet bereit. BitLocker zeigte aber zwei
unterschiedliche Wahrheiten: Die Datenblöcke waren vollständig verschlüsselt,
der Volume-Schlüssel wurde laut Schutzstatus jedoch nicht aktiv geschützt.

Microsoft beschreibt diesen Zustand bei einem verschlüsselten Volume unter
anderem für deaktivierte oder ausgesetzte Key-Protektoren. Weil das Lab keine
Key-Protektoren abfragte, dokumentiere ich diese Möglichkeit – nicht eine
unbewiesene Ursache.

## Warum das Skript nichts automatisch repariert

Ein Diagnosewerkzeug sollte aus einem Befund nicht ungefragt eine Änderung
machen. Das Aktivieren des Schutzes betrifft Startverhalten, TPM und
Recovery-Verfahren. Ohne vorher gesicherten und getesteten Rückweg wäre ein
automatisches `Resume-BitLocker` keine saubere Administration.

Das heutige Ergebnis lautet deshalb bewusst `ActionRequired`. Ein späterer,
getrennter Change kann Ursache, Recovery-Verfahren, Risiko und Rollback prüfen.

## Was ich mitnehme

`FullyEncrypted` und `ProtectionStatus: On` sind nicht dasselbe. Ein guter
Endpoint-Report prüft beides, bewertet negative Zustände sichtbar und bleibt
bei sicherheitsrelevanten Änderungen standardmäßig lesend.

Das ist weiterhin ein privates Lern-Lab und keine Erfahrung aus einer
produktiven Intune- oder Unternehmensumgebung.
