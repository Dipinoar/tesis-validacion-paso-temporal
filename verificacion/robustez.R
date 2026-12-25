# Análisis exploratorios de la tesis. Ejecutar desde la raíz con R base.
# Los dos verificadores leen las tablas comprimidas y comprueban los resultados
# confirmatorios antes de reutilizar sus datos. No se generan archivos.
options(stringsAsFactors = FALSE)
source("verificacion/continua/comprobar.R", local = TRUE)
source("verificacion/estabilidad_gm/comprobar.R", local = TRUE)
v <- decisiones_continua
x <- redes_continua
z <- resultados_gm$decisiones_M
w <- resultados_gm$por_red_M
b <- resultados_gm$bloques_G
cerca <- function(a, ref) stopifnot(length(a) == length(ref), all(abs(a - ref) < 1e-8))

# Una media por red. Los intervalos se construyen entre redes, nunca entre
# las decisiones tomadas en la misma red. El ajuste es interno a cada familia.
stopifnot(nrow(x) == 2400L, nrow(v) == 19200L, all(table(v$grafo, v$s_pct) == 2L))
intervalo <- function(a, m = 1L) {
  n <- length(a)
  radio <- qt(1 - 0.025/m, n - 1L) * sd(a)/sqrt(n)
  data.frame(media = mean(a), inferior = mean(a) - radio, superior = mean(a) + radio)
}
perfiles <- function(campos, medidas, m) {
  grupos <- split(x, interaction(x[campos], drop = TRUE))
  tabla <- do.call(rbind, lapply(grupos, function(g) {
    do.call(rbind, lapply(medidas, function(j)
      data.frame(g[1L, campos, drop = FALSE], medida = j, redes = nrow(g), intervalo(g[[j]], m))))
  }))
  stopifnot(nrow(tabla) == m)
  tabla
}
seis <- perfiles(c("mezcla_pct", "grado"), c("M", "A"), 12)
treinta <- perfiles(c("mezcla_pct", "grado", "N"), "A", 30)
stopifnot(all(seis$redes == 400), all(treinta$redes == 80),
          sum(seis$inferior[seis$medida == "A"] > 0) == 6L,
          sum(seis$superior[seis$medida == "M"] < 0) == 1L,
          all(treinta$media > 0), sum(treinta$inferior > 0) == 28L)
cat("\nGrado y mezcla. Intervalos de Bonferroni para doce medias (95 % conjunto nominal).\n")
print(seis, row.names = FALSE)
cat("Perfiles cuyo intervalo incluye cero al separar también el tamaño (30 ahorros).\n")
print(subset(treinta, inferior <= 0), row.names = FALSE)

# Cada red recibe una combinación al 77,5 % y tres de otras saturaciones.
central <- v$s_pct == 77.5
por_red <- function(i) tapply(v$A[i], v$grafo[i], mean)
u <- por_red(central)
o <- por_red(!central)
stopifnot(identical(names(u), names(o)), length(u) == 2400L)
cerca((u + 3*o)/4, x$A[match(names(u), x$grafo)])
cerca(mean(u - o), 1.20529854166666)
cat("Ahorro por saturación e intervalos individuales del 95 %.\n")
print(rbind("77,5 %" = intervalo(u), "Otras" = intervalo(o), "Diferencia" = intervalo(u-o)))
cat(sprintf("Fracción del ahorro al 77,5 %%: %.1f %%\n", 100*sum(v$A[central])/sum(v$A)))

# Frecuencia de elección desfavorable y calibración por mezcla.
fallos <- function(pred) sum(pred > 0 & v$delta < 0 | pred <= 0 & v$delta > 0)
stopifnot(fallos(v$r) == 2076L, fallos(v$p) == 707L)
calibrar <- function(d) unname(coef(lm(delta ~ p, data = d))[2])
pendientes <- c(global = calibrar(v), sapply(split(v, v$mezcla_pct), calibrar))
cerca(round(pendientes, 3), c(.984, .490, 1.479))
cat("Elecciones de mayor carga sobre 19.200 (cuotas, red):", fallos(v$r), fallos(v$p), "\n")
cat("Pendientes de calibración con red (global, mezcla 10 %, mezcla 30 %):", pendientes, "\n")

# Sensibilidad del ahorro en las mismas redes. Se conserva el esquema de
# ponderación de M. Para el ahorro no se fijó un margen de equivalencia.
claves <- c("grafo", "m_ppm", "s_pct", "q_ppm", "l")
id <- function(d) do.call(paste, c(d[claves], list(sep = "-")))
stopifnot(nrow(z) == 16800L, nrow(w) == 2100L, !anyDuplicated(id(v)), !anyDuplicated(id(z)))
v0 <- v[match(id(z), id(v)), ]
cerca(z$p, v0$p)
cerca(z$r, v0$r)
cerca(z$delta_original, v0$delta)
z$original_A <- v0$A
z$fina_A <- z$delta_fina * ((z$p > 0) - (z$r > 0))
z$cambio_A <- z$fina_A - z$original_A
estrato <- c("cv_x100", "familia", "mezcla_pct", "N", "grado")
# Ocho decisiones por red, una o dos redes por rotación, cuatro rotaciones
# por estrato. El promedio dentro de rotación equivale a promediar sus redes.
stopifnot(all(table(z$grafo) == 8L))
rot <- aggregate(z[c("original_A", "fina_A", "cambio_A")], z[c(estrato, "grupo")], mean)
grupos <- split(rot$cambio_A, interaction(rot[estrato], drop = TRUE))
stopifnot(length(grupos) == 300L, all(lengths(grupos) == 4L))
aporte <- vapply(grupos, var, numeric(1))/(4 * 300^2)
gl <- min(100, sum(aporte)^2 / sum(aporte^2/3))
limites <- mean(rot$cambio_A) + c(-1, 1)*qt(.975, gl)*sqrt(sum(aporte))
cerca(limites, c(-.0247867043557434, .00593330157796587))
cat("Ahorro original, fino, cambio e intervalo descriptivo del 95 % para el cambio:\n")
print(c(colMeans(rot[c("original_A", "fina_A", "cambio_A")]), inferior = limites[1], superior = limites[2]))

# Frecuencias por decisión. Entre mallas se comparan medias de dos realizaciones.
# Dentro de cada malla se compara el signo en la primera y segunda realización.
# Los empates se conservan en el denominador y no cuentan como inversiones.
detalle <- function(d, referencia) {
  d <- d[startsWith(d$grafo, "C"), ]
  d <- d[order(d$grafo, d$m_ppm, d$l, d$d, d$brazo), ]
  i <- seq(1L, nrow(d), 4L)
  stopifnot(nrow(d) == 67200L, all(id(d) == rep(id(z), each = 4)),
            all(d$d == c(0,0,1,1)), all(d$brazo == c("D","K","D","K")))
  y <- d$Y*d$N/1000
  cerca(y, round(y))
  y <- round(y)
  pares <- cbind(y[i]-y[i+1L], y[i+2L]-y[i+3L])
  cerca(rowMeans(pares)*1000/z$N, referencia)
  pares
}
orig <- detalle(datos_originales, z$delta_original)
fina <- detalle(datos_finos, z$delta_fina)
inv <- rowSums(orig)*rowSums(fina) < 0
cercanas <- abs(z$p) < 1
stopifnot(sum(inv) == 846L, sum(cercanas) == 752L, sum(inv & cercanas) == 291L,
          sum(inv & abs(z$p) >= 10) == 1L, nrow(b) == 500L,
          all(b$original > 0 & b$fina > 0))
pesos <- w$peso[match(z$grafo, w$grafo)]/8
cerca(weighted.mean(inv, pesos), .049895833333333)
cat("Inversiones de la carga observada por distancia al empate. Recuentos sin ponderar.\n")
print(aggregate(list(decisiones = rep(1L,nrow(z)), entre_mallas = inv,
                     dentro_original = orig[,1]*orig[,2] < 0, dentro_fina = fina[,1]*fina[,2] < 0),
                list(margen = cut(abs(z$p), c(0,1,2,5,10,Inf), right = FALSE)), sum), row.names = FALSE)
cat("Cambio medio de G por mezcla:", tapply(b$cambio, b$mezcla_pct, mean), "\n")
