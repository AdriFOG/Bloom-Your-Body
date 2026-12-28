# Biblioteca de Bloom Your Body

Esta rama parte del lector de PDFKit y del catálogo de cinco guías de `7b3cfe2824a527ccd7482417e595c919fcacceff`. Las tres fichas de libros, los índices y las diez lecturas breves se incluyen en el mismo `library.json`. El lector anterior puede ignorar los campos opcionales. Las fichas nuevas y las lecturas de Mini requieren la app actualizada.

## Procedencia de las ediciones

| Libro y página del autor | PDF original en inglés | Páginas | Capítulos |
|---|---|---:|---:|
| [Zen To Done](https://zenhabits.net/zen-to-done/) | [Zen Habits](https://zenhabits.net/files/Zen-to-Done.pdf) | 83 | 17 |
| [The Little Book of Contentment](https://zenhabits.net/little-book/) | [Archivo del autor](https://zenhabits.s3.amazonaws.com/Little%20Book%20of%20Contentment.pdf) | 111 | 22 |
| [The One Skill](https://zenhabits.net/lg/) | [Archivo del autor](https://zenhabits.s3.amazonaws.com/The%20One%20Skill%20-%20Leo%20Babauta.pdf) | 76 | 21 |

Leo Babauta declara en [Uncopyright](https://zenhabits.net/uncopyright/) que permite la reutilización y adaptación de su blog y sus ebooks. La [declaración de 2008](https://zenhabits.net/open-source-blogging-feel-free-to-steal-my-content/) incluye expresamente Zen To Done y trata las solicitudes de traducción. Las otras dos ediciones confirman el permiso en las páginas 2 y 3 respectivamente. La ficha comercial de Zen To Done distingue la edición impresa ajena al autor. Aquí se usa el PDF que ofrece el propio dominio de Zen Habits.

Bloom tradujo los títulos de capítulo y diez fragmentos del inglés al español. Cada cita indica la página física del PDF, contando la portada como 1. Los relatos, las preguntas y las tres ilustraciones de píxeles son originales de Bloom. El diseño del PDF de Zen To Done se acredita a James Wondrack en la página 83. No se han extraído imágenes, tipografías, citas de terceros ni maquetaciones para crear el material de Bloom. Los originales se abren desde los servidores del autor y no se incorporan como binarios al repositorio. No se compraron ediciones ni se usaron traducciones de terceros. No se atribuye a Babauta la autoría de los relatos o el aval de la aplicación.

Las cinco guías sanitarias, de autoestima y economía conservan sus identificadores, direcciones y páginas iniciales. Se enlazan desde sus instituciones sin traducir ni adaptar su contenido. No se les aplica la declaración de Babauta. La dirección histórica de OPS entregó HTML en la comprobación. Para `estres` hay una [segunda URL de la OMS](https://www.who.int/docs/default-source/mental-health/sh-2020-spa-3-web.pdf) que entrega un PDF de 132 páginas. La disponibilidad externa puede variar. CONDUSEF respondió con un PDF de tres páginas y también devolvió un 503 en un intento posterior.

## Contrato con hábitos

La resolución de lecturas es local y solo de lectura. No depende de importar código de otra rama. Las misiones actuales reciben UUID nuevos durante el reinicio diario. La integración se basa en `edition.chapters[].reading.id`, un identificador semántico estable que el proveedor de hábitos podrá guardar como etiqueta opcional. No se debe usar el texto visible, un UUID, la fecha, el índice del arreglo o el número de página como identificador.

| Categoría | Etiquetas estables |
|---|---|
| `salud` | `agua`, `paseo`, `fruta` |
| `higiene` | `cara`, `dientes`, `manos` |
| `tareas` | `cama`, `ventana`, `orden`, `saludo` |

- La pantalla de hoy ofrece `MiniReadingList(category: category)` al pie de cada categoría, fuera de la acción que marca misiones. La lista completa y la lectura diaria se abren desde Biblioteca.
- Para un hábito concreto, usar `MiniSelection.match(tag: "paseo")` y, si devuelve un valor, mostrar `MiniReadingView(pick: valor)` mediante un enlace independiente. Una etiqueta desconocida devuelve nil. Se puede omitir el enlace o consultar `MiniSelection.options(category: "salud")`.
- Una lectura no escribe en MissionStore, no completa tareas, no otorga XP, no modifica rachas ni programa avisos. No hay migración del progreso del usuario. El campo `mission` es una descripción editorial.
- Para cambiar de edición se deben revisar el permiso de la nueva fuente, el SHA-256, el número de páginas y los destinos de capítulos y fragmentos. El catálogo remoto puede actualizar guías de los dominios institucionales previstos. No puede sobrescribir los libros fijados ni las lecturas de la app.

## Persistencia y privacidad

Se conservan `library.catalog`, `library.last`, `library.page.<id>`, `library.source.<id>` y `Caches/bloom-<id>.pdf`. Una consulta desde el índice o desde Mini abre el capítulo sin alterar el último libro ni su marcador. La lectura normal usa y actualiza el marcador. Se valida un PDF antes de reemplazar la caché. Las guías usan la caché temporal anterior, que iOS puede purgar.

La primera apertura del original de un libro requiere red. Bloom valida el archivo, su huella y las páginas antes de guardarlo en Application Support/BloomBooks con protección de archivos y exclusión de copias de seguridad. Las lecturas de Mini incluyen el texto y el fragmento en el paquete. No necesitan red. El acceso directo desde una categoría no refresca el catálogo. Abrir Biblioteca intenta actualizar las guías desde GitHub. La sesión de red es efímera, sin almacenamiento de cookies, credenciales o caché HTTP. No se envían el nombre del héroe, el progreso ni las etiquetas de hábitos. Los servidores sí pueden observar las solicitudes de catálogo o PDF y la IP de red.

## Pruebas

Desde la raíz, con Swift y Python 3, ejecutar las comprobaciones sin IPA.

    python3 Tests/validate_library.py
    folder="$(mktemp -d)"
    cp BloomYourBody/Resources/library.json "$folder/"
    swiftc -swift-version 5 -warnings-as-errors BloomYourBody/Models/Mission.swift BloomYourBody/Models/LibraryCatalog.swift Tests/LibraryChecks.swift -o "$folder/LibraryChecks"
    "$folder/LibraryChecks"

Para comprobar archivos reales instalar PyMuPDF y guardar en una carpeta local los PDF indicados en el catálogo, con nombres `ztd.pdf`, `contentment.pdf`, `skill.pdf`, `habitos.pdf`, `higiene.pdf`, `estima.pdf`, `dinero.pdf` y `estres.pdf`. Para el último usar la alternativa si la primera URL sigue devolviendo HTML.

    python3 Tests/validate_library.py --pdf-dir "$pdfs"
    BLOOM_PDF_DIR="$pdfs" "$folder/LibraryChecks"

La prueba Swift carga el recurso mediante Bundle.main y ejecuta la lógica de selección y almacenamiento del lector. Sustituye la descarga por archivos de prueba y PDFKit por una comparación de bytes. El control Python revisa rutas de navegación estáticas y comprueba opcionalmente formato, páginas y hashes. No simula pulsaciones.

### Pendiente en iPhone o simulador

1. Con una instalación de pruebas con marcadores y XP conocidos abrir Aventura → Biblioteca. Verificar que se mantienen el último libro y los marcadores antiguos. Probar la actualización manual.
2. En una instalación sin descargas, desconectar la red. Desde Salud, Higiene y Tareas abrir Leer con Mini. Comprobar las diez sugerencias y volver sin cambios en misiones o XP.
3. Con red abrir cada libro, mover el control de página y regresar. Desde un relato consultar un capítulo distinto. Volver y usar Continuar leyendo. Debe aparecer la página marcada antes de la consulta.
4. Activar modo avión, cerrar y abrir la app. Revisar los tres libros, las guías en caché y las lecturas integradas. Un original aún no descargado debe permitir reintentar sin perder el relato.
5. Revisar portada, texto grande, VoiceOver, zoom y navegación PDFKit en pantalla pequeña. Confirmar que interrumpir una descarga, recibir HTML o quedarse sin espacio no reemplaza una copia válida ni cambia los XP.
