# Phase 1: Context (Codebase-Analyse)

**Ziel**: Verstehen WAS bereits existiert — BEVOR Fragen gestellt werden.

**Schritte**:

1. **Relevante Dateien finden**
   ```python
   # Suche nach verwandtem Code
   Grep(pattern='[keyword]', path='src/')
   Glob(pattern='**/*[component]*.{ts,tsx}')
   ```

2. **Patterns identifizieren**
   ```
   Analysiere:
   - State Management (Redux, Zustand, Context?)
   - API Calls (fetch, axios, react-query?)
   - Styling (CSS Modules, Tailwind, styled-components?)
   - Testframework (Jest, Vitest, Playwright?)
   ```

3. **Abhängigkeiten dokumentieren**
   ```
   - Welche Module müssen erweitert werden?
   - Welche neuen Dependencies nötig?
   - Welche bestehenden Komponenten wiederverwendbar?
   ```

4. **Secrets & Environment prüfen (KI-017)**
   ```
   Wenn dotenv/env-config verwendet wird:
   - .env.example vorhanden? Wenn nein → erstellen
   - .gitignore: .env blockiert? .env.example erlaubt (!.env.example)?
   - Flutter: .env NICHT in pubspec.yaml assets (Secrets landen im APK/IPA)
   - Keine hardcoded Keys in AndroidManifest.xml, Info.plist, oder Code
   - Kein Service Role Key / Admin Key in Client-Apps
   ```

4. **Output erstellen**
   ```
   .specs/[feature-name]/context.md
   ```

**Context Template**:
```markdown
# Context: [Feature Name]

## Relevante Dateien
| Datei | Zweck | Änderung nötig |
|-------|-------|----------------|
| src/components/Auth.tsx | Auth-Komponenten | Erweitern |
| src/api/auth.ts | API-Calls | Neue Funktion |

## Erkannte Patterns
- **State**: Zustand mit persist middleware
- **API**: React Query mit custom hooks
- **Styling**: Tailwind CSS
- **Tests**: Vitest + React Testing Library

## Abhängigkeiten
- Bestehend: react-query, zustand
- Neu benötigt: keine

## Secrets & Environment (KI-017 Checklist)
- [ ] `.env.example` vorhanden mit allen nötigen Variablen
- [ ] `.gitignore` blockiert `.env` aber erlaubt `.env.example` (`!.env.example`)
- [ ] Keine Secrets in Build-Assets (Flutter: `.env` NICHT in `pubspec.yaml` assets)
- [ ] Keine hardcoded API Keys in Manifest/Config-Dateien
- [ ] Kein Service Role Key in Client-Apps

## Wiederverwendbare Komponenten
- `<Button>` für Aktionen
- `<Form>` für Eingaben
- `useAuth()` Hook für Auth-State
```
