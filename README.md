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
- En la pantalla principal, la flor del broche evoluciona de semilla a brote, capullo y flor, y celebra cada subida de nivel
- Hechizo diario opcional de Mini contra el Comandante de la Pereza y el Rey Demonio, con lectura por tramos o trazado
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
- `BloomYourBody/Views/LibraryView.swift` — Biblioteca y lector
- `BloomYourBody/Store/MiniNotificationStore.swift` — Avisos locales de Mini
- `BloomYourBody/Resources/` — `dark.mp3`, `music.mp3`, `library.json`, `spell-pages.json` y la fuente VT323
- `prototipo/` — HTML y audio de referencia

Rama de integración: **integracion/v1** (hacia **v1**)

El workflow de GitHub Actions está en `.github/workflows/build.yml`.

## Prueba de apariencia

En esta rama de integración, abre el catálogo y «Hablar con Mini otra vez». Comprueba la legibilidad de títulos, opciones, ayudas, selección y resultados de las seis preguntas tanto en modo claro como oscuro. El artefacto de Actions `BloomYourBody-iOS` contiene la IPA sin firmar para la prueba independiente.

## Biblioteca

En **Aventura → Biblioteca** se encuentran los libros de Leo Babauta, las lecturas de Mini y las guías oficiales. En **Aventura → Leer con Mini** están las diez lecturas breves, sin filtro de categoría. Las lecturas breves funcionan desde la primera apertura sin internet. Los libros completos están en inglés y se descargan al abrirlos. La lectura libre es opcional y no cambia los XP.

En **Aventura → Hechizo de lectura**, Mini ofrece una serie de cinco páginas traducidas de Leo Babauta. Cada victoria da 30 XP una sola vez, con un máximo de una página al día. Se puede posponer, releer y usar el modo sin trazado. Solo avanzar demasiado rápido al trazar cuesta un corazón del combate.

[Fuentes, permisos, etiquetas de integración y pruebas de la biblioteca](BIBLIOTECA.md)

Para probar la integración, descarga el artefacto `BloomYourBody-iOS` de la ejecución exitosa de `integracion/v1` en Actions. Descomprime el ZIP e instala la IPA sin firmar con tu método de firma habitual. Consulta [las pruebas en iPhone](BIBLIOTECA.md#pendiente-en-iphone-o-simulador).
