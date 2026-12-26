# Rscript --vanilla verificacion/renovacion.R
# Comparación exploratoria elegida después de examinar las 15 combinaciones.
# La prueba registrada de T se refiere únicamente al 75 % de saturación.
source("verificacion/fgt/datos.R")
source("verificacion/fgt/metodos.R")
base <- "datos/fgt"
leer <- function(f) leer_csv(file.path(base, paste0(f, ".csv.gz")))
cerca <- function(x, y) stopifnot(length(x) == length(y), all(abs(x-y) < 1e-9))
paneles <- list(desarrollo = ajuste(leer("piloto"), leer("desarrollo"), catalogo_ajuste(base)),
                reserva = reserva(leer("reserva"), catalogo_reserva(base))$ordinaria)

# Cada fila original ya promedia dos realizaciones por política y entrevista.
# Se promedian las dos entrevistas en cada grado y los tres grados por bloque.
por_bloque <- function(x) {
  x <- subset(x, m_ppm == 100000 & s_pct %in% c(75, 80, 90))
  stopifnot(all(table(x$s_pct) == c(600, 600, 300)), all(x$q_ppm == 1000*x$s_pct),
            all(table(interaction(x$bloque, x$s_pct, drop = TRUE), x$grado) == 2L))
  b <- aggregate(cbind(delta, prioridad = DN-KN, carga_D = DN-D, carga_K = KN-K,
                       alcance_D = aDN-aD, alcance_K = aKN-aK) ~
                   bloque + cv_x100 + N + familia + mezcla_pct + s_pct, x, mean)
  b$T <- b$delta - b$prioridad
  cerca(b$T, b$carga_K-b$carga_D)
  stopifnot(nrow(b) == 250L, !anyDuplicated(b[c(estrato, "s_pct")]))
  b
}
b <- lapply(paneles, por_bloque)
stopifnot(!length(intersect(b$desarrollo$bloque, b$reserva$bloque)))

# En ambos paneles las redes del 80 % y del 90 % son diferentes. Solo se
# emparejan los estratos que tienen ambas saturaciones en el mismo panel.
emparejar <- function(d) {
  x <- subset(d, s_pct == 80, select = -s_pct)
  y <- subset(d, s_pct == 90, select = -s_pct)
  stopifnot(nrow(x) == 100L, nrow(y) == 50L, !length(intersect(x$bloque, y$bloque)))
  p <- merge(x, y, by = estrato, suffixes = c("80", "90"))
  stopifnot(nrow(p) == 50L, all(table(p$cv_x100, p$N) == 2L),
            all(table(clave(p[c("cv_x100", "N")]), p$mezcla_pct) == 1L))
  p$cambio <- p$T90 - p$T80
  p
}
pares <- lapply(b, emparejar)
ids <- lapply(pares, function(p) clave(p[estrato]))
stopifnot(length(intersect(ids$desarrollo, ids$reserva)) == 26L,
          length(union(ids$desarrollo, ids$reserva)) == 74L)

# Primero se calcula el cambio en cada estrato y luego su incertidumbre
# entre los cinco tamaños de cada nivel de CV, como en el protocolo de T.
intervalo <- function(d, columna, k) {
  p <- aggregate(d[columna], d[c("cv_x100", "N")], mean)
  stopifnot(nrow(p) == 25L, all(table(p$cv_x100) == 5L))
  v <- p[[columna]]
  cerca(mean(v), mean(d[[columna]]))
  r <- inferencia("T", mean(v), tapply(v, p$cv_x100, var)/125, 4, .05/k)
  r[c("efecto", "ee", "gl", "lim_inf", "lim_sup")]
}
ref <- subset(leer_csv(file.path(base, "contrastes.csv")), hipotesis == "T")
control <- intervalo(subset(b$reserva, s_pct == 75), "T", 3)
cerca(unlist(control), unlist(ref[names(control)]))

# Bonferroni para tres medias en cada uno de los dos paneles.
analizar <- function(f) do.call(rbind, lapply(names(pares), function(n) {
  data.frame(panel = n, f(pares[[n]]))
}))
resultados <- analizar(function(p) {
  do.call(rbind, lapply(c("T80", "T90", "cambio"), function(j) {
    data.frame(medida = j, intervalo(p, j, 6))
  }))
})
signos <- analizar(function(p) {
  data.frame(estratos = nrow(p), aumenta = sum(p$cambio > 0),
             cruza = sum(p$T80 < 0 & p$T90 > 0), inverso = sum(p$T80 > 0 & p$T90 < 0))
})
politicas <- analizar(function(p) {
  do.call(rbind, lapply(c("80", "90"), function(s) {
    x <- p[paste0(c("delta", "prioridad", "carga_D", "carga_K", "alcance_D", "alcance_K"), s)]
    names(x) <- sub("[89]0$", "", names(x))
    stopifnot(all(x$carga_D > 0 & x$carga_K > 0 & x$alcance_D > 0 & x$alcance_K > 0))
    data.frame(saturacion = s, as.list(colMeans(x)))
  }))
})
cerca(round(resultados$efecto, 3), c(-1.974, .970, 2.945, -1.924, 1.033, 2.958))
cerca(round(resultados$lim_inf, 3), c(-2.321, .687, 2.568, -2.299, .726, 2.412))
cerca(round(resultados$lim_sup, 3), c(-1.628, 1.253, 3.322, -1.549, 1.341, 3.504))
stopifnot(all(signos$aumenta == c(50, 48)), all(signos$cruza == c(37, 36)),
          all(signos$inverso == 0), all(politicas$delta > 0 & politicas$prioridad > 0))
cat("T al 75 % verificado. Contrastes exploratorios con cobertura conjunta nominal del 95 %.\n")
print(resultados, row.names = FALSE)
print(signos, row.names = FALSE)
cat("D menos K con selección habitual y con prioridad, y aumentos de carga y alcance.\n")
print(politicas, row.names = FALSE)
