# Rscript --vanilla verificacion/descriptivos.R
# Los objetos dinamica, propiedades y vecinos contienen los datos para las figuras y el cuadro.
leer <- function(archivo) read.csv(file.path("datos/descriptivos", archivo), fileEncoding = "UTF-8")
nominacion <- function(archivo) read.csv(file.path("datos/nominacion/tablas", archivo))

# Figura 4.1. Los cortes de medición y las 30 asignaciones siguen calendarios distintos.
a <- subset(nominacion("matriz_temporal_campanas.csv"),
            campana == "R4" & cobertura_pct == 7.5 & brazo %in% c("0", "P", "D", "K"))
r <- subset(nominacion("trayectorias_r4.csv"), m_ppm == 100000 & q_ppm == 75000)
y <- subset(nominacion("catalogo.csv"), m_ppm == 100000 & q_ppm == 75000)
sin <- leer("sin_proteccion.csv")
stopifnot(nrow(y) == 1, nrow(a) == 84, all(r$grafos == 960), all(r$bloques_pareados == 3840),
          all(r$tiempo == 10*(0:20)), identical(sin$tiempo, r$tiempo), nrow(r) == 21)
r$C_sin <- sin$carga_por_mil
series <- list("0" = "C_sin", P = "C_P", D = "C_D", K = "C_K")
dinamica <- do.call(rbind, lapply(names(series), function(p) {
  z <- a[a$brazo == p, ]
  z <- z[order(z$hito), ]
  carga <- r[[series[[p]]]]
  stopifnot(nrow(z) == 21, all(z$hito*10 == r$tiempo), z$activos_pct[1] == 1,
            all(z$activos_pct >= 0 & z$activos_pct <= 100),
            carga[1] == 0, all(diff(carga) >= 0), abs(carga[21] - y[[series[[p]]]]) < 1e-9)
  data.frame(politica = p, tiempo = r$tiempo, activos_pct = z$activos_pct, carga_por_mil = carga)
}))
posterior <- with(sin, 100*(1 - carga_por_mil[tiempo == 50]/carga_por_mil[tiempo == 200]))
stopifnot(round(posterior, 2) == 79.41)
print(subset(dinamica, tiempo %in% c(50, 200)), row.names = FALSE)
cat("Porcentaje de cruces posteriores al instante 50 sin protección", round(posterior, 2), "\n")

# Tabla 4.14. Cada fila de la entrada representa un grafo de 125.000 nodos.
g <- leer("redes.csv.gz")
orden <- c("Exploración", "Saturación", "Nombres repetidos", "Cuota fija",
           "Cuotas conocidas", "Cuotas nuevas", "Corrección")
g$panel <- factor(g$panel, levels = orden)
stopifnot(nrow(g) == 1016, !anyDuplicated(g$grafo), !anyNA(g),
          all(table(g$panel) == c(384, 192, 192, 32, 48, 96, 72)),
          all(g$reciprocidad >= 0 & g$reciprocidad <= 1), all(g$mu > 0 & g$mu < 1))
g$reciprocidad_pct <- 100*g$reciprocidad
propiedades <- aggregate(cbind(grado, CV, max_total, mu, r_C, reciprocidad_pct) ~ panel, g, mean)
propiedades$grafos <- as.integer(table(g$panel))
mezclas <- aggregate(r_C ~ mu, subset(g, panel == "Corrección"), mean)
stopifnot(all(round(propiedades$CV, 3) == c(.458, .559, .559, .617, .619, .619, .619)),
          all(mezclas$mu == c(.15, .20, .25)), all(round(mezclas$r_C, 3) == c(.837, .783, .729)))
print(propiedades, row.names = FALSE, digits = 5)
print(mezclas, row.names = FALSE, digits = 5)

# Figura 4.15. Recuperar el número de personas, la suma de vecinos y la suma de cuadrados
# de cada muestra antes de calcular las curvas, con el mismo peso por muestra.
h <- leer("entrevistas.csv.gz")
x <- subset(read.csv("datos/ampliacion_cv/reserva.csv.gz"), objetivo == .56)
stopifnot(nrow(h) == 160, !anyDuplicated(h$grafo), setequal(h$grafo, x$grafo),
          setequal(g$grafo[g$panel == "Cuota fija"], x$grafo[x$N == 125000]),
          nrow(x) == 320, all(table(x$grafo, x$muestra) == 1),
          all(table(x$familia, x$N) == 32), all(x$muestra %in% 0:1))
j <- match(x$grafo, h$grafo)
histogramas <- strsplit(ifelse(x$muestra == 0, h$hist0[j], h$hist1[j]), ",", fixed = TRUE)
k <- seq_len(max(lengths(histogramas))) - 1
colas <- vapply(seq_len(nrow(x)), function(i) {
  conteos <- as.numeric(histogramas[[i]])
  stopifnot(all(conteos >= 0), all(conteos == floor(conteos)))
  conteos <- c(conteos, numeric(length(k) - length(conteos)))
  stopifnot(sum(conteos) == x$M[i], sum(k*conteos) == x$S[i], sum(k^2*conteos) == x$Q[i])
  100*rev(cumsum(rev(conteos)))/x$M[i]
}, numeric(length(k)))
vecinos <- data.frame(k, gamma_poisson = rowMeans(colas[, x$familia == "gamma"]),
                      lognormal_poisson = rowMeans(colas[, x$familia == "lognormal"]))
stopifnot(max(abs(colSums(colas[-1, ])/100 - x$grado)) < 1e-9,
          all(round(vecinos$gamma_poisson[k %in% c(50, 100)], 2) == c(10.38, .16)),
          all(round(vecinos$lognormal_poisson[k %in% c(50, 100)], 2) == c(8.14, .32)))
print(subset(vecinos, k %in% c(25, 50, 75, 100, 150)), row.names = FALSE)
