# Lean Six Sigma Framework

## DMAIC-Zyklus fuer Code Audits

| Phase | Anwendung im Code Audit |
|-------|-------------------------|
| **D**efine | Problem definieren: Was ist "Waste" in dieser Codebase? |
| **M**easure | Metriken erfassen: LOC, Duplikate, Dateigrössen, Referenzen |
| **A**nalyze | Root Cause: WARUM existieren Duplikate/Waste? |
| **I**mprove | Konkrete Fixes mit messbarem Impact |
| **C**ontrol | Hooks/CI zur Verhinderung von Regression |

## Die 8 Waste-Typen (TIMWOODS) im Code

| Waste | Code-Manifestation | Erkennungsmethode |
|-------|-------------------|-------------------|
| **T**ransport | Unnoetige Datei-Verschiebungen, Copy-Paste Code | Grep nach identischen Bloecken |
| **I**nventory | Ungenutzte Dateien, tote Imports, orphaned Code | Referenz-Analyse |
| **M**otion | Komplexe Navigation, verstreute Logik | Dependency Graph |
| **W**aiting | Blockierte Features, unfertige Implementierungen | `_WIP`, `TODO`, `FIXME` Suche |
| **O**ver-production | Duplikate, mehrfache Implementierungen | Funktions-Signatur-Vergleich |
| **O**ver-processing | Over-Engineering, unnoetige Abstraktion | Doku:Code Ratio |
| **D**efects | Bekannte Bugs, technische Schulden | Issue-Tracker, FIXME |
| **S**kills (unused) | Disconnected Functions, unused exports | Call-Graph Analyse |

## Sigma-Level Mapping

| Sigma | DPMO | Code-Qualitaet |
|-------|------|----------------|
| 1σ | 690,000 | Chaos - fast jede Datei hat Probleme |
| 2σ | 308,000 | Schwach - viele Verstoesse |
| 3σ | 66,800 | Durchschnitt - erkennbare Struktur |
| 4σ | 6,210 | Gut - wenige isolierte Probleme |
| 5σ | 233 | Sehr gut - nur Kleinigkeiten |
| 6σ | 3.4 | Enterprise-Ready - nahezu perfekt |
