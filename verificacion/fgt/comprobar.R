# Rscript --vanilla verificacion/fgt/comprobar.R
source("verificacion/fgt/regla.R")
source("verificacion/fgt/metodos.R")
raiz <- "datos/fgt"
leer <- function(nombre) leer_csv(file.path(raiz, nombre))
cotejar <- function(x, y) {
  stopifnot(isTRUE(all.equal(x, y, tolerance = 1e-9, check.attributes = FALSE)))
}

# Reajustar solo con las filas ordinarias de piloto y desarrollo.
a <- ajuste(leer("piloto.csv.gz"), leer("desarrollo.csv.gz"), catalogo_ajuste(raiz))
modelo <- entrenar(a)
tablas <- tablas_reglas(modelo)
for (nombre in names(tablas)) {
  b <- leer(paste0(nombre, ".csv"))
  t <- tablas[[nombre]]
  i <- match(b[[1]], t[[1]])
  stopifnot(nrow(b) == nrow(t), !anyNA(i), !anyDuplicated(i), identical(names(t), names(b)))
  cotejar(t[i, ], b)
}

# Evaluar en la reserva los coeficientes que se fijaron antes de generarla.
b <- leer("coeficientes.csv")
t <- leer("tabla.csv")
reglas <- list(version = "fgt-reglas-1", beta = setNames(b$valor, b$termino),
               tabla = setNames(t$delta_entrenamiento, t$celda))
m <- reserva(leer("reserva.csv.gz"), catalogo_reserva(raiz))
res <- analizar(m, reglas)
cotejar(res$contrastes, leer("contrastes.csv"))
d <- res$decisiones_F
p <- predecir_F(d$cv0, d$media0, d$m_ppm/1e4, d$q_ppm/1e4)
cotejar(p$delta, d$prediccion)
stopifnot(nrow(d) == 7200, all((p$decision == "K") == d$usa_K),
          all(decidir(m$ordinaria, modelo)$usa_K == d$usa_K))

# Cada celda tiene el mismo peso final aunque el número de observaciones varíe.
g <- leer("ganancia_f.csv")
stopifnot(nrow(g) == 15, !anyDuplicated(g[1:2]))
for (i in seq_len(nrow(g))) {
  h <- d[d$m_ppm == g$entrevistas_pct[i]*1e4 & d$s_pct == g$saturacion_pct[i], ]
  stopifnot(nrow(h) == g$decisiones[i], sum(h$discrepancia) == g$cambios[i])
  cotejar(100*mean(h$discrepancia), g$cambios_pct[i])
  cotejar(mean(h$ahorro), g$ahorro_por_mil[i])
}
cotejar(mean(g$ahorro_por_mil), res$contrastes$efecto[1])

# Comparación descriptiva. El oráculo elige con los desenlaces de la reserva.
id <- interaction(d$grafo, d$m_ppm, d$s_pct, drop = TRUE)
stopifnot(nlevels(id) == 3600L, all(table(id) == 2L))
oraculo <- function(delta) weighted.mean(((delta > 0) - d$tabla_K)*d$delta, d$peso)
por_estrato <- oraculo(ave(d$delta, id, FUN = mean))
por_muestra <- oraculo(d$delta)
fraccion <- res$contrastes$efecto[1]/por_estrato
cotejar(c(por_estrato, por_muestra, fraccion), c(0.343819203704, 0.364934611111, 0.93019409372))
print(c(oraculo_estrato = por_estrato, oraculo_muestra = por_muestra, fraccion_F = fraccion))

gt <- leer("contexto_gt.csv")
stopifnot(identical(gt$condicion, c("grado8", "grado16", "delta", "prioridad")),
          all(gt$bloques == c(rep(nrow(res$bloques_G), 2), rep(nrow(res$referencia_T), 2))))
cotejar(c(mean(res$bloques_G$grado8), mean(res$bloques_G$grado16),
          mean(res$referencia_T$delta), mean(res$referencia_T$prioridad)), gt$D_menos_K)
print(res$contrastes[c("hipotesis", "efecto", "nivel_ic", "lim_inf", "lim_sup", "cumple")],
      row.names = FALSE)
cat("F, G y T verificados. Las 7.200 decisiones de F coinciden con el reajuste.\n")
