# Laborbericht: Endpoint Security Readiness Report

**Lab-ID:** LOCAL-PS-002  
**Datum:** 02.08.2026  
**Status:** abgeschlossen und lokal geprüft  
**Version:** 1.0

## Ziel und Anforderung

Ein Support- oder Endpoint-Administrator soll den lokalen Zustand von TPM,
Secure Boot und BitLocker wiederholbar erfassen und getrennt bewerten können.

Akzeptanzkriterien:

- strukturierte PowerShell-Ausgabe
- CSV-Export
- getrennte Bewertung der drei Sicherheitsbereiche
- Gesamtbewertung nur dann `Ready`, wenn alle Bereiche bereit sind
- kontrollierter Fehler bei ungültigem Exportordner
- keine Abfrage von TPM-OwnerAuth, BitLocker-Key-Protektoren, Recovery
  Passwords oder Recovery Keys
- automatisierte Positiv- und Negativtests ohne Zusatzmodule

## Laborumgebung

| Komponente | Stand |
|---|---|
| Gerät | private VM `LAB-WIN-001` |
| Betriebssystem | Windows 11 Pro ARM64, Build 26200 |
| PowerShell | 7.6.4 |
| Virtualisierung | VMware Fusion auf Apple Silicon |
| Firmware-Sicherheit | UEFI Secure Boot und virtuelles TPM 2.0 |
| Daten | ausschließlich lokale Testdaten |

Es wurden weder Firmengeräte noch Firmenkonten oder produktive Daten
verwendet.

## Umsetzung

Der Live-Check verwendet drei lokale Windows-Cmdlets:

- `Get-Tpm`
- `Confirm-SecureBootUEFI`
- `Get-BitLockerVolume`

Aus den Ergebnissen übernimmt das Modul nur die für die Bewertung notwendigen
Statuswerte. Schlüssel- und Recovery-Material gehört bewusst nicht zum
Report.

Die Bewertung ist transparent:

| Bereich | `Ready`, wenn … |
|---|---|
| TPM | vorhanden und bereit |
| Secure Boot | aktiviert |
| BitLocker | Schutzstatus `On` und Volume `FullyEncrypted` |
| Gesamt | alle drei Bereiche `Ready` |

## Testmatrix

| ID | Testfall | Erwartetes Ergebnis | Ergebnis |
|---|---|---|---|
| T01 | alle Eingaben bereit | Gesamtstatus `Ready` | bestanden |
| T02 | TPM nicht bereit | TPM `ActionRequired` | bestanden |
| T03 | Secure Boot deaktiviert | Secure Boot `ActionRequired` | bestanden |
| T04 | BitLocker-Schutz aus | BitLocker `ActionRequired` | bestanden |
| T05 | Reporteigenschaften prüfen | kein Recovery- oder Owner-Material | bestanden |
| T06 | CSV-Roundtrip | Gesamtstatus bleibt erhalten | bestanden |
| T07 | Zielordner fehlt | kontrollierter Fehler | bestanden |

Der finale Testlauf endete mit `RESULT: 7/7 tests passed.`

## Live-Ergebnis

| Prüfpunkt | Ergebnis | Bewertung |
|---|---|---|
| TPM vorhanden | `True` | `Ready` |
| TPM bereit | `True` | `Ready` |
| Secure Boot | `True` | `Ready` |
| BitLocker Volume | `FullyEncrypted` | allein noch kein aktiver Schutz |
| Verschlüsselungsmethode | `XtsAes128` | dokumentierter Ist-Zustand |
| Verschlüsselungsgrad | `100` Prozent | vollständig verschlüsselt |
| BitLocker Protection | `Off` | `ActionRequired` |
| Gesamt | — | `ActionRequired` |

## Diagnose

Das wichtige Ergebnis ist kein Skriptfehler, sondern die Trennung zweier
BitLocker-Zustände: Das Laufwerk ist vollständig verschlüsselt, der Schutz ist
aber nicht aktiv. Microsoft beschreibt `ProtectionStatus: Off` bei einem
verschlüsselten Volume als Zustand, in dem der Volume-Schlüssel nicht aktiv
durch einen Key-Protektor gesichert ist. Das ist unter anderem mit
deaktivierten beziehungsweise ausgesetzten Key-Protektoren vereinbar.

Die genaue Ursache wurde nicht behauptet. Dieses Lab fragte bewusst keine
Key-Protektoren ab und veränderte die Konfiguration nicht.

Quellen:

- [Microsoft: GetProtectionStatus method](https://learn.microsoft.com/en-us/windows/win32/secprov/getprotectionstatus-win32-encryptablevolume)
- [Microsoft: BitLocker operations guide](https://learn.microsoft.com/en-us/windows/security/operating-system-security/data-protection/bitlocker/operations-guide)

## Risiko und Rollback

Die Prüfung war rein lesend. Als einzige Änderung entstand eine CSV-Datei im
Projektordner; sie kann gefahrlos gelöscht werden. Der bekannte VM-Snapshot
blieb unverändert.

Der Schutz wurde nicht automatisch mit `Resume-BitLocker` aktiviert. Vor
einer solchen Änderung müssen Recovery-Verfahren, Key-Protektor-Zustand,
VM-/TPM-Grenzen und ein getesteter Rückweg separat geklärt werden.

## Grenzen

- nur eine private Windows-11-ARM64-VM geprüft
- virtuelles TPM statt physischer Unternehmenshardware
- keine TPM-Attestation geprüft
- keine Intune-, Entra-ID- oder Produktionsumgebung
- keine Ursache für den deaktivierten BitLocker-Schutz behauptet
- keine automatische Korrektur

## Ergebnis

Alle Akzeptanzkriterien wurden erfüllt. Das Projekt zeigt, warum eine
Sicherheitsprüfung nicht beim Feld `FullyEncrypted` enden darf: Der aktive
Schutzstatus muss separat bewertet werden.
