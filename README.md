# Bloom Your Body

App iOS en SwiftUI para completar hábitos, ganar XP y subir de nivel.

## Características

- Intro cinematográfica la primera vez que se acepta entrar al mundo de Oz
- Creador de héroe en pixel art, con broche de flor que crece según el nivel
- 20 cadenas de hábitos en cinco áreas: **Salud**, **Higiene**, **Autoestima**, **Economía** y **Psicología**
- Cada cadena tiene tres etapas: Fácil de empezar → Moderado → Avanzado
- Mini hace una charla de 6 preguntas y asigna 6 hábitos iniciales; se puede saltar o repetir desde el catálogo
- El catálogo permite activar, pausar o cambiar cadenas sin castigo, hasta 8 hábitos activos
- Cadencias diaria, semanal, mensual y cuando ocurra
- 10 XP por misión y 100 XP por nivel; faltar un día no baja de nivel
- Jardín de Oz con una flor distinta por cada hábito conquistado
- Hechizo de lectura contra el Comandante de la Pereza, con velocidad ajustable
- Avisos locales de Mini, que se pueden apagar
- Persistencia local
- Textos en español
- Nunca se pide peso ni calorías

## Cómo abrir el proyecto

1. Clona el repositorio
2. Abre `BloomYourBody.xcodeproj` en Xcode (si no existe, créalo desde Xcode apuntando a la carpeta `BloomYourBody`)
3. Selecciona un simulador y corre la app

## Estructura

- `BloomYourBody/BloomYourBodyApp.swift` — Punto de entrada
- `BloomYourBody/Models/Habit.swift` — Modelo de cadenas, etapas y cadencias
- `BloomYourBody/Models/HabitCatalog.swift` — Catálogo de 20 hábitos
- `BloomYourBody/Store/MissionStore.swift` — XP único, hábitos, migración y persistencia
- `BloomYourBody/Views/ContentView.swift` — Interfaz principal
- `BloomYourBody/Intro/` — Intro SwiftUI (escenas, audio, háptica, Saltar y Silenciar)
- `BloomYourBody/Views/HeroCreatorView.swift` — Creador de héroe
- `BloomYourBody/Views/ReadingSpellView.swift` — Hechizo de lectura
- `BloomYourBody/Store/MiniNotificationStore.swift` — Avisos locales de Mini
- `BloomYourBody/Resources/` — `dark.mp3`, `music.mp3` y la fuente VT323
- `prototipo/` — HTML y audio de referencia

Rama de desarrollo: **feature/habitos** (desde **v1**)

El workflow de GitHub Actions está en `.github/workflows/build.yml`.

## Prueba de apariencia

En la rama de hábitos, abre el catálogo y «Hablar con Mini otra vez». Comprueba la legibilidad de títulos, opciones, ayudas, selección y resultados de las seis preguntas tanto en modo claro como oscuro. El artefacto de Actions `BloomYourBody-iOS` contiene la IPA sin firmar para la prueba independiente.
