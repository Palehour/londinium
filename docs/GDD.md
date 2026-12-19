# Londinium: GDD de una página

Borrador v0.4, 8 oct 2026 (Mason). Incorpora las respuestas de Cristian, la investigación de Chronicler y la elección de la cervecería para la fase 2.

## Visión (contexto corto)

City builder de estrategia en Londres a través de varias eras. Anno es la inspiración, no el molde. Tono realista, con paralelismos históricos y figuras reales; la tensión viene del folklore de terror londinense. El jugador elige un rol (después del hito 1), el ritmo es moderado, y hay campaña y sandbox. El arte objetivo es low poly 3D estilizado, con paleta fría, niebla y un post-proceso de tinta sutil; el grabado completo queda solo en la UI, el Archivo, las fichas y las cartas (D-028). La música es de Cristian Bergagna (horrorsynth y darkwave). Godot 4, sin IA en runtime, presupuesto casi cero.

## Primer hito: el loop económico mínimo

**La pregunta que responde el prototipo:** ¿es interesante equilibrar producción, consumo y crecimiento con una sola cadena y una sola clase social?

**Escenario propuesto:** Whitechapel, década de 1850. Cuadrados de colores en vez de sprites. Un almacén global, sin transporte físico. El jugador juega como un administrador del distrito neutral, sin rol.

```mermaid
flowchart LR
  Muelle[Embarcadero: llega trigo] --> Molino[Molino: trigo a harina]
  Muelle -.->|harina importada| Panaderia
  Campo[Campo de trigo: solo en tierra cultivable] -.-> Molino
  Molino --> Panaderia[Panadería: harina a pan]
  Panaderia --> Viviendas[Viviendas: trabajadores]
  Viviendas -->|impuestos| Dinero
  Viviendas -->|mano de obra| Muelle & Molino & Panaderia
  Dinero --> Muelle
```

| Tipo | Elementos |
|---|---|
| Fuentes | Embarcadero de grano (compra trigo con dinero, el precio fluctúa), harina importada (más cara, se saltea el molino), campo de trigo (solo en casillas marcadas como cultivables), impuestos (dinero), inmigración (población) |
| Conversores | Molino (trigo a harina), panadería (harina a pan), vivienda (pan y satisfacción a población e impuestos) |
| Sumideros | Consumo de pan, salarios y mantenimiento de edificios, compra de trigo, pan que se pone rancio si sobra, emigración |

**Trigo e historia (según Chronicler):** en los 1850 en Whitechapel no se cultivaba trigo. El grano se compraba por muestra en la Corn Exchange de Mark Lane, se descargaba sobre todo en los Surrey Commercial Docks, en la orilla sur, y cruzaba el río en lanchas. Por eso la fuente es un embarcadero sobre el río, no un muelle de los London Docks, que manejaban vino, azúcar y café. Mucha harina llegaba ya molida (desde Kent, molinos de provincia y barriles de EE.UU.), así que la harina importada es históricamente correcta.

El campo de trigo existe como edificio, pero solo se puede construir en casillas que los datos del mapa marquen como cultivables. En Whitechapel no hay ninguna. Los candidatos para mapas más grandes están del lado de Essex: Barking e Ilford son el mejor caso, y después West Ham y East Ham. En una era medieval, Stepney sí tenía tierras de cereal.

No hay ningún molino harinero documentado en Whitechapel o Stepney en los 1850. El molino del prototipo es una licencia de diseño, aceptable porque con el almacén global su ubicación es abstracta.

## Población y necesidades

Una sola clase en la fase 1: trabajadores (las clases y sus necesidades son datos por era, D-027 y D-032). Cada trabajador es a la vez consumidor y mano de obra, y esa es la tensión central: para hacer más pan hacen falta más bocas. Los trabajadores se reparten solos entre los edificios: primero uno por edificio en el orden de la cadena (embarcadero, molino, panadería, maltería, cervecería) y después el resto con la prioridad panadería, molino, embarcadero, maltería, cervecería. Cuando la gente se va, los puestos se liberan en el orden inverso (D-021).

- **Necesidad básica, pan.** Sin pan hay hambre, y con hambre la gente se va rápido.
- **Preferencia, té.** Se importa en el muelle y es caro. No es obligatorio, pero sube la satisfacción, lo que permite cobrar más impuesto sin frenar el crecimiento.
- **Categorías de necesidades (D-032).** Cada bien cuenta en una categoría: el pan en sustento (umbral 75) y el té en comunidad (umbral 50). Cumplir el umbral de una categoría agrega +2 a la capacidad de cada vivienda de la clase, hasta un tope por clase; para los trabajadores el tope es 0, así que su vivienda sigue en 20. Pasarse del umbral no da más bono. El panel explica qué categoría falta.
- **Satisfacción (0 a 100).** El pan (categoría sustento) y el té (categoría comunidad) suman según lo cubierto que esté cada uno, y se resta la carga impositiva y el hacinamiento. La capacidad de las viviendas crece con las categorías cumplidas (hoy 0 para los trabajadores).
- **Crecimiento.** Con satisfacción alta y lugar libre en viviendas llegan inmigrantes. Con satisfacción baja la gente se va. Solo los trabajadores empleados pagan impuestos.

## Decisiones interesantes del jugador

1. **Tasa de impuestos:** dinero ahora contra crecimiento después.
2. **Qué construir y cuándo:** como los trabajadores se reparten solos, el jugador controla la economía con la cantidad de edificios de cada tipo; un cuello de botella se ve en el panel.
3. **Moler o comprar harina:** el trigo es más barato pero ocupa trabajadores en el molino; la harina importada es más cara pero libera mano de obra. También importa cuándo comprar: almacenar cuando está barato inmoviliza plata.
4. **Vivienda o producción:** más gente trae más impuestos, pero también más bocas.
5. **Té o ahorro:** subir la satisfacción contra guardar plata para expandirse.

**Demoler.** Demoler devuelve el 100 % del costo a cualquier edificio si pasaron 15 s o menos desde que se construyó (es un deshacer, no una venta). Pasado ese margen: los edificios sin empleos, como la vivienda, devuelven el 50 % (`no_jobs_refund_ratio`); los edificios con empleos pero sin trabajadores siguen devolviendo el 100 %; el resto devuelve el 50 % (`refund_ratio`). Todo redondeado (#16, #58, D-023, D-029). El costo es el vigente, con los modificadores de rol, no el pagado. El trabajo en curso se pierde, el stock global se conserva y la casilla queda libre. Los edificios iniciales cuentan con el margen vencido.

## Derrota

La partida se puede perder. Cada condición tiene un aviso previo, para que la crisis se pueda corregir antes del final:

| Condición | Aviso | Derrota |
|---|---|---|
| Quiebra sin préstamo (D-013, D-131, D-133) | El tesoro cae por debajo del umbral negativo; no se puede construir mientras corre la ventana | El tesoro no vuelve a superar el umbral dentro de la ventana (A: −8 R y 6 min; B: −6 R y 5 min; Difícil: −4 R y 4 min; R es el ingreso por tasas por minuto; valores en `data/`) |
| Quiebra con préstamo (D-128) | Una cuota del préstamo queda impaga: corre la ventana de atraso | Pasados N minutos de atraso, un receiver toma las tasas y los decretos caen por falta de mantenimiento. Si la deuda no se salda dentro de la ventana, es derrota (N y la ventana en `data/`) |
| Motín de hambre | Menos del 50 % del pan cubierto | Menos del 50 % del pan cubierto durante 3 minutos seguidos |
| Despoblación | La población cae por debajo del 50 % de su pico | La población se mantiene 180 s seguidos por debajo del 25 % de su pico, o por debajo de 10 habitantes mientras la ciudad no está estable. Con 0 habitantes cuenta siempre, una vez terminada la gracia |

Una ciudad es estable cuando nadie se está yendo: no hay emigración por hambre, la cobertura de pan suavizada es de 0,6 o más y pasaron 60 s desde la última salida por baja satisfacción (#34, D-022). Si la emigración por satisfacción está activa, cualquier salida cuenta, aunque también haya hambre. Mientras la ciudad está estable, su pico de población baja despacio hasta alcanzar la población actual. Durante la gracia no se muestran avisos de despoblación.

Los umbrales y los tiempos son placeholders para balancear.

## Gancho para roles

Los roles llegan después del hito 1, pero el código ya los prevé. Todos los parámetros económicos (costos, salarios, ritmos de producción, precio del trigo, pesos de la satisfacción, umbrales de crecimiento y de derrota) viven en archivos de datos y se leen siempre a través de una sola función que aplica una lista de modificadores. En el hito 1 esa lista está vacía, porque el rol es el administrador neutral. Agregar un rol después es sumarle modificadores a esa lista, sin tocar la simulación.

## Panel de estadísticas

Población, satisfacción con su desglose, producción y consumo de pan por minuto, stocks, dinero y balance por minuto, precio del trigo, trabajadores por edificio y el estado de cada condición de derrota. Desde la fase 2 muestra además, para cada clase, su población, su satisfacción y la cobertura de cada bien que consume, y por qué nadie asciende a la clase siguiente (falta de vivienda, de cerveza o de pan, o trabajadores poco satisfechos). Ahí también está el control del reparto de la descarga del embarcadero entre cebada y trigo, en pasos de 10 % (D-031). La vista Cadenas (D-173) muestra una cadena por pantalla, con las entradas, la producción, el consumo, las pérdidas y el stock de cada eslabón.

## Criterios de éxito del hito

- Un jugador nuevo entiende en menos de un minuto por qué falta pan, mirando solo el panel.
- Hay al menos dos equilibrios distintos alcanzables, por ejemplo una ciudad chica y rica contra una grande y ajustada.
- Una partida de 15 minutos tiene al menos una crisis que el jugador provoca y corrige antes de perder.
- Se puede perder por cada una de las tres condiciones, y cada derrota se puede explicar con el panel.
- **Es divertido (D-210):** Cristian juega Whitechapel, quiere seguir jugando, y ningún motivo anotado para dejar la partida es económico. Se anota cada vez que deja de jugar y por qué.
- **Descarte rápido (D-210):** un cambio o prototipo del loop que, jugado, no cumple el criterio de diversión se corrige o se descarta antes de pulir interfaz, gráficos o sumar sistemas (D-168).

Todos los números del prototipo son placeholders para balancear, no datos históricos.

## Siguiente fase y fuera de alcance

**Fase 2 (decidida):** una cervecería como segunda cadena, con la clase artesano, que vive en viviendas propias y consume pan y cerveza (D-033). Un trabajador asciende a artesano cuando hay lugar en la vivienda de artesanos, cerveza y pan suficientes y los trabajadores están satisfechos; si falta la cerveza durante un minuto, los artesanos vuelven a ser trabajadores (D-061). Truman's está en Brick Lane, así que encaja con Whitechapel. La tensión nueva es que el grano se disputa entre el pan y la cerveza. Históricamente la cerveza se hacía con cebada malteada, que bajaba por el Lea desde Hertfordshire, y no con trigo. Por eso los dos granos entran por el embarcadero y se disputan su capacidad, el dinero y los trabajadores, en lugar de usar el mismo trigo (D-031). La cerveza es la necesidad de comunidad del artesano (D-033) y la que permite que un trabajador ascienda a artesano (D-061).

**Fuera del hito 1:** roles (más allá del gancho), eras, eventos históricos (el primero va a ser el cólera de 1866, D-016), folklore, transporte físico, arte final y música integrada.

## Preguntas abiertas

Ninguna que bloquee el hito 1. Para la fase 2 ya están decididos la cerveza como necesidad del artesano (D-033), el ascenso y el descenso entre trabajador y artesano (D-061) y cómo se disputa el grano (D-031).

## Anexo: tabla del core loop y curva de tensión de Whitechapel

| Tramo | Decisión clave del jugador | Tensión | Riesgo | Recompensa | Habilidad del jugador |
|---|---|---|---|---|---|
| 1. Arranque | Qué construir y cuándo; moler trigo o comprar harina importada (GDD, "Decisiones interesantes" 2 y 3) | Armar la cadena embarcadero, molino, panadería antes de que falte pan | Motín de hambre; quedarse sin dinero por comprar (GDD, "Derrota") | Pan cubierto, primeros impuestos, margen para construir | Ver el cuello de botella en el panel y corregirlo a tiempo |
| 2. Crecimiento de trabajadores | Tasa de impuestos; vivienda o producción; té o ahorro (GDD, "Decisiones interesantes" 1, 4 y 5) | "Cada trabajador es a la vez consumidor y mano de obra" (GDD, "Población y necesidades") | Despoblación por satisfacción baja o hambre; quiebra | Inmigrantes, más impuestos, llegar a dos equilibrios distintos (GDD, "Criterios de éxito") | Elegir entre dinero ahora y crecimiento después, y entre ciudad chica y rica o grande y ajustada |
| 3. Fase 2: cerveza y artesanos | Reparto de la descarga del embarcadero entre cebada y trigo (D-031); cuándo poner cervecería y vivienda de artesanos | "El grano se disputa entre el pan y la cerveza" (GDD, "Siguiente fase"); capacidad, dinero y trabajadores compartidos (D-031) | Si falta cerveza, los artesanos vuelven a ser trabajadores (D-061); el pan puede resentirse | Ascenso a artesano, que paga más impuestos (D-033); etapas de artesanos y recaudación (D-064) | Mover el reparto según el precio y la demanda, y sostener la cerveza sin descuidar el pan |
| 4. Crisis del cólera y cartas con riesgo | Prepararse antes de la fecha fija leyendo los partes semanales (D-180); en la carta de los courts, cerrar, tolerar u obligar a reparar (D-179) | Reloj externo que llega igual, con severidad según la preparación (D-041, D-180) | Muertes y luto que bajan la satisfacción y pueden causar emigración (D-194); cada opción de la carta tiene costo | Sobrevivir el brote con menos daño; cada opción de la carta mejora algo a cambio de otra cosa (D-179) | Anticipar con la información disponible y elegir qué sacrificar |

### Dónde el loop podría sentirse plano o predecible (para chequear en el playtest)

- Tramo 2: si la ciudad llega a un equilibrio estable, las decisiones 1, 4 y 5 pueden volverse de una sola vez y después no pedir nada más hasta la fase 2.
- Tramo 3: el reparto por defecto es 0 % de cebada, "todo trigo, y nada cambia" (D-031). Si nadie lo mueve, la tensión del grano disputado no aparece.
- Tramo 4: el reloj es de fecha fija y la opción B, un reloj que reacciona a la ciudad, quedó descartada (D-180). Hay que ver en el playtest si saber la fecha hace que la preparación sea una decisión o solo una tarea.
