# Reserva confirmatoria de F, G y T con seis repeticiones de G

Este plan fija los estimadores, los intervalos y las decisiones antes de generar la reserva. La ejecución de la reserva depende del cierre íntegro del desarrollo reforzado y de que la opción de seis repeticiones cumpla todos los criterios registrados de información, control de errores y potencia conjunta. La meta mínima de potencia es 80 % en todos los escenarios de planificación. La referencia deseable es 90 %.

## Separación de las fases

El piloto aportó 28.800 trayectorias. El desarrollo posterior añade 28.800 ordinarias y 1.600 específicas para medir de nuevo la dispersión de G. Las 59.200 trayectorias se verifican antes de congelar las políticas. El ajuste de F usa exclusivamente las 57.600 ordinarias. Al congelar se guardan la tabla de cuotas, los coeficientes de la regla y su representación binaria. Se verifican sus huellas antes del análisis. La reserva queda excluida del entrenamiento y de la selección de modelos, tamaños y comparadores.

Se fija una única reserva independiente de **65.600 trayectorias de estudio**. Sus 400 bloques ordinarios R aportan 57.600 trayectorias en 1.200 grafos, con tres grados por bloque, tres celdas por grafo, dos entrevistas iniciales, dos réplicas dinámicas por secuencia y cuatro políticas. Los 500 bloques Z aportan 8.000 trayectorias en 1.000 grafos exclusivamente para G. Cada Z compara dos grados con dos políticas en una celda, dos muestras y dos réplicas por muestra. Los controles históricos se excluyen del análisis.

Se exigen el cierre íntegro, la verificación de las huellas, la correspondencia unívoca con las asignaciones y los pares completos. Se conservan las redes extremas y las extinciones tempranas. Una interrupción o una asignación incompleta impide emitir un dictamen parcial. Se aplica el análisis previsto una vez, sin ampliar la reserva en función de los resultados observados.

## Desenlace y emparejamiento

Y mide cruces intercomunitarios acumulados durante 30 episodios por mil nodos. Se promedian las dos réplicas dinámicas por muestra antes de calcular Δ = Y(D) − Y(K). Un signo positivo favorece a K. D usa grado entre entrevistados y K, nominación con sustitución. DN y KN aplican la prioridad a quienes nunca han recibido protección. Se conservan las diferencias emparejadas dentro del bloque. Los dos contrastes de referencia G y T usan entrevistas al 10 % y protección al 7,5 %.

## F · Beneficio de la información local

La tabla predice la media ponderada de Δ por cada una de las 15 celdas. La regla predice Δ mediante mínimos cuadrados ponderados con 15 interceptos de celda y nueve términos adicionales. Se usan x = (CV inicial − 0,56)/0,10, z = (media inicial de vecinos − 28)/10, u = (fracción entrevistada − 0,075)/0,025 y v = (saturación − 0,75)/0,15. Los términos son x, z, x², z², xz, xu, xv, zu y zv. Se suma a la pérdida cuadrática ponderada la suma de los cuadrados de sus nueve coeficientes, con multiplicador uno. Los interceptos no se penalizan. Las saturaciones del 60 % y 90 % pesan dos y las restantes una. Se conservan las transformaciones y la escala de penalización del desarrollo. Se ajusta una vez con todas las filas ordinarias del desarrollo, incluidas las del piloto.

La tabla y la regla eligen K si su respectiva predicción es estrictamente positiva y D en otro caso. La decisión depende de la información inicial y se aplica al horizonte completo. Para cada muestra de la reserva ordinaria se computa Δ multiplicado por la diferencia entre los indicadores de elegir K de la regla y de la tabla. Esa cantidad es la carga de la tabla menos la de la regla. Se promedia con los mismos pesos de cobertura por perfil de CV objetivo y tamaño. Cada cuota y grado tiene el mismo peso efectivo. Las 25 medias de perfil reciben peso 1/25.

## G · Sensibilidad a la conectividad

Se promedian las dos muestras de cada grado y se resta Δ a grado 8 de Δ a grado 16 dentro del bloque. Cada uno de los 100 estratos fijos, cinco CV objetivo por cinco tamaños, dos familias y dos mezclas, aporta seis bloques independientes en la cuota de referencia. Uno proviene de R y cinco de Z. Se promedian los seis valores por estrato y después las 100 medias con igual peso. El grado 12 se conserva para T y F. G refleja la sensibilidad a los generadores recalibrados y a la normalización de transmisión por frecuencia.

Sea s²ₕ la varianza muestral entre los seis valores de G en el estrato h. Se usa aₕ = s²ₕ/(100² × 6). La varianza estimada del promedio es Σaₕ y sus grados de libertad aproximados son (Σaₕ)² / Σ(aₕ²/5).

## T · Prioridad a personas nunca protegidas

En la reserva ordinaria, T es Δ − [Y(DN) − Y(KN)]. Se promedian las muestras, los grados 8, 12 y 16 y los cuatro estratos de familia y mezcla dentro del perfil de CV y tamaño, con igual peso en cada etapa. El promedio final da peso 1/25 a cada perfil. T evalúa el cambio de ventaja al aplicar la política completa. La prioridad puede modificar la composición del grupo protegido.

## Incertidumbre y decisión

Para F y T, sea v la varianza muestral de los cinco promedios por tamaño en cada nivel de CV. La varianza estimada del promedio general es la suma de las cinco v dividida por 125. Los grados de libertad se estiman como (Σv)² / Σ(v²/4). Las diferencias sistemáticas entre tamaños pueden aumentar esta estimación. Las políticas se consideran fijas al analizar la reserva. El reajuste por omisión usado durante la planificación no se aplica en la prueba confirmatoria.

Se emplean intervalos t bilaterales con aproximación de Welch–Satterthwaite. Se informa el valor p bilateral sin ajustar junto con el umbral individual. El nivel bilateral para F y T es 0,05/3 y para G es 0,01. La suma de los umbrales es inferior a 0,05. El control familiar nominal por Bonferroni depende de la validez de las aproximaciones individuales. Si el error estándar estimado es de 10⁻¹⁰ o menor, se informa el efecto y se suspende la inferencia de ese contraste.

- F exige que el límite inferior del intervalo de 98,333… % supere cero. El beneficio material solo se afirma si el mismo límite supera un cruce por mil.
- G exige que el intervalo de 99 % excluya cero. Se informa la dirección del cambio de ventaja.
- T exige que el intervalo de 98,333… % excluya cero. Se informa si la prioridad aumenta o reduce la ventaja.

Se exige que las tres condiciones principales se cumplan simultáneamente para respaldar las tres afirmaciones en conjunto. Las decisiones usan valores sin redondear. Un intervalo que incluye cero no demuestra equivalencia. Un cambio de ventaja no implica una inversión de estrategia. Los resultados se limitan al catálogo y la dinámica ensayados. La potencia proyectada en desarrollo se mantiene separada de las estimaciones confirmatorias.
