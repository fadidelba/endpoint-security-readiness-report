# Endpoint Security Readiness Report

Status: abgeschlossen und am 02.08.2026 auf `LAB-WIN-001` geprüft

## Zweck

Dieses lokale Windows-Lab prüft TPM, Secure Boot und den BitLocker-Status des
Systemlaufwerks und fasst die Ergebnisse in einem strukturierten
PowerShell-Objekt sowie einer CSV-Datei zusammen.

Das Projekt ist bewusst lesend. Es aktiviert, deaktiviert oder verändert keine
Sicherheitsfunktion und fragt keine Recovery- oder Schlüsselmaterialien ab.

## Dateien

- `Get-EndpointSecurityReadiness.ps1`: Einstiegspunkt für Live-Check und CSV
- `EndpointSecurityReadiness.psm1`: Sammlung, Bewertung und Export
- `tests/Test-EndpointSecurityReadiness.ps1`: sieben Tests ohne Zusatzmodule
- `docs/runbook.md`: sichere Durchführung in der privaten Windows-VM

## Verwendung

In Windows PowerShell als Administrator:

```powershell
.\tests\Test-EndpointSecurityReadiness.ps1
$report = .\Get-EndpointSecurityReadiness.ps1
$report | Format-List
```

Die Live-Prüfung verwendet ausschließlich die Windows-Cmdlets `Get-Tpm`,
`Confirm-SecureBootUEFI` und `Get-BitLockerVolume`. Aus deren Ergebnissen
werden nur ungefährliche Statusfelder in den Report übernommen.

## Bewertungslogik

| Bereich | `Ready`, wenn … |
|---|---|
| TPM | vorhanden und bereit |
| Secure Boot | aktiviert |
| BitLocker | Schutz aktiv und Volume vollständig verschlüsselt |
| Gesamt | alle drei Bereiche `Ready` |

Ein Ergebnis `ActionRequired` ist ein Diagnosebefund, kein automatischer Fix.
Vor jeder späteren Konfigurationsänderung müssen Risiko, Recovery-Verfahren
und Rollback separat geplant werden.

## Verifiziertes Ergebnis

Der Live-Lauf auf der privaten Windows-11-Pro-ARM64-VM bestand alle sieben
automatisierten Tests. TPM und Secure Boot waren bereit. Das Systemlaufwerk
war mit XTS-AES-128 vollständig verschlüsselt, meldete jedoch
`ProtectionStatus: Off`. Der Report bewertete BitLocker und damit den
Gesamtzustand korrekt als `ActionRequired`.

Vollständige Verschlüsselung und aktiver Schutz sind zwei getrennte Zustände.
Die genaue Ursache für `ProtectionStatus: Off` wurde in diesem rein lesenden
Lab nicht verändert oder durch das Anzeigen von Key-Protektoren weiter
untersucht.

## Grenzen

- nur ein lokales Windows-System und ein Laufwerk pro Aufruf
- keine Intune-, Entra-ID- oder Unternehmensumgebung
- keine Aussage über TPM-Attestation in einer virtuellen Maschine
- die Bewertungslogik ist eine transparente Lab-Regel, keine vollständige
  Unternehmens-Sicherheitsbaseline

## Dokumentation

- `example-output.csv`: bereinigte Beispielausgabe des Live-Laufs
- `docs/lab-report.md`: Anforderung, Testmatrix, Befund und Grenzen
- `docs/blog-draft.md`: veröffentlichungsfähiger Artikelentwurf
- `docs/runbook.md`: sichere Durchführung ohne Recovery-Material

Das Projekt enthält keine Kennwörter, TPM-OwnerAuth-Werte, BitLocker-Key-
Protektoren, Recovery Passwords oder Recovery Keys.
