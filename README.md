# Bloom Your Body

App iOS en SwiftUI para completar misiones diarias, ganar XP y subir de nivel.

## Características (v1)

- Lista de misiones en 3 categorías: **Salud**, **Higiene** y **Tareas**
- Marcar / desmarcar misiones (+10 XP o -10 XP)
- Subir de nivel cada 100 XP
- Persistencia local (UserDefaults)
- Las misiones se reinician automáticamente cada día
- Sin cuentas ni servidor
- Textos en español
- Intro cinematográfica la primera vez que se acepta entrar al mundo de Oz

## Cómo abrir el proyecto

1. Clona el repositorio
2. Abre `BloomYourBody.xcodeproj` en Xcode (si no existe, créalo desde Xcode apuntando a la carpeta `BloomYourBody`)
3. Selecciona un simulador y corre la app

## Estructura

- `BloomYourBody/BloomYourBodyApp.swift` — Punto de entrada
- `BloomYourBody/Models/Mission.swift` — Modelo de misión
- `BloomYourBody/Store/MissionStore.swift` — Lógica, XP, niveles y persistencia
- `BloomYourBody/Views/ContentView.swift` — Interfaz principal
- `BloomYourBody/Intro/` — Intro SwiftUI (escenas, audio, háptica, Saltar y Silenciar)
- `BloomYourBody/Resources/` — `dark.mp3`, `music.mp3` y la fuente VT323
- `prototipo/` — HTML y audio de referencia de la intro

Rama de desarrollo: **base**

El workflow de GitHub Actions está en `.github/workflows/build.yml`.
