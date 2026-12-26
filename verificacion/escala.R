# Reanálisis exploratorio. Los dos estudios se verifican por separado.
source("verificacion/continua/comprobar.R", local = TRUE)
source("verificacion/mu/comprobar.R", local = TRUE)
v <- decisiones_continua
d <- decisiones_mu
cerca <- function(x, ref) stopifnot(length(x) == length(ref), all(abs(x - ref) < 1e-8))
unir <- function(xs) do.call(rbind, unname(xs))
intervalo <- function(x, k) {
  n <- length(x)
  radio <- qt(1 - .025/k, n - 1) * sd(x)/sqrt(n)
  if (radio == 0) radio <- NA_real_
  data.frame(redes = n, media = mean(x), inferior = mean(x)-radio, superior = mean(x)+radio)
}

# En el primer estudio, el factor se propuso después de inspeccionar los datos.
# Se emparejan perfiles, no las realizaciones de redes de distintas mezclas.
medias <- aggregate(delta ~ cv_x100 + familia + N + grado + m_ppm + s_pct + mezcla_pct, v, mean)
pares <- reshape(medias, direction = "wide", timevar = "mezcla_pct",
                 idvar = setdiff(names(medias), c("delta", "mezcla_pct")))
stopifnot(nrow(pares) == 2400, !anyNA(pares))
k <- v$mezcla_pct/20
diagnostico <- c(pendiente = unname(coef(lm(delta.30 ~ 0 + delta.10, pares))),
                 correlacion = cor(pares$delta.10, pares$delta.30),
                 EAM = mean(abs(v$delta - v$p)), EAM_corregido = mean(abs(v$delta - k*v$p)),
                 ECM_cuotas = mean((v$delta - v$r)^2), ECM_red = mean((v$delta - v$p)^2))
cerca(round(diagnostico, 3), c(2.918, .992, 5.641, 1.687, 71.189, 47.448))
v$M_corregido <- abs(v$delta - k*v$r) - abs(v$delta - k*v$p)
grupos <- aggregate(cbind(M, M_corregido) ~ grado + mezcla_pct, v, mean)
stopifnot(all(grupos$M_corregido > 0), all(sign(v$p) == sign(k*v$p)))
cat("\nDiagnóstico en las mezclas del 10 % y 30 %.\n")
print(diagnostico)
print(grupos, row.names = FALSE)

# Volver a aplicar las dos ecuaciones originales en las 1.800 redes nuevas.
pred <- local({
  source("verificacion/continua/metodos.R", local = TRUE)
  predicciones(d, leer_reglas("datos/continua/coeficientes.csv"))
})
cerca(pred$p, d$p)
stopifnot(all(pred$K_continua == d$elige_K), all(pred$K_continua == (d$p_estimada > 0)),
          all(table(d$grafo, d$s_pct) == 2L), !any(v$grafo %in% d$grafo))
d$r <- pred$r
d$cambio <- pred$K_continua != pred$K_cuotas
d$Y_cuotas <- ifelse(pred$K_cuotas, d$K, d$D)
d$A <- d$Y_cuotas - ifelse(d$elige_K, d$K, d$D)
cerca(d$A, d$delta * (d$elige_K - pred$K_cuotas))

# En cada red hay dos decisiones al 77,5 % y seis en las otras saturaciones.
red <- aggregate(cbind(A,Y_cuotas) ~ grafo + mezcla_pct, d, mean)
central <- aggregate(A ~ grafo, subset(d, s_pct == 77.5), mean)
red$central <- central$A[match(red$grafo, central$grafo)]
red$resto <- (4*red$A - red$central)/3
red$contraste <- red$central - red$resto
stopifnot(nrow(red) == 1800, all(table(red$mezcla_pct) == 600), !anyNA(red))
paneles <- c(split(red, red$mezcla_pct), list(conjunto = red))
transferencia <- unir(lapply(names(paneles), function(h) {
  x <- paneles[[h]]
  unir(lapply(c("A","central","resto","contraste"), function(j)
    data.frame(mezcla = h, medida = j, intervalo(x[[j]], 16),
               aporte_pct = 25*sum(x$central)/sum(x$A),
               carga_pct = 100*sum(x$A)/sum(x$Y_cuotas))))
}))
total <- subset(transferencia, mezcla == "conjunto")
cerca(round(total$media, 3), c(.340, 1.221, .047, 1.174))
cerca(round(total$aporte_pct[1], 1), 89.7)
cat("\nAhorro por mezcla y saturación. Bonferroni para 16 comparaciones.\n")
print(transferencia, row.names = FALSE, digits = 5)

# Las cuotas se ordenan por la distancia al empate predicha sin conocer los grados.
por_celda <- function(x, panel, n) {
  a <- aggregate(cbind(A,r,cambio) ~ grafo + m_ppm + s_pct, x, mean)
  celdas <- unir(lapply(split(a, interaction(a$m_ppm, a$s_pct)), function(g) {
    stopifnot(nrow(g) == n, diff(range(g$r)) < 1e-9)
    data.frame(panel, m_pct = g$m_ppm[1]/1e4, s_pct = g$s_pct[1], r = g$r[1],
               intervalo(g$A, 32), cambios_pct = 100*mean(g$cambio))
  }))
  cerca(mean(celdas$media), mean(x$A))
  celdas[order(abs(celdas$r)), ]
}
original <- por_celda(v, "cuotas", 600)
nuevas <- por_celda(d, "mezcla", 450)
cerca(original$r, nuevas$r)
stopifnot(nrow(nuevas) == 16, all(original$m_pct == nuevas$m_pct),
          all(original$s_pct == nuevas$s_pct), all(nuevas$s_pct[1:4] == 77.5),
          nuevas$m_pct[1] == 8, identical(which(original$inferior > 1 & nuevas$inferior > 1), 1L))
cerca(round(c(original$media[1], nuevas$media[1]), 3), c(2.070, 2.003))
cat("\nAhorro por celda. Bonferroni para 32 comparaciones. Sin límites si la varianza es nula.\n")
print(rbind(original, nuevas), row.names = FALSE, digits = 5)

# Sensibilidad marginal. En el centro se acota el aumento y en los extremos la reducción.
perfiles <- unir(lapply(c("N","grado","familia","cv_x100"), function(j) {
  partes <- split(redes_mu, interaction(redes_mu$mezcla_pct, redes_mu[[j]]))
  unir(lapply(partes, function(x) {
    h <- x$mezcla_pct[1]
    cambio <- if (h == 20) -x$ganancia_estimada else x$ganancia_estimada
    data.frame(mezcla = h, variable = j, nivel = as.character(x[[j]][1]), intervalo(cambio, 45))
  }))
}))
stopifnot(nrow(perfiles) == 45, all(perfiles$inferior[perfiles$mezcla != 20] > 0),
          all(perfiles$superior[perfiles$mezcla == 20] < .10))
cat("\nSensibilidad de la corrección estimada. Bonferroni para 45 comparaciones.\n")
print(perfiles, row.names = FALSE, digits = 5)
