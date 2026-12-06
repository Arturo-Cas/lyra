# DISENO.md - Bio-Rush: Guardianes Celulares (Godot 4)

## 🛡️ Compromiso y Protocolo de No-Regresión en el Proyecto
> **Regla de Oro Fundamental de Desarrollo y Verificación:**
> 
> Cada vez que se desarrolle, modifique o ajuste una mecánica, pantalla, enemigo o escenario, **es imperativo garantizar que la tarea no altere ni rompa elementos previos que ya se encontraban estables y en funcionamiento**.
>
> Para asegurar esto, se aplica una metodología de validación estricta en cada tarea:
> 1. **Aislamiento de Alcance:** Los cambios específicos de un nivel o jefe se encapsulan dentro de sus propios scripts (`JefeFinalNihil.gd`, `PlataformaFlotantePrueba.gd`) o mediante condiciones contextuales explícitas (por ejemplo, validando la existencia de `IslasFlotantes` antes de intervenir la navegación), impidiendo efectos colaterales en los Niveles 1 al 13.
> 2. **Comprobación de Código y Compilación:** Toda modificación se valida con el motor en modo headless (`Godot.exe --check-only`) y revisión de sintaxis para certificar que ningún recurso o script quede con advertencias o fallos de parseo.
> 3. **Auditoría de Control de Cambios:** Se verifica mediante el historial (`git status` y `git diff`) que únicamente los archivos solicitados contengan cambios exactos y no se hayan tocado accidentalmente mallas de navegación, escenas ni scripts de niveles ya aprobados.

---

## 📁 Reglas Estrictas de Organización y Nomenclatura
Para mantener el proyecto limpio y apto para estudio, todo debe seguir esta estructura exacta dentro de `res://`:
- `res://escenas/` -> Escenas individuales (`.tscn`) como MenuPrincipal.tscn, SeleccionHeroes.tscn, Equipamiento.tscn, NivelBatalla.tscn, Heroe.tscn, Enemigo.tscn.
- `res://scripts/` -> Archivos en GDScript (`.gd`).
- `res://sprites/` -> Imágenes, texturas y assets visuales.
- `res://audio/` -> Efectos de sonido y música.

### 🔊 Regla de Oro para el Diseño Sonoro (SFX y Audio)
Para conservar la identidad inmersiva del juego y la comodidad auditiva del jugador:
1. **Evitar Sonidos Chirriantes, Estridentes o Hiper-Sintéticos:** No generar ni integrar efectos con frecuencias agudas lacerantes, zumbidos metálicos tipo "retro 8-bit / arcade de los 80" o modulaciones estridentes que fatiguen el oído o suenen artificiales.
2. **Priorizar Calidez Orgánica, Textura y Cuerpo Cinemático:** Los ataques, rayos y habilidades deben tener cuerpo acústico (subgraves cálidos, resonancia de cavidad, hum analógico suave y transiciones progresivas).
3. **Dinámica Acústica y Reverberación (Eco Natural):** Los efectos con acumulación de energía deben iniciar suaves (aspiración o swell de baja frecuencia) y culminar con un impacto contundente que decaiga con eco o reverberación natural en el espacio.
4. **Ciclo de Aprobación y Limpieza:** Los sonidos de prueba se generan temporalmente en carpetas de prueba aisladas (`res://audio/heroes/..._pruebas/`). Una vez aprobado un sonido, se integra y renombra de acuerdo a la acción canónica que realiza (ej. `Ataque_laser_Aura.wav`) y se eliminan definitivamente todas las opciones descartadas para no ensuciar el repositorio.

### 🏷️ Regla de Nombres en Español para Nodos
Todos los nodos creados en el árbol de Godot deben nombrarse estrictamente en **español** y en formato descriptivo (ej. `CuerpoFisico`, `SpriteVisual`, `PivoteArma`, `BarraDeVida`, `EtiquetaTexto`).

### 📚 Regla Didáctica de Comentarios en el Código
Cada fragmento de código generado por la IA debe incluir comentarios detallados explicando:
1. **Qué hace** la línea o bloque de código.
2. **Para qué sirve** en el contexto del juego.
3. **Cómo funciona** (explicando conceptos de Godot, estructuras condicionales como `if`, bucles `for`/issão o lógica matemática cuando aparezcan).

---

## 🏗️ Arquitectura del Proyecto (Escenas Múltiples + Singleton)
- **Patrón de Cambio de Escenas:** Uso de `get_tree().change_scene_to_file("res://escenas/...")`.
- **Autoload (GestorGlobal):** Script persistente en memoria que recordará:
  - La lista de todos los héroes disponibles en el juego.
  - Los **3 héroes seleccionados** por el jugador para la partida actual.
  - El inventario de artefactos y el progreso general.

---

## 🦸‍♂️ Sistema de Héroes y Selección Previa
- El juego soportará múltiples héroes en el roster general, pero el jugador elegirá exactamente un escuadrón de **3 héroes** antes de iniciar la misión.
- Habrá una ventana dedicada a la selección de héroes y otra al equipamiento, ambas accesibles únicamente desde el Menú Principal antes de arrancar el combate.

---

## 🧬 Estructura de Nodos para Personajes (Escalable para Animaciones)
La escena reutilizable del personaje (`Heroe.tscn`) tendrá esta jerarquía:
1. `CharacterBody2D` (Nombre de nodo: `CuerpoJugador`)
   - `CollisionShape2D` (Nombre de nodo: `ColisionCircular`)
   - `Sprite2D` o `AnimatedSprite2D` (Nombre de nodo: `SpritePersonaje`)
   - `Node2D` (Nombre de nodo: `PivoteArma` - Para rotar o cambiar entre ballesta y daga)
   - `ProgressBar` (Nombre de nodo: `BarraVida`)
   - `Label` (Nombre de nodo: `TextoFlotante`)

---

## ⚔️ Reglas de Combate y Movimiento
1. **Movimiento Táctico:** Clic/Tap en el suelo calcula la ruta. El personaje se desplaza y esquiva obstáculos estáticos (coágulos y abismos) mediante vectores.
2. **Condición de Estricta Inmovilidad para Atacar:** **Nadie ataca mientras camina.** Héroes y enemigos solo ejecutan acciones ofensivas cuando están totalmente detenidos en su destino.
3. **Cambio Automático de Arma (Lyra):** Si el enemigo está lejos usa ballesta a distancia; si entra a rango cuerpo a cuerpo, muta automáticamente a la daga celular.
4. **Reglas Globales de Balance para Enemigos Fuertes (Modo Historia):**
   - **Clasificación de Enemigos Fuertes:** Actualmente comprende a la **Coraza Hemática** y al **Espículo**.
   - **Límite por Tipo:** No puede haber más de **2 enemigos fuertes del mismo tipo** simultáneamente en el campo de batalla (ej. máximo 2 Corazas o máximo 2 Espículos).
   - **Límite Total Combinado:** No puede haber más de **3 enemigos fuertes en total** activos en el campo a la vez (permitiendo combinaciones como: 2 Corazas + 1 Espículo, o 2 Espículos + 1 Coraza, pero nunca 3 del mismo tipo ni más de 3 en total).
   - **Restricción de Consecutividad:** Los enemigos fuertes **no pueden aparecer en oleadas consecutivas**. Si una oleada genera una unidad fuerte (Espículo o Coraza), la siguiente oleada obligatoriamente generará solo enemigos estándar/básicos (Tentáculos, Trombos), otorgando una ventana de respiro táctico.
5. **Inmunidad de Jefes a Empujes:** Los Jefes de Mundo (Megacariocito Aberrante, Xeno-Cyst, etc.) poseen inmunidad total al retroceso/empuje (`aplicar_retroceso`) provocado por el tercer disparo de ballesta de Lyra o la onda expansiva del escudo de Phagos. Sus posiciones en combate son inamovibles por control de masas cinemático.

---

Fase 10: Sistema de Equipamiento, Clases y Materiales de Mejora
[x] Tarea 1 (Clases y Roles Expandidos): Definición de roles base para el roster: Tanque, Sanador, Asesino, Tirador, Mago, permitiendo además héroes de doble rol (ej. Lyra como Asesino / Tirador).

[x] Tarea 2 (Estructura de Datos del Objeto - Script Base): Creación del recurso Item.gd con soporte para nombre, rareza, nivel (1-10), restricciones de rol, y tipos de efectos pasivos (vida máxima, mitigación, robo de vida, velocidad de ataque, reflejo de daño).

[x] Tarea 3 (Gestor de Inventario Global y Menú de Equipamiento): Programación del script global (GlobalInventory.gd) y la interfaz visual en el menú principal para gestionar los 3 slots de equipamiento por héroe y los materiales de mejora.

[x] Tarea 4 (Drops de Enemigos y Escalado por Rareza): Configuración de la probabilidad de obtención de materiales y rarezas (Común, Raro, Épico, Legendario) al derrotar patógenos en el nivel de batalla.

---

## 🎁 Fase 11: Sistema de Drops de Enemigos y Recompensas
- [x] **Tarea 1 (Lógica de Probabilidad de Drops al Derrotar Enemigos):** Actualización de `Enemigo.gd` con variables exportadas configurables (`probabilidad_drop_material` y `probabilidad_drop_artefacto`). División en dos tipos: Materiales de Mejora Celular con alta frecuencia y Artefactos directos con rarezas probabilísticas ponderadas (Común 70%, Raro 20%, Épico 8%, Legendario 2%).
- [x] **Tarea 2 (Registro en el Inventario Global):** Conexión directa con `GlobalInventory.gd` (`agregar_material()` y `agregar_artefacto()`) para persistir las recompensas recolectadas de manera reactiva e inmediata en el menú de equipamiento.
- [x] **Tarea 3 (Instanciación Visual del Drop en el Mapa):** Creación del nodo interactivo `RecompensaDrop.tscn` (`RecompensaDrop.gd`) con detección de contacto (Capa 2: Heroes), animación elástica de aparición, flotación senoidal ("bobbing"), indicador halo cromático de rareza y absorción con Tween al ser recolectado.
- [x] **Tarea 4 (Balance y Límites Estrictos por Partida):** Reducción de probabilidades base (Materiales: 15%, Artefactos directos: 5%) e implementación de cupos máximos por run en `GlobalInventory.gd` (máx. 2 artefactos y 4 lotes de materiales por partida), reiniciados al arrancar cada nuevo combate en `NivelBatalla.gd`.

---

## 🎒 Fase 12: Organización, Filtrado y Visualización de Roles en Inventario
- [x] **Tarea 1 (Visualización Clara del Rol del Objeto):** En `Item.gd` se implementó `obtener_texto_roles_permitidos()`, formateando los roles a etiquetas visuales legibles (`[Universal]`, `[Asesino]`, `[Asesino / Tirador]`). Se integró en la lista de artefactos (`ItemList`) y en el panel informativo de detalles en `Equipamiento.gd`.
- [x] **Tarea 2 (Sistema de Filtros en el Inventario):** En `Equipamiento.tscn` se incorporó la barra de filtros (`BarraFiltros`) con tres selectores interactivos (`OptionButton`) y un botón de reinicio (`BotonLimpiarFiltros`):
  * **Filtro de Rareza:** Todos, Común, Raro, Épico, Legendario.
  * **Filtro de Nivel:** Todos, Niveles 1 al 10.
  * **Filtro de Rol Celular:** Todos, Solo compatibles con el héroe activo, Tanque, Asesino, Tirador, Sanador, Mago, Universal.
- [x] **Tarea 3 (Actualización Dinámica y Reactiva):** Al cambiar de héroe o modificar cualquier filtro, la lista de artefactos disponibles se recalcula al instante y sincroniza los roles compatibles del héroe seleccionado.

---

## 🏆 Fase 13: Secuencia de Victoria, Marcha Cinemática y Transición de Nivel
- [x] **Tarea 1 (Detección de Fin de Enemigos):** Verificación reactiva en `NivelBatalla.gd` (`verificar_condicion_victoria()`) al morir cada patógeno. Cuando el conteo de enemigos en batalla llega a 0, se detiene el temporizador de oleadas (`TemporizadorOleadas.stop()`) y se activa el estado de victoria (`victoria_activada = true`).
- [x] **Tarea 2 (Secuencia Cinemática de Marcha y Fade-Out):**
  * Presentación en pantalla del cartel `"¡VICTORIA!"` en `InterfazBatalla.tscn` animado mediante interpolación suave (`Tween`).
  * Bloqueo inmediato del control manual táctil/ratón del jugador y cancelación de selecciones previas.
  * Marcha automática de los héroes supervivientes hacia la derecha de la pantalla (`Vector2.RIGHT`) coordinando su orientación horizontal (`orientar_personaje(false)`).
  * Despliegue de un fundido progresivo a negro (`Fade-Out`) mediante un nodo `ColorRect` animado con `Tween`.
- [x] **Tarea 3 (Transición de Escena al Siguiente Nivel):**
  * Al completar la animación del fundido a negro, se dispara la transición automática a `res://escenas/Nivel2.tscn` mediante `get_tree().change_scene_to_file()`, actualizando las estadísticas de progreso en `GestorGlobal`.

---

## 🩸 Fase 14: Capas de Escenario y Sistema de Oclusión Dinámica (Nivel 1)
- [x] **Tarea 1 (Integración de Arte Pixel Art Base):** Configuración del fondo auténtico pixel art `Prueba 1 nivel1_fondo_pixelart_ultra_1152x648.png` en `res://sprites/Escenarios/Nivel1/` como `Sprite2D` principal en `FondoArteria` (`NivelBatalla.tscn`), ocultando las formas primitivas temporales de depuración.
- [x] **Tarea 2 (Script Didáctico de Oclusión de Primer Plano):** Creación de [`ElementoPrimerPlanoOclusion.gd`](file:///c:/Users/Arturo/Documents/Godot/lyra/scripts/ElementoPrimerPlanoOclusion.gd) en `res://scripts/`. Detecta entidades en los grupos `"heroes"`, `"enemigos"` y `"player"` mediante un `Area2D` hijo, gestiona un contador de solapamientos para prevenir parpadeos y ejecuta una transición suave de opacidad (`modulate:a` entre `1.0` y `0.35`) usando `create_tween()`.
- [x] **Tarea 3 (Jerarquía de Profundidad Z-Index y Colisiones):** Montaje en `NivelBatalla.tscn` con tres planos de profundidad:
  * **Z-Index = 0:** Escenario de fondo (`FondoArteria`).
  * **Z-Index = 1:** Capa de entidades vivas (`Entidades`), obstáculos y héroes con `y_sort_enabled = true`.
  * **Z-Index = 10:** Contenedor `CapasPrimerPlano` con los sprites de oclusión (`foreground_veins.png`, `foreground_comulo_izquierdo.png`, `foreground_comulo_derecho.png`, `foreground_left.png`, `foreground_right.png`) y sus respectivas áreas de colisión física alineadas a la resolución 1152x648.
- [x] **Tarea 4 (Relieve 2.5D con CanvasTexture e Iluminación Sutil):**
  * Generación de mapas de normales orgánicos (`*_normal.png`) para cada capa de primer plano.
  * Configuración de recursos `CanvasTexture` en Godot con `diffuse_texture` y `normal_texture`.
  * Integración de `DirectionalLight2D` tenue (`LuzDireccionalRelieve`) en `CapasPrimerPlano` filtrada exclusivamente a `range_z_min = 10` y `range_z_max = 10`, generando volumen y relieve en las venas sin alterar el lecho vascular ni la visibilidad del juego.
- [x] **Tarea 5 (Actualización de Fondo Nivel 1 e Integración de Aguja de Primer Plano):**
  * Sustitución del fondo por `nuevo_fondo_nivel1_pixelart_medio_1152x648.png` con pixelado medio y balance de color optimizado.
  * Incorporación del sprite `Aguja.png` en `CapasPrimerPlano` (`Z-Index = 10`) con su mapa de normales (`Aguja_normal.png`), `CanvasTexture` y su caja de oclusión dinámica en la coordenada correspondiente a la formación cavernosa superior izquierda (X: 102-228, Y: 150-234).
- [x] **Tarea 6 (Depuración Visual y Delimitación Orgánica de Navegación):**
  * Eliminación del nodo de luz direccional abrasivo para mostrar los colores y el pixel art del fondo de forma fiel.
  * Remoción de los obstáculos de prueba (cuadrados primitivos de coágulo y abismo).
  * Rediseño de la malla de navegación (`NavigationPolygon_suelo`) y `CollisionPolygon2D` contorneando exclusivamente la piscina y lecho vascular orgánico (excluyendo paredes superiores y techo cavernoso).
  * Reubicación del spawn de héroes bajo la aguja dentro del lecho caminable (Vector2: (210, 400), (160, 450), (220, 490)) y puntos de oleadas en los extremos con suelo vascular.
- [x] **Tarea 7 (Ajuste Preciso de Colisión Horizontal y Corrección de Polígonos de Navegación):**
  * Trazado exacto de la línea de colisión superior según la referencia del usuario (intransitable de la línea hacia arriba; transitable en todo el lecho y bordes inferiores hacia abajo).
  * Creación del cuerpo de bloqueo estático `ColisionParedSuperior` en `LimitesSuelo` impidiendo el paso a la zona de cavernas y aguja.
  * Corrección crítica de `NavigationPolygon`: construcción explícita con polígonos válidos (`polygons = 1`) garantizando que `NavigationAgent2D` genere rutas libres tanto para los héroes como para los patógenos de las oleadas.
- [x] **Tarea 8 (Triangulación Convexa de NavMesh y Desbloqueo de Navegación Libre):**
  * Corrección de la geometría del polígono de navegación: Godot 2D requiere que las mallas de navegación estén descompuestas estrictamente en **polígonos convexos** (los polígonos cóncavos impiden el cálculo de rutas A* hacia el centro o partes inferiores).
  * Descomposición y horneado en **5 polígonos convexos** enlazados en `NavigationPolygon_suelo` (`NivelBatalla.tscn`).
  * Limpieza del cálculo de destino en `_unhandled_input` en `NivelBatalla.gd`, permitiendo al jugador hacer clic en cualquier parte del lecho transitable con proyección directa y sin derivas a esquinas.
- [x] **Tarea 9 (Protección contra Atasco y Destinos Inalcanzables):**
  * Implementación de sensor de avance físico en `Heroe.gd`: si el jugador pulsa en una zona inaccesible (arriba de la línea de colisión o fuera de límites) y el personaje colisiona o avanza menos de 0.8 px por frame durante más de 0.25 segundos contra una pared, cancela la marcha (`esta_moviendose = false`), anula la velocidad y transiciona de forma inmediata y limpia a la animación de reposo (`idle`).
  * Integración con `NavigationAgent2D`: verificación de llegada a destino o al punto más cercano posible de una zona inalcanzable (`target_desired_distance`).
- [x] **Tarea 10 (Eclosión Dinámica de Coágulos y Sombras de Relieve 3D):**
  * Sombras de profundidad proyectadas (*Drop Shadow*): actualización de `ElementoPrimerPlanoOclusion.gd` para instanciar automáticamente sombras oscurecidas y desplazadas (`Vector2(0, 6)`) en `Z-Index = 9`, generando un efecto óptico 3D de capas sin tocar el suelo transitable.
  * Eclosión orgánica de enemigos: reubicación de los puntos de oleada a los centros de los dos cúmulos/coágulos (`(120, 360)` y `(1040, 370)`).
  * Animación procedural suavizada con Tween: pulsación celular sutil (`scale = (1.05, 0.95)` con transición sinusoidal suave `TRANS_SINE`) para que la eclosión sea delicada y no invasiva, mientras el enemigo emerge desde `scale = (0.65, 0.65)` hasta su tamaño normal.
  * Sistema de goteo de suero azul neón (`GoteoAguja`): nodo `CPUParticles2D` situado en la punta de la cánula metálica de la aguja (`Vector2(228, 234)`), emitiendo gotas pixel art bioluminiscentes (`Color(0.25, 0.9, 1.0)`) con gravedad que caen hacia el lecho vascular.
- [x] **Tarea 11 (Palpitación Bio-Rítmica en Órganos y Coágulos):**
  * Extensión de `ElementoPrimerPlanoOclusion.gd` con soporte de latido orgánico continuo (`habilitar_palpitacion`, `fuerza_palpitacion`, `velocidad_palpitacion`, `centro_pulso`).
  * Simulación de respiración/palpitación celular suave y continua mediante curva senoidal unipolar `(1.0 - cos(t)) * 0.5`: el tejido reposa en su escala base (1.0) y se expande/infla hacia afuera hasta +4.5% / +5% (`fuerza_palpitacion = 0.045 - 0.05`), retornando suavemente a su estado normal sin encogerse por debajo de su tamaño base.
  * Anclaje geométrico anatómico en las bases de las piezas del escenario:
    - Esquinas inferiores (`PrimerPlanoBordeIzq`: `Vector2(80, 630)`, `PrimerPlanoBordeDer`: `Vector2(1070, 630)`).
    - Coágulos / Cúmulos laterales (`PrimerPlanoCumuloIzq`: `Vector2(80, 324)`, `PrimerPlanoCumuloDer`: `Vector2(1062, 315)`), con frecuencias orgánicas desfasadas (`1.7` y `1.9` latidos/s) para evitar sincronización artificial y otorgar vida a la masa celular.
  * Integración con la eclosión de enemigos (`animar_impulso_eclosion()`): cuando un enemigo nace de un coágulo, se induce un impulso celular complementario sin interrumpir el ciclo continuo de respiración del tejido.
  * Sincronización en tiempo real de escala y posición en la sombra de relieve 3D gemela y compatibilidad con el sistema de oclusión translúcida al pasar héroes.
- [x] **Tarea 12 (Paleta de Color Pixel Art - Enemigo Común de Tentáculos):**
  * Remapeo cromático de la hoja de sprites original (`spritesheet.png`, 384x48 en 8 cuadros de 48x48) en `res://sprites/Heroes/Enemigos/Enemigo comun tentaculos/` y `res://assets/Heroes/Enemigos/Enemigo comun tentaculos/`.
  * Conversión del tono morado/rojizo a un degradado verde orgánico bio-tóxico:
    - **Extremos y tentáculos exteriores:** Verde oscuro esmeralda/arterial profundo para crear contraste y silueta marcada contra el fondo del lecho vascular.
    - **Núcleo y centro del cuerpo:** Verde claro bioluminiscente con mayor luminosidad, resaltando el volumen y la anatomía celular en pixel art.
  * Sincronización e importación directa en Godot para [`Enemigo.tscn`](file:///c:/Users/Arturo/Documents/Godot/lyra/escenas/Enemigo.tscn) sin alterar sus animaciones por frames.
- [x] **Tarea 13 (Integración de Lyra con Secuencias y Spritesheets Auténticos 48x48):**
  * Migración de Lyra modular basada en piezas sueltas a la arquitectura de secuencias completas de animación probada en [`LyraPruebaArco.tscn`](file:///c:/Users/Arturo/Documents/Godot/lyra/escenas/Heroes/Lyra/LyraPruebaArco.tscn).
  * Soporte de todas las hojas de sprites pixel art (48x48 y 128x80):
    - `idle` (22 frames) y `walk` (15 frames).
    - `attack_ranged` (7 frames) y `attack_melee` (7 frames).
    - Estado Desatada: `desatada_idle` (11 frames), `desatada_run` (6 frames), `desatada_attack_ranged` (39 frames) y `desatada_attack_melee` (20 frames).
  * Incorporación del shader de **Aura Orgánica Bioluminiscente** activa durante el estado Desatada.
  * Mantenimiento estricto del control táctico por clics/toque en lecho vascular (`NavigationAgent2D`), selección de personaje por UI y auto-ataque en rango sin controles de teclado.
- [x] **Tarea 14 (Refactorización Integral del Sistema de Combate de Lyra y Regla de Inmovilidad Estricta):**
  * **Regla General de Oro:** Los héroes y enemigos sólo pueden atacar cuando están 100% de pie e inmóviles (`velocity == Vector2.ZERO` y sin orden de marcha activa).
  * **Corrección del Bucle Infinito y Doble Ataque:**
    - Remoción de `loop_mode = 1` en las animaciones de ataque (`attack_ranged`, `attack_melee`, `desatada_attack_ranged`, `desatada_attack_melee`), evitando bucles perpetuos de ataque al vaciarse el objetivo.
    - Eliminación de pistas de método duplicadas dentro del `AnimationPlayer` de Lyra que generaban impactos dobles por frame. El daño y disparo ahora están gobernados limpiamente por [`Heroe.gd`](file:///c:/Users/Arturo/Documents/Godot/lyra/scripts/Heroe.gd) y [`Lyra.gd`](file:///c:/Users/Arturo/Documents/Godot/lyra/scripts/Heroes/Lyra.gd).
  * **Sistema Híbrido y Pasivas de Lyra:**
    - **Combate a Distancia (Arco Orgánico, $50\text{ px} < d \le 200\text{ px}$):** Cada 3er ataque aplica empuje cinemático (retroceso/knockback de $170\text{ px/s}$) e incapacitación por aturdimiento ($1.0\text{ s}$).
    - **Combate Melee (Daga Biológica, $d \le 50\text{ px}$):** El primer ataque Y cada 3er ataque aplican veneno celular persistente ($22\text{ de daño}$ a lo largo de $3.5\text{ s}$).
  * **Habilidad Desatada y Ráfaga de Flechas:**
    - Activación de estado Desatada (+50% daño, +40% velocidad, cadencia aumentada, aura bioluminiscente y veneno en todos los golpes).
    - Mientras Lyra esté en estado Desatada, el botón de habilidad en [`InterfazBatalla.gd`](file:///c:/Users/Arturo/Documents/Godot/lyra/scripts/InterfazBatalla.gd) muta visualmente a `🏹 [Q] Ráfaga`, permitiendo ejecutar una ráfaga rápida de 5 flechas direccionadas con la velocidad de animación acelerada proporcionalmente (`speed_scale = 1.8`). Al expirar el estado, el botón retorna a su cooldown normal.
- [x] **Tarea 15 (Corrección de Desaparición de Lyra y Cooldown de Ráfaga de Flechas):**
  * **Causa Raíz de Desaparición Solucionada:**
    - La hoja `Lyra desatada morado arco/spritesheet.png` contenía un fotograma 38 completamente vacío/transparente al final de la franja. Al terminar la animación se quedaba estacionada en ese cel invisible.
    - Además, al terminar el ciclo de 5 flechas en `_procesar_rafaga_flechas()`, faltaba restablecer el estado forzado a `desatada_idle`/`desatada_run`.
    - Se recortó el fotograma 38 en `Lyra.tscn` (reproduciendo 38 cuadros válidos 0-37 en 0.608s) y se programó la transición inmediata a reposo con restitución de visibilidad y alfa completo.
  * **Cooldown Específico para Ráfaga:**
    - Añadida constante `COOLDOWN_RAFAGA` y contador `cooldown_rafaga_restante` en [`Lyra.gd`](file:///c:/Users/Arturo/Documents/Godot/lyra/scripts/Heroes/Lyra.gd).
    - Reflejo en tiempo real en la UI ([`InterfazBatalla.gd`](file:///c:/Users/Arturo/Documents/Godot/lyra/scripts/InterfazBatalla.gd)): el botón `🏹 [Q] Ráfaga` muestra sombreado, barra de progreso y temporizador descendente, reactivándose con su resalte morado solo cuando el enfriamiento llega a 0.0s.
- [x] **Tarea 17 (Integración de Phagos y Aura con Spritesheets 48x48 y Regla Estricta de Inmovilidad):**
  * **Integración de Phagos (Tanque Defensor):**
    - Escena creada en [`Phagos.tscn`](file:///c:/Users/Arturo/Documents/Godot/lyra/escenas/Heroes/Phagos/Phagos.tscn) con script [`Phagos.gd`](file:///c:/Users/Arturo/Documents/Godot/lyra/scripts/Heroes/Phagos.gd), migrado del modelo modular a la arquitectura limpia de hojas de sprites completas (48x48):
      * `idle`: 14 fotogramas (`res://Assets/Heroes/Phagos/Secuencias_48x48/Phagos assets Idle/spritesheet.png`).
      * `move`: 8 fotogramas (`res://Assets/Heroes/Phagos/Secuencias_48x48/Phagos caminar/spritesheet.png`).
      * `attack`: 6 fotogramas (`res://Assets/Heroes/Phagos/Secuencias_48x48/Phagos ataque/spritesheet.png`) con golpe de escudo en combate cuerpo a cuerpo ($d \le 52\text{ px}$).
    - **Regla estricta:** Solo ataca cuando está 100% de pie e inmóvil (`velocity == Vector2.ZERO` y sin orden de marcha activa).
    - **Habilidad "Escudo Fagocítico" (Tecla [W] / HUD):** Despliega la bio-burbuja celular translúcida (`alfa = 0.35` con pulso dinámico senoidal), protegiendo y mitigando daño durante 5.0s con 10.0s de recarga.
  * **Integración de Aura (Soporte y Táctico):**
    - Escena creada en [`Aura.tscn`](file:///c:/Users/Arturo/Documents/Godot/lyra/escenas/Heroes/Aura/Aura.tscn) con script [`Aura.gd`](file:///c:/Users/Arturo/Documents/Godot/lyra/scripts/Heroes/Aura/Aura.gd):
      * `idle`: 10 fotogramas (`res://Assets/Heroes/Aura/Secuencias_48x48/Aura Idle/spritesheet.png`).
      * `move`: 8 fotogramas (`res://Assets/Heroes/Aura/Secuencias_48x48/Caminar/spritesheet.png`).
      * `attack`: 9 fotogramas (`res://Assets/Heroes/Aura/Secuencias_48x48/Aura ataque/spritesheet.png`) canalizando su báculo.
      * `curar`: 6 fotogramas (`res://Assets/Heroes/Aura/Secuencias_48x48/Aura curacion/spritesheet.png`).
    - **Combate a Distancia:** Rayo bio-energético bioluminiscente directo (`Line2D` con núcleo brillante) conectado desde la punta del báculo hacia el objetivo en rango ($d \le 180\text{ px}$).
    - **Regla estricta:** Solo ataca o canaliza cuando está 100% de pie e inmóvil. Al moverse, cancela cualquier rayo activo y prioriza la marcha.
    - **Habilidad "Aura Regenerativa" (Tecla [E] / HUD):** Despliega un halo verde en perspectiva 2.5D en el suelo junto con emisión de bio-partículas ascendentes, restaurando +40 HP a los aliados del escuadrón.
  * **Sincronización con el Catálogo Global:**
    - [`GestorGlobal.gd`](file:///c:/Users/Arturo/Documents/Godot/lyra/scripts/GestorGlobal.gd) actualizado para asociar a Aura con su escena empaquetada real `res://escenas/Heroes/Aura/Aura.tscn`, permitiendo que el nivel de batalla instancie a todo el escuadrón (Lyra, Phagos y Aura) en sus ranuras fijas [0, 1, 2] con sus spritesheets auténticos.
- [x] **Tarea 18 (Escalado Visual Homogéneo al 150% para Héroes y Enemigos):**
  * **Ampliación de Escala Visual a 1.5x:**
    - **Lyra ([`Lyra.gd`](file:///c:/Users/Arturo/Documents/Godot/lyra/scripts/Heroes/Lyra.gd) y [`Lyra.tscn`](file:///c:/Users/Arturo/Documents/Godot/lyra/escenas/Heroes/Lyra/Lyra.tscn)):** Se limpiaron las pistas de escala fijas del `AnimationPlayer` que forzaban `Vector2(1, 1)` y se configuró el contenedor `Visual` con escala `Vector2(1.5, 1.5)`. En `orientar_personaje()`, el volteo horizontal preserva `scale = Vector2(-1.5, 1.5)` sin aplastar ni desfasar la silueta ni los puntos de disparo/melee.
    - **Phagos ([`Phagos.gd`](file:///c:/Users/Arturo/Documents/Godot/lyra/scripts/Heroes/Phagos.gd)):** `Visual.scale = Vector2(1.5, 1.5)` con orientación horizontal simétrica `Vector2(±1.5, 1.5)`. El escudo fagocítico y las animaciones de 48x48 crecen en proporción perfecta.
    - **Aura ([`Aura.gd`](file:///c:/Users/Arturo/Documents/Godot/lyra/scripts/Heroes/Aura/Aura.gd)):** `Visual.scale = Vector2(1.5, 1.5)` con orientación simétrica `Vector2(±1.5, 1.5)`. El báculo, rayo bio-energético y áreas de curación coinciden con su nueva presencia visual.
    - **Enemigos Patógenos ([`Enemigo.gd`](file:///c:/Users/Arturo/Documents/Godot/lyra/scripts/Enemigo.gd)):** `sprite_enemigo.scale = Vector2(1.5, 1.5)`. Los patógenos de tentáculos ahora lucen más imponentes y legibles en el lecho vascular, manteniendo sus cajas de colisión y áreas de navegación balanceadas.
- [x] **Tarea 19 (Corrección de Proporción Anatómica en Animaciones de Ataque de Lyra):**
  * **Diagnóstico de la discrepancia de tamaño:**
    - Al analizar pixel a pixel las hojas de sprites, se identificó que en `Idle` y `Walk` la altura dibujada del cuerpo de Lyra es de **44 píxeles** (abarcando casi todo el lienzo de 48x48).
    - En cambio, en las hojas originales de ataque base (`attack_ranged` y `attack_melee`), la ilustración del cuerpo se dibujó originalmente a una escala menor (**26 a 29 píxeles** de altura), lo cual hacía que al pasar de caminar o reposo a atacar, el personaje pareciera encogerse un ~35%.
  * **Solución implementada:**
    - En `_cambiar_estado_sprite()` de [`Lyra.gd`](file:///c:/Users/Arturo/Documents/Godot/lyra/scripts/Heroes/Lyra.gd), se programó una compensación de escala interna directa sobre el `Sprite2D`:
      * Cuando el estado es `attack_ranged` o `attack_melee`, `sprite.scale = Vector2(1.5, 1.5)` junto con el offset de anclaje corregido a nivel de los pies (`Vector2(0, -18)` y `Vector2(0, -16)`).
      * Para los demás estados (`idle`, `walk`, `desatada_idle`, etc.), `sprite.scale = Vector2(1.0, 1.0)`.
    - De esta manera, el tamaño corporal y la cabeza de Lyra mantienen exactamente la misma escala y proporción continua durante el ataque con arco y daga que durante la caminata y el reposo.
- [x] **Tarea 20 (Resolución de Conflicto de Registro Global de Clases en Godot 4):**
  * **Causa del error:**
    - Godot escanea todos los archivos `.gd` dentro del proyecto al iniciar e indexa las sentencias `class_name`. Los archivos de respaldo generados durante las migraciones anteriores (`Lyra_modular_backup.gd`, `Lyra_sprite_prev.gd` y `Phagos_modular_backup.gd`) tenían declaradas las mismas clases globales (`class_name HeroinaLyra` y `class_name HeroePhagos`), provocando la colisión `"hides a global script class"`.
  * **Corrección:**
    - Se comentaron las declaraciones `class_name` en dichos archivos de respaldo históricos para que conserven todo su código de consulta sin registrarse como clases globales duplicadas en el motor.
- [x] **Tarea 21 (Pulido de Combate de Aura, Bloqueo de Ataque Ininterrumpible y Área de Sanación +100%):**
  * **Fijación de Blanco y Fin de Movimiento Brusco del Rayo de Aura:**
    - Se implementó `objetivo_ataque_actual` y `ultima_posicion_objetivo_ataque` en [`Aura.gd`](file:///c:/Users/Arturo/Documents/Godot/lyra/scripts/Heroes/Aura/Aura.gd).
    - Si el objetivo muere mientras Aura ya lo está golpeando con el rayo, este mantiene su vector hacia las coordenadas donde cayó dicho enemigo hasta concluir su animación completa de 0.9s. De este modo, se eliminó el salto brusco e instantáneo del rayo hacia otro enemigo en mitad de la misma ráfaga.
  * **Ampliación del Área de Sanación al 100% (+100% más grande):**
    - Se duplicó el radio del halo visual sobre el suelo de `46.0 px` a **`92.0 px`** (`_dibujar_halo_curacion()`).
    - Se amplió el radio de emisión de bio-partículas de `42.0 px` a **`84.0 px`** con aumento a 70 partículas ascendentes, logrando una cobertura de suelo 2.5D el doble de amplia y llamativa.
- [x] **Tarea 22 (Ajuste Ergonómico de Tiempos de Ataque y Cancelación Fluida para Aura y Phagos):**
  * **Libertad de Movimiento Inmediato:**
    - Se eliminó el bloqueo que impedía a los héroes responder al movimiento mientras atacaban. Ahora, en el momento exacto en que el jugador hace clic en el suelo para mover a Aura o Phagos, el personaje atiende la orden de inmediato.
  * **Agilidad y Reducción del Tiempo de Espera:**
    - **Cadencia base acelerada:**
      * Aura: Reducido `tiempo_entre_ataques` de `1.0s` a **`0.55s`** para un ritmo de combate a distancia dinámico con su báculo.
      * Phagos: Reducido `tiempo_entre_ataques` de `1.0s` a **`0.65s`** para asestar sus golpes de broquel con mayor rapidez.
    - **Penalización por cancelación atenuada:** Si el jugador interrumpe el ataque en curso moviendo al personaje, la penalización de recarga al detenerse es de solo un breve intervalo de **`0.35s`** (en lugar de obligar a esperar el tiempo completo), permitiendo volver a atacar casi de inmediato tras reposicionarse.
    - **Impacto sincronizado ágil:** La ventana de aplicación de daño ocurre a los `0.18s` (Aura) y `0.16s` (Phagos), evitando daño gratuito si se cancela al milisegundo 0, pero asegurando una respuesta de impacto inmediata y reactiva.

- [x] **Tarea 23 (Integración de Sombras Elípticas a Ras de Suelo para los Héroes):**
  * **Textura de Sombra Pixel Art:**
    - Creadas texturas pixel art suaves y concéntricas con transparencia gradual en `sprites/Efectos/` y `Assets/Efectos/` (`sombra_suelo_32x16.png` y `sombra_suelo_44x22.png`) con paleta armónica arterial oscura (`Color(15, 5, 25)`).
  * **Anclaje e Integración en [`Heroe.gd`](file:///c:/Users/Arturo/Documents/Godot/lyra/scripts/Heroe.gd):**
    - Método `_inicializar_sombra_suelo()`: instancia automáticamente un nodo `Sprite2D` anclado a la base de los pies (`position = Vector2(0.0, 1.0)`).
    - **Corrección de visibilidad y orden de dibujado 2D:**
      * Se configuró `z_index = 0` con `show_behind_parent = true`. Esto resolvió que la sombra quedara oculta detrás del fondo del mapa (ya que con `z_index = -1` el motor de renderizado de Godot enviaba la sombra por debajo de la textura del fondo arterial en capa 0). Con `show_behind_parent = true`, se dibuja siempre sobre el fondo del escenario pero por debajo de los pies del personaje.
      * Se incrementó el contraste con opacidad al 92% y tinte negro profundo vascular (`Color(0.02, 0.0, 0.04, 0.92)`).
    - Proporciones adaptadas a la escala 1.5x de cada héroe con mayor notoriedad:
      * **Lyra:** Escala `Vector2(1.35, 1.15)`.
      * **Phagos:** Escala `Vector2(1.7, 1.45)`, reflejando su mayor peso y volumen como tanque.
      * **Aura:** Escala `Vector2(1.3, 1.15)`.
    - Logra una integración 2.5D sólida donde los héroes se sienten anclados y con relieve sobre el suelo vascular.

- [x] **Tarea 24 (Sistema de Retroalimentación de Impacto: Destello de Golpe, Números Flotantes y Barra de Vida Reactiva):**
  * **Destello de Impacto (Hit Flash):**
    - Shader de `canvas_item` de alto rendimiento (`shaders/hit_flash.gdshader`) que conmuta el sprite del patógeno a blanco puro por **0.09s** al recibir daño respetando la silueta pixel art.
  * **Números Flotantes de Daño (Floating Combat Numbers):**
    - Script [`NumeroDanoFlotante.gd`](file:///c:/Users/Arturo/Documents/Godot/lyra/scripts/Efectos/NumeroDanoFlotante.gd) con animación pop, ascenso suave con desaceleración y desvanecimiento tras 0.55s.
    - Se genera sobre la cabeza del enemigo en [`Enemigo.gd`](file:///c:/Users/Arturo/Documents/Godot/lyra/scripts/Enemigo.gd#L510-L530) mostrando la cifra exacta del daño mitigado tras defensa.
  * **Elevación e Iluminación de Barras de Vida de Héroes:**
    - Se elevaron las barras de vida de Lyra, Phagos y Aura de `Y = -48` a **`Y = -68`** (y etiquetas de nombres a **`Y = -84`**), quedando nítidamente por encima de la cabeza de los héroes a escala 1.5x sin tapar sus peinados ni rostros.
    - **Destello de daño en barra de vida:** En [`Heroe.gd`](file:///c:/Users/Arturo/Documents/Godot/lyra/scripts/Heroe.gd), al recibir daño la barra de vida se ilumina instantáneamente con un destello rojizo claro brillante (`Color(2.2, 0.55, 0.55, 1.0)`) y recupera su color en 0.22s mediante un `Tween` suave.

- [x] **Tarea 25 (Generación Exclusiva de Enemigos en Coágulo Derecho para Nivel 1):**
  * **Configuración Parametrizada en [`NivelBatalla.gd`](file:///c:/Users/Arturo/Documents/Godot/lyra/scripts/NivelBatalla.gd):**
    - Se agregó la variable exportada `@export var solo_spawn_derecho: bool = true` (activa por defecto para el Nivel 1).
    - Se definió el arreglo constante `PUNTOS_SPAWN_COAGULO_DERECHO` con 3 coordenadas sobre el coágulo derecho: centro `(1040, 370)`, borde inferior `(1020, 400)` y borde superior `(1050, 340)`.
    - Al dispararse una oleada en el Nivel 1, los enemigos eclosionan exclusivamente desde el extremo derecho, evitando apariciones sorpresa a espaldas del escuadrón en el coágulo izquierdo.
    - En [`Nivel2.tscn`](file:///c:/Users/Arturo/Documents/Godot/lyra/escenas/Nivel2.tscn) se mantiene `solo_spawn_derecho = false` para conservar la generación en ambos extremos en niveles avanzados.

- [x] **Tarea 26 (Restauración de Fondos Originales en Alta Resolución para Niveles 1 al 4):**
  * **Alineación y Calidad HD sin Pixelado:**
    - **Nivel 1 ([`NivelBatalla.tscn`](file:///c:/Users/Arturo/Documents/Godot/lyra/escenas/NivelBatalla.tscn)):** Generado [`fondo_nivel_1_original_1152x648.png`](file:///c:/Users/Arturo/Documents/Godot/lyra/sprites/Escenarios/Nivel1/fondo_nivel_1_original_1152x648.png) a partir del arte original de referencia en alta resolución (`Assets/Escenario/Referencias/Nivel 1/Nivel 1 referenia.jpg`). Se calibró el encuadre exacto al lecho vascular preservando la compatibilidad pixel a pixel con la malla de navegación (`NavigationPolygon_suelo`) y los elementos de primer plano.
    - **Niveles 2, 3 y 4 ([`Nivel2.tscn`](file:///c:/Users/Arturo/Documents/Godot/lyra/escenas/Nivel2.tscn), [`Nivel3.tscn`](file:///c:/Users/Arturo/Documents/Godot/lyra/escenas/Nivel3.tscn), [`Nivel4.tscn`](file:///c:/Users/Arturo/Documents/Godot/lyra/escenas/Nivel4.tscn)):** Generado [`fondo_nivel_enfermo_original_1152x648.png`](file:///c:/Users/Arturo/Documents/Godot/lyra/sprites/Escenarios/NivelEnfermo/fondo_nivel_enfermo_original_1152x648.png) a partir del arte original (`Assets/Escenario/Referencias/Fondo nivel 1 enfermo sin jeringa 2.jpg`) a 1152x648 con filtrado Lanczos sin compresión a paleta reducida ni pixelado.
  * **Verificación de No-Regresión:**
    - Revisión con el motor Godot 4 en modo headless (`--check-only` y reimportación automática de recursos).
    - Preservación estricta de las mallas de navegación, zonas transitables y jerarquía visual.

- [x] **Tarea 27 (Incremento Proporcional de Enemigos Débiles por Oleada en Cada Nivel):**
  * **Ajuste de Densidad en Oleadas ([`NivelBatalla.gd`](file:///c:/Users/Arturo/Documents/Godot/lyra/scripts/NivelBatalla.gd)):**
    - Se incrementó la variable base exportada `@export var enemigos_por_oleada: int` de **2 a 3**, aumentando automáticamente la densidad de patógenos débiles (EnemigoTentáculos y TromboVástago) en todos los niveles que emplean la configuración base (Niveles 1 al 9).
    - En los niveles avanzados con lecho arterial extendido ([`Nivel11.tscn`](file:///c:/Users/Arturo/Documents/Godot/lyra/escenas/Nivel11.tscn), [`Nivel12.tscn`](file:///c:/Users/Arturo/Documents/Godot/lyra/escenas/Nivel12.tscn) y [`Nivel13.tscn`](file:///c:/Users/Arturo/Documents/Godot/lyra/escenas/Nivel13.tscn)), se incrementó `enemigos_por_oleada` de **3 a 4**, agregando más enemigos débiles a cada oleada.
  * **Respeto a las Reglas de Oro de Balance (DISENO.md):**
    - Se mantienen intactos los límites de enemigos fuertes (máximo 2 del mismo tipo y máximo 3 en total en pantalla, sin apariciones en oleadas consecutivas). Todo el incremento de spawns se traduce exclusivamente en mayor presencia de enemigos débiles para el escuadrón.
  * **Verificación de Compilación y Sintaxis:**
    - Validación satisfactoria con `Godot.exe --headless --check-only` sin errores ni advertencias.

- [x] **Tarea 28 (Solución de Atasco en Extremos del Lecho y Regeneración al Iniciar Mundo):**
  * **Resolución de Atascos en Niveles 1 al 4 ([`NivelBatalla.gd`](file:///c:/Users/Arturo/Documents/Godot/lyra/scripts/NivelBatalla.gd) y [`Enemigo.gd`](file:///c:/Users/Arturo/Documents/Godot/lyra/scripts/Enemigo.gd)):**
    - Se recalibraron los puntos de spawn de oleadas (`PUNTOS_SPAWN_OLEADAS` y `PUNTOS_SPAWN_COAGULO_DERECHO`) situándolos holgadamente hacia el interior del lecho vascular (alejándolos de las curvas estrechas superiores `(1050, 340)` y `(120, 360)` hacia zonas libres `(1015, 395)` y `(145, 395)`).
    - Se potenció la rutina de desatasco automático en [`Enemigo.gd`](file:///c:/Users/Arturo/Documents/Godot/lyra/scripts/Enemigo.gd): si una unidad queda atrapada o sin avance durante más de 0.20s, se aplica una fuerza de desvío y vector de escape hacia el centro libre del lecho vascular arterial `(576, 470)`, forzando además la actualización de ruta del `NavigationAgent2D`.
  * **Regla de Curación y Resurrección de Héroes por Mundo ([`NivelBatalla.gd`](file:///c:/Users/Arturo/Documents/Godot/lyra/scripts/NivelBatalla.gd)):**
    - Al ingresar al inicio de cada nuevo mundo (**Mundo 2** en Nivel 6 y **Mundo 3** en Nivel 11), el estado persistente de salud (`estado_vida_escuadron`) se restablece automáticamente a pleno.
    - Todos los héroes supervivientes recuperan el 100% de su salud máxima, y cualquier héroe que haya caído en el mundo anterior resucita y vuelve a desplegarse en combate con su vida completa.
  * **Verificación de No-Regresión:**
    - Validación con `Godot.exe --headless --check-only` confirmando 0 errores de sintaxis y compatibilidad integral.

## Fase 15: Balance Gradual del Mundo 1 (Niveles 1 al 5)
- [x] **Ajuste aislado de dificultad para el aprendizaje:**
  * Nivel 1 conserva sus oleadas y reducción de vida/velocidad, y ahora aplica el factor de daño previsto al atributo real `poder_ataque`.
  * Nivel 2 genera 4 enemigos por oleada con un intervalo de 7 segundos, configurado antes de crear el temporizador.
  * Niveles 3 y 4 reducen un 15% el daño de enemigos no jefes mediante una condición explícita de nivel.
  * El jefe del Nivel 5 reduce su daño normal de 32 a 27 y el de su fase de embestidas de 42 a 36. El ajuste se activa desde `NivelBatalla` solo en el nivel 5; conserva vida, fases y mecánicas.
- [x] **No-regresión de mundos posteriores:**
  * Niveles 6 en adelante conservan sus estadísticas y generación de enemigos.
  * Las apariciones del jefe fuera del Nivel 5, incluido el Nivel 14 y Supervivencia, mantienen el daño original.
- [x] **Verificación:**
  * Validación con `Godot.exe --headless --check-only` y `git diff --check`.

















