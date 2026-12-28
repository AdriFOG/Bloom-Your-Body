# Bloom Your Body

App iOS en SwiftUI para completar misiones diarias, ganar XP y subir de nivel.

## Características (v1)

- Intro cinematográfica la primera vez que se acepta entrar al mundo de Oz
- Creador de héroe en pixel art, con broche de flor que crece según el nivel
- Misiones fáciles en 3 categorías: **Salud**, **Higiene** y **Tareas**
- Marcar / desmarcar misiones (+10 XP o -10 XP)
- Subir de nivel cada 100 XP; faltar un día no baja de nivel
- Hechizo diario opcional de Mini contra el Comandante de la Pereza y el Rey Demonio, con lectura por tramos o trazado
- Avisos locales de Mini, que se pueden apagar
- Persistencia local (UserDefaults)
- Las misiones se reinician automáticamente cada día
- Sin cuentas ni servidor
- Textos en español
- Nunca se pide peso ni calorías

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
- `BloomYourBody/Views/HeroCreatorView.swift` — Creador de héroe
- `BloomYourBody/Views/ReadingSpellView.swift` — Hechizo de lectura
- `BloomYourBody/Store/MiniNotificationStore.swift` — Avisos locales de Mini
- `BloomYourBody/Resources/` — `dark.mp3`, `music.mp3` y la fuente VT323
- `prototipo/` — HTML y audio de referencia

## Biblioteca

En **Aventura → Biblioteca** se encuentran los libros de Leo Babauta, las lecturas de Mini y las guías oficiales. También se puede entrar desde cada categoría de misiones. Las lecturas breves funcionan desde la primera apertura sin internet. Los libros completos están en inglés y se descargan al abrirlos. La lectura libre es opcional y no cambia los XP.

En **Aventura → Hechizo de lectura**, Mini ofrece una serie de cinco páginas traducidas de Leo Babauta. Cada victoria da 30 XP una sola vez, con un máximo de una página al día. Se puede posponer, releer y usar el modo sin trazado. Solo avanzar demasiado rápido al trazar cuesta un corazón del combate.

[Fuentes, permisos, etiquetas de integración y pruebas de la rama feature/biblioteca](BIBLIOTECA.md)

El workflow de GitHub Actions está en `.github/workflows/build.yml`.

Para probar la biblioteca por separado, descarga el artefacto `BloomYourBody-iOS` de la ejecución exitosa de `feature/biblioteca` en Actions. Descomprime el ZIP e instala la IPA sin firmar con tu método de firma habitual. Consulta [las pruebas en iPhone](BIBLIOTECA.md#pendiente-en-iphone-o-simulador) antes de integrar la rama de hábitos.
