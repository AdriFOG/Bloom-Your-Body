import Foundation

enum HabitCatalog {
    static let defaultActiveIDs = ["salud.agua", "higiene.bucal", "autoestima.micrologros"]
    static let maxActive = 5
    static let leftoverTareaTitle = "Saludar a Mini al empezar el día"
    static let leftoverTareaKeyPrefix = "tareas.saludo"

    static let chains: [HabitChain] = [
        chain(
            id: "salud.agua", pillar: .salud, title: "Hidratación",
            cue: "Al sentarte a tu primera comida",
            cues: ["Al sentarte a tu primera comida", "Al despertar", "Al llenar tu vaso"],
            flower: "Lirio de agua",
            legacy: ["Beber un vaso de agua"],
            benefit: "Ayuda a prevenir la deshidratación. No se piden cantidades obligatorias; quien tenga una restricción médica de líquidos sigue esa indicación.",
            sources: ["CDC agua", "OMS bucal"],
            steps: [
                step(.facil, "Beber unos sorbos de agua.", "La primera comida sirve de señal inicial.", 30, "Beber un sorbo de agua.", .diaria, .manana),
                step(.moderado, "Dejar un vaso o botella de agua a la vista y beber agua también en las demás comidas.", "Los sorbos iniciales se repiten en las otras comidas, y la botella visible recuerda hacerlo.", 150, "Dejar el agua a la vista y beber un sorbo.", .diaria, .manana),
                step(.avanzado, "Preparar cada mañana el agua que llevarás y elegirla como bebida principal durante el día.", "La botella que ya está a la vista se prepara con anticipación para acompañar todo el día.", 240, "Preparar tu botella o vaso de agua.", .diaria, .manana)
            ]
        ),
        chain(
            id: "salud.sueno", pillar: .salud, title: "Sueño",
            cue: "Al empezar a prepararte para dormir",
            cues: ["Al empezar a prepararte para dormir", "Al bajar las luces", "Al dejar el teléfono"],
            flower: "Flor de luna",
            legacy: [],
            benefit: "Favorece un sueño suficiente y continuo.",
            sources: ["CDC sueño"],
            steps: [
                step(.facil, "Bajar las luces y dejar el teléfono cargando lejos de la cama.", "Prepararse para dormir marca el inicio del descanso.", 60, "Bajar las luces un momento.", .diaria, .noche),
                step(.moderado, "Dejar el teléfono 30 minutos antes de dormir y leer o estirarte suavemente.", "El mismo gesto de apartar el teléfono se adelanta y da paso a una actividad tranquila.", 600, "Apartar el teléfono un momento.", .diaria, .noche),
                step(.avanzado, "Mantener esa rutina nocturna y horarios regulares para acostarte y levantarte.", "La rutina tranquila se fija a una hora estable y se complementa con una hora regular de despertar.", 900, "Seguir tu señal de descanso de esta noche.", .diaria, .noche)
            ]
        ),
        chain(
            id: "salud.movimiento", pillar: .salud, title: "Movimiento y pausas",
            cue: "Al terminar un rato sentado",
            cues: ["Al terminar un rato sentado", "Al cerrar una tarea", "Al levantarte de la silla"],
            flower: "Girasol",
            legacy: ["Dar un paseo corto"],
            benefit: "Reduce el sedentarismo y las molestias de permanecer mucho tiempo en una postura. Cualquier cantidad de actividad física aporta beneficios.",
            sources: ["OMS actividad", "CDC pausas"],
            steps: [
                step(.facil, "Cambiar de postura o mover hombros y piernas, de pie o sentado.", "Terminar una tarea sentado interrumpe el tiempo sin moverse.", 45, "Mover hombros o cambiar de postura.", .diaria, .tarde),
                step(.moderado, "Convertir una de esas pausas en una caminata, baile o movimiento suave, y hacer otras dos pausas breves.", "La pausa ya conocida se alarga una vez y se repite en otros momentos del día.", 750, "Hacer una pausa breve de movimiento.", .diaria, .tarde),
                step(.avanzado, "Organizar una semana de actividad agradable, con caminatas más largas, algo de fuerza y pausas habituales.", "Las pausas y caminatas practicadas se convierten en un plan semanal adaptable.", 1500, "Anotar o revisar tu plan amable de movimiento.", .semanal, .tarde)
            ]
        ),
        chain(
            id: "salud.alimentos", pillar: .salud, title: "Alimentos nutritivos",
            cue: "Antes de una comida",
            cues: ["Antes de una comida", "Al preparar la mesa", "Al abrir la cocina"],
            flower: "Flor de manzano",
            legacy: ["Comer una fruta"],
            benefit: "Aumenta la variedad de alimentos nutritivos al añadir opciones. La app no pregunta peso, porciones medidas ni calorías.",
            sources: ["OMS dieta"],
            steps: [
                step(.facil, "Dejar a la vista una fruta, verdura u otro alimento nutritivo que tengas en casa.", "La comida habitual es el momento de preparar el alimento.", 60, "Dejar un alimento nutritivo a la vista.", .diaria, .tarde),
                step(.moderado, "Añadir ese alimento a la comida y variar entre frutas, verduras, legumbres o cereales integrales.", "El alimento preparado se incorpora a la misma comida y poco a poco se amplía la variedad.", 240, "Añadir un alimento nutritivo a tu comida.", .diaria, .tarde),
                step(.avanzado, "Planear dos o tres comidas sencillas de la semana y comprar o preparar los ingredientes.", "La variedad que ya se practica se organiza por adelantado para no depender de decidir cada día.", 1500, "Anotar una comida sencilla para esta semana.", .semanal, .manana)
            ]
        ),
        chain(
            id: "higiene.bucal", pillar: .higiene, title: "Cuidado bucal",
            cue: "Antes de acostarte",
            cues: ["Antes de acostarte", "Después de la cena", "Al entrar al baño por la noche"],
            flower: "Margarita",
            legacy: ["Cepillarse los dientes"],
            benefit: "Ayuda a prevenir caries y enfermedades de las encías.",
            sources: ["ADA", "OMS bucal"],
            steps: [
                step(.facil, "Preparar el cepillo con pasta fluorada y comenzar el cepillado nocturno.", "Ir a dormir activa el primer paso; es solo un comienzo y se invita a completar el cepillado siempre que sea posible.", 60, "Preparar el cepillo y empezar.", .diaria, .noche),
                step(.moderado, "Completar el cepillado de todas las zonas durante 2 minutos por la noche.", "El cepillo ya preparado reduce la dificultad y permite completar la limpieza.", 120, "Cepillarte un momento por la noche.", .diaria, .noche),
                step(.avanzado, "Cepillarte 2 minutos por la mañana y por la noche, y limpiar entre los dientes una vez al día.", "El cepillado nocturno se extiende a la mañana y se le añade la limpieza interdental.", 330, "Cepillarte al menos una vez hoy.", .diaria, .noche)
            ]
        ),
        chain(
            id: "higiene.manos", pillar: .higiene, title: "Manos y cuidado personal",
            cue: "Antes de comer",
            cues: ["Antes de comer", "Al llegar a casa", "Después de ir al baño"],
            flower: "Lavanda",
            legacy: ["Lavarse las manos"],
            benefit: "Reduce la transmisión de enfermedades y favorece la limpieza personal.",
            sources: ["CDC manos", "CDC higiene"],
            steps: [
                step(.facil, "Lavarte las manos con agua y jabón durante al menos 20 segundos.", "Sentarse a comer es una señal frecuente y fácil de recordar.", 40, "Lavarte las manos con agua y jabón.", .diaria, .tarde),
                step(.moderado, "Repetir el lavado después de ir al baño y al llegar a casa, y separar ropa limpia para el día siguiente.", "La técnica aprendida se aplica a otros momentos clave y prepara el cuidado personal.", 150, "Lavarte las manos en un momento clave.", .diaria, .tarde),
                step(.avanzado, "Mantener una rutina personal de baño, ropa limpia y lavado de manos en todos los momentos clave.", "La ropa preparada y los momentos clave ordenan una rutina completa, adaptada a cada persona.", 750, "Cuidar un gesto de tu rutina personal.", .diaria, .manana)
            ]
        ),
        chain(
            id: "higiene.habitacion", pillar: .higiene, title: "Habitación",
            cue: "Al levantarte",
            cues: ["Al levantarte", "Al abrir la ventana", "Al volver a tu cuarto"],
            flower: "Violeta",
            legacy: ["Hacer la cama", "Abrir la ventana un momento", "Guardar una cosa en su sitio"],
            benefit: "Mantiene un espacio de descanso agradable y ayuda a reducir polvo y alérgenos.",
            sources: ["CDC higiene", "Mayo cuarto", "CDC sueño"],
            steps: [
                step(.facil, "Abrir la ventana o guardar un objeto que esté fuera de lugar.", "Levantarse inicia el cuidado del espacio donde se duerme.", 60, "Guardar un objeto o abrir la ventana.", .diaria, .manana),
                step(.moderado, "Después de ese primer gesto, ordenar una superficie y retirar basura o ropa sucia.", "La misma acción matutina continúa con una sola zona de la habitación.", 300, "Ordenar un rincón pequeño.", .diaria, .manana),
                step(.avanzado, "Conservar el orden diario y añadir una limpieza semanal con cambio de sábanas y retiro de polvo.", "El orden diario facilita la limpieza semanal, que se hace en un día elegido.", 1500, "Hacer un gesto de orden en tu cuarto.", .diaria, .manana)
            ]
        ),
        chain(
            id: "higiene.piel", pillar: .higiene, title: "Piel y autocuidado",
            cue: "Al lavarte las manos por la noche",
            cues: ["Al lavarte las manos por la noche", "Al terminar de lavarte la cara", "Antes de salir"],
            flower: "Rosa suave",
            legacy: ["Lavarse la cara"],
            benefit: "Cuida la piel y ayuda a prevenir el daño solar, sin necesitar productos costosos.",
            sources: ["AAD piel", "AAD sol"],
            steps: [
                step(.facil, "Aplicar una crema hidratante suave en la cara o en las manos.", "El lavado de manos deja a la persona frente al lavabo, donde puede guardar la crema.", 30, "Aplicar un poco de crema.", .diaria, .noche),
                step(.moderado, "Limpiar suavemente la cara y después aplicar la misma crema.", "La hidratación se conserva y se le añade una limpieza suave justo antes.", 180, "Limpiar o hidratar tu piel un momento.", .diaria, .noche),
                step(.avanzado, "Mantener la rutina nocturna y, antes de salir, proteger la piel con sombra, ropa o protector solar de amplio espectro FPS 30 o más.", "La secuencia nocturna se complementa con protección solar por la mañana.", 300, "Cuidar tu piel con un gesto sencillo.", .diaria, .noche)
            ]
        ),
        chain(
            id: "autoestima.compasion", pillar: .autoestima, title: "Autocompasión",
            cue: "Al notar que te estás criticando",
            cues: ["Al notar que te estás criticando", "Cuando algo salió distinto a lo esperado", "Al terminar un día difícil"],
            flower: "Flor corazón",
            legacy: [],
            benefit: "Permite afrontar errores con menos dureza y retomar el cuidado personal.",
            sources: ["Neff", "Sirois"],
            steps: [
                step(.facil, "Decirte una frase amable: «Estoy aprendiendo y puedo tratarme con cariño».", "La autocrítica se convierte en la señal para detenerse.", 25, "Decirte una frase amable.", .acontecimiento, .cuando),
                step(.moderado, "Después de esa frase, escribir qué ocurrió y qué le dirías a una amistad en la misma situación.", "La frase amable abre una reflexión breve desde una perspectiva más justa.", 240, "Decirte la frase amable y respirar.", .acontecimiento, .cuando),
                step(.avanzado, "Usar esa misma mirada para reconocer el error, reparar lo que se pueda y revisar la semana sin insultarte.", "La reflexión escrita se transforma en una respuesta práctica y se repasa cada semana.", 600, "Mirar la semana con más cariño, aunque sea un momento.", .semanal, .noche)
            ]
        ),
        chain(
            id: "autoestima.micrologros", pillar: .autoestima, title: "Micrologros",
            cue: "Antes de dormir",
            cues: ["Antes de dormir", "Al cerrar el día", "Al saludar a Mini"],
            flower: "Estrella dorada",
            legacy: [],
            benefit: "Construye confianza a partir de experiencias reales de logro.",
            sources: ["Bandura", "NIMH"],
            steps: [
                step(.facil, "Recordar una cosa pequeña que hiciste hoy, aunque haya sido descansar cuando lo necesitabas.", "El cierre del día invita a mirar lo realizado.", 30, "Recordar una cosa pequeña de hoy.", .diaria, .noche),
                step(.moderado, "Anotar ese logro y la cualidad o el esfuerzo que mostró.", "El recuerdo se escribe y se relaciona con una capacidad propia.", 180, "Nombrar un logro pequeño de hoy.", .diaria, .noche),
                step(.avanzado, "Releer los logros de la semana y elegir un pequeño reto basado en esas capacidades.", "Los registros acumulados sirven como evidencia para intentar algo nuevo.", 600, "Recordar un logro de esta semana.", .semanal, .noche)
            ]
        ),
        chain(
            id: "autoestima.dialogo", pillar: .autoestima, title: "Diálogo interno realista",
            cue: "Al compararte con alguien o pensar «no soy capaz»",
            cues: ["Al compararte con alguien o pensar «no soy capaz»", "Cuando dudes de ti", "Al notar un pensamiento duro"],
            flower: "Pensamiento",
            legacy: [],
            benefit: "Favorece una imagen propia más justa, sin recurrir a afirmaciones positivas que la persona no cree.",
            sources: ["NIMH", "Webb", "Bandura"],
            steps: [
                step(.facil, "Cambiar esa frase por una más precisa: «Esto todavía me cuesta, pero puedo practicar».", "La comparación o la duda activa una respuesta más equilibrada.", 40, "Cambiar la frase por una más precisa.", .acontecimiento, .cuando),
                step(.moderado, "Escribir el pensamiento, un hecho que lo contradiga y una conclusión equilibrada.", "La frase alternativa se apoya ahora en hechos concretos.", 240, "Nombrar un hecho que equilibre el pensamiento.", .acontecimiento, .cuando),
                step(.avanzado, "Elegir una acción que ponga a prueba esa conclusión y anotar después cómo te fue.", "La conclusión equilibrada se comprueba con una experiencia real.", 450, "Elegir una acción pequeña y amable.", .acontecimiento, .cuando)
            ]
        ),
        chain(
            id: "autoestima.limites", pillar: .autoestima, title: "Límites y valores",
            cue: "Cuando alguien te pida algo",
            cues: ["Cuando alguien te pida algo", "Antes de decir que sí", "Cuando notes prisa por aceptar"],
            flower: "Tulipán",
            legacy: [],
            benefit: "Ayuda a expresar necesidades con respeto y a alinear las decisiones con los propios valores.",
            sources: ["Mayo límites", "OMS estrés"],
            steps: [
                step(.facil, "Hacer una pausa y preguntarte si quieres y puedes aceptar.", "La petición se convierte en una oportunidad para reconocer tus necesidades.", 30, "Hacer una pausa antes de responder.", .acontecimiento, .cuando),
                step(.moderado, "Elegir el valor que quieres proteger y ensayar una respuesta breve y respetuosa.", "La pausa da tiempo para relacionar la decisión con un valor y preparar las palabras.", 240, "Pensar qué valor quieres cuidar.", .acontecimiento, .cuando),
                step(.avanzado, "Comunicar ese límite en una situación segura y planear tiempo semanal para lo que valoras.", "La respuesta ensayada se usa en la vida real y libera tiempo para actuar según tus valores.", 450, "Reservar un momento para lo que valoras.", .acontecimiento, .cuando)
            ]
        ),
        chain(
            id: "economia.gastos", pillar: .economia, title: "Conciencia de gastos y presupuesto",
            cue: "Al terminar el día",
            cues: ["Al terminar el día", "Después de una compra", "Al revisar el día con Mini"],
            flower: "Diente de león",
            legacy: [],
            benefit: "Hace visible a dónde va el dinero y facilita decidir antes de gastar. No se piden montos obligatorios.",
            sources: ["CFPB gastos", "CFPB presupuesto", "CONDUSEF"],
            steps: [
                step(.facil, "Recordar un gasto de hoy y elegir su categoría: necesario, deseado o imprevisto.", "El cierre del día permite observar un solo gasto, sin registrar montos.", 45, "Recordar un gasto de hoy.", .diaria, .noche),
                step(.moderado, "Anotar los gastos del día en esas categorías, en papel o en la app.", "La clasificación de un gasto se amplía a los demás gastos del día.", 240, "Clasificar un gasto de hoy.", .diaria, .noche),
                step(.avanzado, "Revisar esos registros una vez por semana y ajustar un presupuesto sencillo.", "Los registros diarios aportan la información para planear la semana siguiente.", 750, "Mirar un momento cómo fue la semana.", .semanal, .noche)
            ]
        ),
        chain(
            id: "economia.compras", pillar: .economia, title: "Pausa ante compras impulsivas",
            cue: "Antes de una compra no planeada",
            cues: ["Antes de una compra no planeada", "Al ver una promoción", "Cuando sientas el impulso de comprar"],
            flower: "Amapola",
            legacy: [],
            benefit: "Da espacio para decidir y ayuda a evitar gastos que después se lamentan.",
            sources: ["CFPB gastos", "Gollwitzer"],
            steps: [
                step(.facil, "Preguntarte: «¿Lo necesito o lo quiero ahora?».", "El impulso de comprar activa una pregunta breve.", 25, "Hacerte la pregunta de pausa.", .acontecimiento, .cuando),
                step(.moderado, "Si puede esperar, guardar la compra en una lista y decidir al día siguiente.", "La pregunta inicial se convierte en una espera concreta para decidir con calma.", 60, "Anotar la compra si puede esperar.", .acontecimiento, .cuando),
                step(.avanzado, "Revisar esa lista antes de comprar, llevar una lista de compras y silenciar promociones que distraigan.", "La lista de espera se integra en la preparación de compras y reduce los estímulos.", 450, "Revisar tu lista antes de comprar.", .semanal, .tarde)
            ]
        ),
        chain(
            id: "economia.ahorro", pillar: .economia, title: "Ahorro para emergencias",
            cue: "Cuando recibas dinero, mesada o sueldo",
            cues: ["Cuando recibas dinero, mesada o sueldo", "Cuando prepares un plan para imprevistos", "Al revisar tu lugar de ahorro"],
            flower: "Trébol florido",
            legacy: [],
            benefit: "Crea un respaldo para gastos inesperados. Si no sobra dinero, cuenta preparar el plan; nunca se exige apartar una cantidad.",
            sources: ["CFPB emergencias"],
            steps: [
                step(.facil, "Pensar en un imprevisto y nombrar un lugar donde podrías guardar dinero para él.", "Recibir dinero conecta el ingreso con la preparación ante imprevistos.", 60, "Nombrar un lugar posible para un imprevisto.", .acontecimiento, .cuando),
                step(.moderado, "Apartar una cantidad pequeña y posible cuando recibas dinero.", "El lugar elegido se usa en el mismo momento en que llega el dinero.", 150, "Preparar el plan, aunque hoy no apartes dinero.", .acontecimiento, .cuando),
                step(.avanzado, "Mantener ese ahorro con cada ingreso y revisar el fondo una vez al mes.", "El ahorro repetido se vuelve una regla personal y se ajusta según las necesidades.", 450, "Revisar tu plan de respaldo este mes.", .mensual, .cuando)
            ]
        ),
        chain(
            id: "economia.organizacion", pillar: .economia, title: "Organización y automatización",
            cue: "En un día fijo de la semana",
            cues: ["En un día fijo de la semana", "El día que elijas para revisar pagos", "Al empezar la semana"],
            flower: "Crisantemo",
            legacy: [],
            benefit: "Reduce olvidos y decisiones repetitivas. Bloom Your Body no se conecta a bancos ni mueve dinero.",
            sources: ["CFPB automático", "CFPB presupuesto", "CONDUSEF"],
            steps: [
                step(.facil, "Revisar un solo pago, suscripción o gasto que se aproxima.", "Un día fijo evita tener que acordarse en cualquier momento.", 60, "Revisar un solo pago o gasto próximo.", .semanal, .manana),
                step(.moderado, "Hacer una lista de los pagos y gastos previstos hasta el próximo ingreso.", "La revisión de un pago se amplía a todos los compromisos del periodo.", 300, "Anotar un compromiso de esta semana.", .semanal, .manana),
                step(.avanzado, "Programar pagos o ahorro automático fuera de la app, o dejar recordatorios si prefieres hacerlo a mano.", "La lista de compromisos permite decidir qué conviene automatizar y qué revisar manualmente.", 750, "Revisar un recordatorio de este mes.", .mensual, .manana)
            ]
        ),
        chain(
            id: "psicologia.respiracion", pillar: .psicologia, title: "Respiración y calma",
            cue: "Al notar tensión en el cuerpo",
            cues: ["Al notar tensión en el cuerpo", "Al sentarte un momento", "Antes de dormir"],
            flower: "Loto",
            legacy: [],
            benefit: "Ayuda a regular la activación y mejorar el ánimo. Si causa mareo, se vuelve a la respiración normal.",
            sources: ["Balban", "OMS estrés"],
            steps: [
                step(.facil, "Hacer tres respiraciones cómodas, alargando suavemente la exhalación.", "La sensación física de tensión sirve como señal.", 45, "Hacer una respiración cómoda.", .acontecimiento, .cuando),
                step(.moderado, "Practicar esa respiración durante 5 minutos en un momento tranquilo del día.", "La respiración breve se practica con más tiempo cuando hay calma, para recordarla mejor.", 300, "Hacer tres respiraciones cómodas.", .diaria, .tarde),
                step(.avanzado, "Mantener la práctica diaria y usarla como primer paso de un plan personal ante el estrés.", "La práctica habitual se combina con otras acciones, como caminar o pedir apoyo.", 450, "Respirar un momento cuando lo necesites.", .diaria, .tarde)
            ]
        ),
        chain(
            id: "psicologia.emocion", pillar: .psicologia, title: "Revisión emocional",
            cue: "Al terminar el día",
            cues: ["Al terminar el día", "Antes de dormir", "Cuando notes un cambio de ánimo"],
            flower: "Hortensia",
            legacy: [],
            benefit: "Ayuda a comprender las emociones. Las notas son opcionales y se guardan solo en el teléfono.",
            sources: ["Lieberman", "NIMH"],
            steps: [
                step(.facil, "Nombrar con una palabra cómo te sientes.", "El cierre del día ofrece un momento para detenerse.", 25, "Nombrar cómo te sientes.", .diaria, .noche),
                step(.moderado, "Escribir qué situación se relaciona con esa emoción y qué necesitas.", "La palabra elegida se amplía para identificar la causa y la necesidad.", 240, "Nombrar la emoción y una necesidad.", .diaria, .noche),
                step(.avanzado, "Releer las notas de la semana, detectar patrones y elegir una acción o una persona con quien hablar.", "Las notas diarias permiten ver repeticiones y tomar decisiones de cuidado.", 750, "Mirar cómo te sentiste esta semana.", .semanal, .noche)
            ]
        ),
        chain(
            id: "psicologia.atencion", pillar: .psicologia, title: "Atención y pantallas",
            cue: "Antes de empezar una tarea",
            cues: ["Antes de empezar una tarea", "Al sentarte a estudiar o trabajar", "Al abrir el teléfono"],
            flower: "Iris",
            legacy: [],
            benefit: "Disminuye las interrupciones.",
            sources: ["Fitz"],
            steps: [
                step(.facil, "Voltear el teléfono o silenciar las notificaciones que no sean necesarias.", "Empezar una tarea marca el momento de reducir interrupciones.", 30, "Silenciar o voltear el teléfono.", .acontecimiento, .cuando),
                step(.moderado, "Dejar el teléfono apartado y dedicarte a una sola tarea.", "El teléfono silenciado permanece fuera del alcance durante un bloque corto.", 750, "Apartar el teléfono un momento.", .acontecimiento, .cuando),
                step(.avanzado, "Organizar bloques de concentración y revisar mensajes en momentos definidos del día.", "Los bloques cortos se alargan y la revisión de mensajes se agrupa.", 1650, "Elegir un momento para revisar mensajes.", .diaria, .manana)
            ]
        ),
        chain(
            id: "psicologia.estres", pillar: .psicologia, title: "Estrés y resiliencia",
            cue: "Cuando una preocupación interrumpa lo que haces",
            cues: ["Cuando una preocupación interrumpa lo que haces", "Al notar que la mente se acelera", "Al terminar una situación difícil"],
            flower: "Nomeolvides",
            legacy: [],
            benefit: "Ayuda a responder al estrés con acciones concretas y a proteger el propio tiempo.",
            sources: ["OMS estrés", "Webb", "Mayo límites"],
            steps: [
                step(.facil, "Notar la preocupación y decirte: «Estoy teniendo un pensamiento de preocupación».", "La interrupción se usa para observar el pensamiento sin seguirlo automáticamente.", 40, "Nombrar la preocupación sin seguirla.", .acontecimiento, .cuando),
                step(.moderado, "Separar lo que depende de ti de lo que no, y elegir una acción pequeña.", "El pensamiento identificado se examina para encontrar algo que sí se puede hacer.", 300, "Elegir una acción pequeña que sí depende de ti.", .acontecimiento, .cuando),
                step(.avanzado, "Crear un plan para situaciones difíciles: señales tempranas, acciones útiles, límites y personas de apoyo.", "Las acciones que funcionaron se reúnen en un plan reutilizable, que incluye decir que no cuando hay sobrecarga.", 750, "Revisar una acción útil de tu plan.", .semanal, .tarde)
            ]
        )
    ]

    static func chain(id: String) -> HabitChain? {
        chains.first { $0.id == id }
    }

    static func chain(forLegacyTitle title: String) -> HabitChain? {
        chains.first { $0.legacyMissionTitles.contains(title) }
    }

    static func defaultProgress() -> [HabitProgress] {
        chains.map { chain in
            HabitProgress(
                chainID: chain.id,
                currentStage: .facil,
                highestStage: .facil,
                customCue: nil,
                isActive: defaultActiveIDs.contains(chain.id),
                preferredWeekday: 2,
                deferredAtCount: nil,
                pendingStage: nil,
                pendingFromDay: nil
            )
        }
    }

    private static func chain(
        id: String,
        pillar: HabitPillar,
        title: String,
        cue: String,
        cues: [String],
        flower: String,
        legacy: [String],
        benefit: String,
        sources: [String],
        steps: [HabitStep]
    ) -> HabitChain {
        HabitChain(
            id: id,
            pillar: pillar,
            title: title,
            defaultCue: cue,
            cueOptions: cues,
            steps: steps,
            benefit: benefit,
            sourceIDs: sources,
            flowerName: flower,
            legacyMissionTitles: legacy
        )
    }

    private static func step(
        _ stage: HabitStage,
        _ title: String,
        _ bridge: String,
        _ seconds: Int,
        _ minimum: String,
        _ cadence: HabitCadence,
        _ moment: HabitMoment
    ) -> HabitStep {
        HabitStep(
            stage: stage,
            title: title,
            bridge: bridge,
            estimatedSeconds: seconds,
            minimumVersion: minimum,
            cadence: cadence,
            moment: moment
        )
    }
}
