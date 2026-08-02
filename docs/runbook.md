# Runbook: Endpoint Security Readiness Report

## Ziel

Auf `LAB-WIN-001` werden ausschließlich lesend drei lokale
Sicherheitsmerkmale geprüft:

- TPM vorhanden und bereit
- Secure Boot aktiviert
- BitLocker-Schutzstatus des Systemlaufwerks

Das Skript exportiert nur Statuswerte. TPM-OwnerAuth, BitLocker-Key-Protektoren,
Recovery Passwords und Recovery Keys werden nicht abgefragt.

## Risiko und Rollback

Die Prüfung verändert keine Windows-Einstellung. Sie erzeugt lediglich eine
CSV-Datei im Projektordner. Der Rollback besteht aus dem Löschen dieser CSV.
Der bekannte Baseline-Snapshot bleibt unverändert verfügbar.

## Vorbereitung

1. VM starten und den bekannten Snapshot
   `Baseline-Windows11Pro-Tools-2026-07-30` prüfen.
2. Diesen vollständigen Projektordner in die VM kopieren.
3. **Windows PowerShell als Administrator** öffnen.
4. In den kopierten Projektordner wechseln.

## Durchführung

Zuerst die plattformunabhängigen Logik- und Exporttests ausführen:

```powershell
.\tests\Test-EndpointSecurityReadiness.ps1
```

Erwartung:

```text
RESULT: 7/7 tests passed.
```

Danach den erhöhten Live-Check starten:

```powershell
$report = .\Get-EndpointSecurityReadiness.ps1
$report | Format-List
```

Für die sichere Übernahme in den privaten Lernnachweis nur die bereits
gefilterten Eigenschaften ausgeben:

```powershell
$report | ConvertTo-Json
```

Der JSON-Block darf in den Chat kopiert werden. Keine zusätzlichen TPM- oder
BitLocker-Befehle ausführen und insbesondere keine Key-Protektoren oder
Recovery-Informationen anzeigen.

## Belege

Zwei Screenshots reichen:

1. der finale Testlauf mit `RESULT: 7/7 tests passed.`
2. die formatierte Reportausgabe mit `OverallState`

Nur das relevante PowerShell-Fenster aufnehmen. Vor der Veröffentlichung
prüfen, dass keine anderen Fenster, Benutzernamen, Kennwörter, Recovery Codes,
Product Keys oder Aktivierungsinformationen sichtbar sind.
