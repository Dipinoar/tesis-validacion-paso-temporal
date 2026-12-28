# Validación independiente del valor predictivo de una pregunta sobre contactos externos

## Pregunta y alcance

¿En qué escenarios de error de clasificación cambia la precisión al añadir el recuento de contactos de otras comunidades a la información de cuotas y grados? Interesa la magnitud de la diferencia entre las cargas de D y K. La corrección multiplica por un factor positivo y conserva la política. La simulación compara predicciones, sin atribuir al ajuste un ahorro de cruces.

Este registro fija las reglas tras la exploración de la reserva de mezcla de diciembre de 2026. El estudio confirmatorio usa otra reserva y otro espacio de semillas. Es una validación con redes sintéticas del mismo generador. La correlación, las tasas y los sesgos son hipótesis de estrés. No se han estimado mediante encuestas reales.

## Datos congelados

Se mantienen las ecuaciones y el motor utilizados en la validación de mezcla, sin reestimar coeficientes ni escoger cupos según el resultado. El estudio consta de 1.800 grafos, 600 por mezcla del 15 %, 20 % y 25 %. En cada mezcla se cruzan cinco tamaños, tres grados medios, dos familias y cinco valores de CV. Cada uno de estos 150 estratos aporta cuatro grafos, uno por rotación. Cada red cubre cuatro de las 16 combinaciones de cuotas, dos muestras iniciales y dos realizaciones de cada política por decisión. Resultan ocho decisiones y 32 trayectorias por red. Se prevén 14.400 decisiones y 57.600 trayectorias. Los 240 controles históricos son verificaciones técnicas y quedan excluidos.

La asignación y las semillas figuran en el manifiesto. El espacio de generación es tesis-errores-encuesta-20261227-v1. Se exige que las semillas y las huellas de los grafos nuevos sean diferentes de las del estudio exploratorio. Aunque se reutilizan las etiquetas M0001 a M1800, los grafos se identifican con la campaña y su etiqueta. No se usan los nuevos desenlaces antes del cierre completo. No se seleccionan sustitutos por sus resultados. Un estudio incompleto no se interpreta como confirmatorio.

## Observación y predicción

Se usan las personas que recibirían un cupo por grado al inicio. Cada una aporta el número de vecinos distintos y la cantidad de esos vecinos que pertenece a otra comunidad. Se cuenta una sola vez a cada vecino por respuesta y se mantienen las menciones entre entrevistados. Se conserva el total T. El simulador conoce los X externos reales. El predictor de recuentos sólo recibe la fracción declarada X' / T. Los errores no modifican las entrevistas, los cupos ni las trayectorias.

Sea p la predicción congelada por cuotas y grados. Para la decisión i se observa la diferencia de cargas medias de D y K entre las dos realizaciones por política. Las respuestas se simulan 1.000 veces por decisión, mecanismo y tasa positiva. En cada repetición el error absoluto es el valor absoluto de p multiplicado por (X' / T)/0,20 menos la diferencia observada, con el valor absoluto aplicado a toda la resta. Se exige que las decisiones tengan contactos internos y externos, con denominador positivo. Si una respuesta simulada no declara externos se conserva p y se contabiliza el respaldo. Cualquier incumplimiento de estas condiciones o un solo respaldo detiene el análisis para revisión antes de interpretar los resultados. Se promedia el error de las repeticiones antes de comparar con el error absoluto de p. Una diferencia positiva de errores (básico menos recuento) favorece la pregunta. La unidad es cruces por mil personas.

## Errores simulados

Las tasas e son 0,05, 0,10 y 0,20 por mención. En cada tasa se prueban cuatro mecanismos por separado. Se conservan también la pregunta exacta, el ajuste por aristas dirigidas y los errores simétricos independientes como referencias descriptivas.

1. Asimetría. Sean a la probabilidad de clasificar como externo un contacto interno y b la probabilidad inversa. Con u = X/T y r = b/a se toma a = e/(1 − u + ru) y b = ra. Así cada decisión conserva la tasa esperada de errores e. En mas_externos se usa r = 0,5 y en mas_internos r = 2. Los nombres indican la mayor probabilidad condicional. Los números de errores de ambos tipos son binomiales independientes. El simulador emplea u para construir el escenario de medición y el predictor carece de ese dato.
2. Dependencia por entrevistado. Con probabilidad q se invierte la interpretación de todos los contactos de una persona. Luego se invierte cada clasificación con probabilidad h, de forma independiente. Con h = (1 − raíz(1 − 4(1 − ρ)e(1 − e)))/2 y q = (e − h)/(1 − 2h), cada indicador de equivocación tiene probabilidad e y dos indicadores de la misma persona tienen correlación ρ. Se usa 0,05 en cor_baja y 0,20 en cor_alta. Los entrevistados son independientes. El número de personas con inversión común se simula por grupos de igual diferencia entre contactos internos y externos. Este agrupamiento reproduce la distribución del recuento total. Es un mecanismo específico de dependencia.
3. Las respuestas de dos personas que comparten un vínculo se sortean por separado. Cada decisión se trata como una situación de entrevista distinta. Las simulaciones de medición usan las semillas especificadas en el programa, distintas de las exploratorias y de la difusión. No se evalúan errores de omisión de vecinos ni incertidumbre en el total.

## Inferencia y criterio de lectura

Se formarán 12 contrastes primarios, uno por mecanismo y tasa, todos frente al predictor de cuotas y grados. En cada red se promedian las ocho diferencias de error absoluto. La estimación global es el promedio de las tres medias de mezcla, con peso 1/3 por mezcla. Para una mezcla j con n = 600 medias por red de varianza muestral s² se usa v_j = s²/(9n). El error estándar es la raíz de la suma de los v_j y los grados de libertad se aproximan por (suma v_j)² / suma(v_j²/(n−1)). Así se excluye la variación sistemática entre mezclas y se conserva la heterogeneidad dentro de cada mezcla. Es una aproximación para el catálogo equilibrado, sin garantía de cobertura exacta.

La hipótesis nula es reducción media cero. Se informarán los doce intervalos bilaterales de Bonferroni de nivel individual 1 − 0,05/12, con cobertura familiar nominal del 95 %. Un límite inferior positivo significa mejora, un límite superior negativo indica deterioro y un intervalo que incluya cero da un resultado inconcluso. No se interpreta falta de significación como equivalencia. No hay una regla de éxito que exija doce signos iguales o doce rechazos. Se conservarán todas las filas. Las respuestas simuladas son repeticiones de medición y no amplían el tamaño muestral independiente.

Las comparaciones emparejadas frente a errores simétricos independientes a igual tasa, los porcentajes, los desgloses por mezcla y cuota y los intervalos puntuales del 95 % serán secundarios y descriptivos. Se controlarán los momentos de la proporción declarada, el error estándar de Monte Carlo, las identidades de selección y las elecciones de política. La simulación no identifica un umbral universal de error ni prueba la viabilidad de las respuestas en terreno.

## Potencia y cierre

Se eligieron 1.800 redes para reproducir la reserva de mezcla completa dentro del presupuesto. La potencia se calcula antes de la validación a partir de las medias y dispersiones exploratorias, para una prueba bilateral por escenario con el mismo ajuste familiar. La planificación incluye un supuesto alternativo de efecto 25 % menor en magnitud y dispersión 25 % mayor, efectos fijos y magnitudes mínimas detectables. Son proyecciones condicionales. Un contraste con potencia baja se mantiene y puede resultar inconcluso. Los valores de planificación no se tratan como evidencia de la nueva reserva.

El lanzamiento se limita a dos máquinas Spot, con la misma hora absoluta de apagado para cualquier reposición dentro de la ejecución. Sólo se analizan resultados tras verificar el cierre, los controles, la integridad y la eliminación de las máquinas y sus discos. La información de registro es interna, sin prerregistro público.
