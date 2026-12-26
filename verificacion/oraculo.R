# Rscript --vanilla verificacion/oraculo.R
# Análisis posterior de la elección entre D y K. Se conservan los dos diseños,
# las reglas fijadas en desarrollo y los pesos de las evaluaciones originales.
source("verificacion/fgt/datos.R")
source("verificacion/fgt/metodos.R")
source("verificacion/continua/comprobar.R", local = TRUE)
cerca <- function(x, y) stopifnot(length(x) == length(y), all(abs(x-y) < 1e-9))

# En F se excluyen los bloques adicionales de G. En A se usan las 16 cuotas nuevas.
datos_F <- leer_csv("datos/fgt/reserva.csv.gz")
F <- reserva(datos_F, catalogo_reserva("datos/fgt"))$ordinaria
b <- leer_csv("datos/fgt/coeficientes.csv")
t <- leer_csv("datos/fgt/tabla.csv")
reglas <- list(version = "fgt-reglas-1", beta = setNames(b$valor, b$termino),
               tabla = setNames(t$delta_entrenamiento, t$celda))
pred <- decidir(F, reglas)
F$cuotas <- pred$tabla_K
F$muestra <- pred$usa_K
A <- transform(decisiones_continua, peso = 1, cuotas = K_cuotas, muestra = K_continua)
stopifnot(nrow(F) == 7200L, all(table(F$grafo) == 6L),
          nrow(A) == 19200L, all(table(A$grafo) == 8L))

# Los intervalos individuales del 95 % son descriptivos. En F se conservan
# los pesos de las observaciones dentro de cada perfil de CV y tamaño.
intervalo <- function(x, v, panel) {
  if (panel == "F") {
    p <- tapply(v*x$peso, x$grupo, sum)/tapply(x$peso, x$grupo, sum)
    stopifnot(length(p) == 25L, all(tapply(x$peso, x$grupo, sum) == 360))
    z <- inferencia("F", mean(p), tapply(p, perfiles$cv_x100, var)/125, 4, .05)
    media <- z$efecto
    ee <- z$ee
    gl <- z$gl
  } else {
    p <- tapply(v, x$grafo, mean)
    stopifnot(length(p) == 2400L)
    media <- mean(p)
    ee <- sd(p)/sqrt(length(p))
    gl <- length(p)-1
  }
  cerca(media, weighted.mean(v, x$peso))
  cerca(media, mean(tapply(v, interaction(x$m_ppm, x$s_pct), mean)))
  r <- qt(.975, gl)*ee
  data.frame(media, ee, gl, inferior = media-r, superior = media+r)
}

comparar <- function(x, a, panel) {
  # Las cargas se recuperan como conteos para distinguir empates de redondeos.
  id <- function(d) clave(d[c("grafo", "m_ppm", "s_pct", "l")])
  llave <- id(x)
  stopifnot(!anyDuplicated(llave), nrow(a) == 4*nrow(x))
  conteos <- function(brazo, d) {
    z <- a[a$brazo == brazo & a$d == d, ]
    k <- id(z)
    stopifnot(!anyDuplicated(k), setequal(llave, k))
    z <- z[match(llave, k), ]
    cerca(z$N, x$N)
    u <- z$Y*z$N/1000
    cerca(round(u), u)
    round(u)
  }
  D0 <- conteos("D", 0)
  D1 <- conteos("D", 1)
  K0 <- conteos("K", 0)
  K1 <- conteos("K", 1)
  escala <- 1000/x$N
  cerca((D0+D1)*escala/2, x$D)
  cerca((K0+K1)*escala/2, x$K)
  # Elegir con una realización y evaluar con la otra. En empate se protege por grado.
  k0 <- D0 > K0
  k1 <- D1 > K1
  cruzada <- (ifelse(k0, K1, D1) + ifelse(k1, K0, D0))*escala/2
  oraculo <- pmin(x$D, x$K)
  cerca(cruzada-oraculo, ifelse(k0 == k1, 0, pmax(abs(D0-K0), abs(D1-K1))*escala/2))
  cuotas <- ifelse(x$cuotas, x$K, x$D)
  muestra <- ifelse(x$muestra, x$K, x$D)
  # La mejor política fija se identifica por el promedio del panel completo.
  stopifnot(weighted.mean(x$D, x$peso) < weighted.mean(x$K, x$peso))
  ahorro <- list(cuotas_vs_fija = x$D-cuotas, muestra_vs_cuotas = cuotas-muestra,
                 oraculo_vs_muestra = muestra-oraculo, oraculo_vs_fija = x$D-oraculo,
                 cruzada_vs_cuotas = cuotas-cruzada, cruzada_vs_muestra = muestra-cruzada)
  medidas <- do.call(rbind, lapply(ahorro, function(v) intervalo(x, v, panel)))
  margen <- medidas["oraculo_vs_fija", "media"]
  cerca(sum(medidas$media[1:3]), margen)
  cat("\nPanel", panel, "· ahorro en cruces por mil e intervalos exploratorios del 95 %\n")
  print(medidas)
  cat("Porcentaje del margen atribuible a cuotas, muestra y resto\n")
  print(100*medidas$media[1:3]/margen)
  discordancias <- aggregate(list(decisiones = rep(1L, nrow(x)), distintas = k0 != k1),
                             list(saturacion = x$s_pct), sum)
  print(discordancias, row.names = FALSE)
  stopifnot(sum(discordancias$distintas) == if (panel == "F") 586L else 1417L)
  if (panel == "A") {
    central <- subset(discordancias, saturacion == 77.5)
    stopifnot(central$decisiones == 4800L, central$distintas == 910L)
  }
  medidas
}

f <- comparar(F, subset(datos_F, startsWith(bloque, "R") & brazo %in% c("D", "K")), "F")
a <- comparar(A, datos_continua, "A")
ref_F <- subset(leer_csv("datos/fgt/contrastes.csv"), hipotesis == "F")
ref_A <- subset(resultados_continua$contrastes, contraste == "A")
cerca(unlist(f["muestra_vs_cuotas", c("media", "ee", "gl")]), unlist(ref_F[c("efecto", "ee", "gl")]))
cerca(unlist(a["muestra_vs_cuotas", c("media", "ee", "gl")]), unlist(ref_A[c("media", "ee", "gl")]))
cerca(round(f$media[1:5], 3), c(5.747, .320, .045, 6.112, .250))
cerca(round(a$media[1:5], 3), c(3.402, .347, .047, 3.796, .259))
cerca(round(a["oraculo_vs_muestra", "superior"], 3), .053)
cerca(round(unlist(a["cruzada_vs_muestra", c("inferior", "superior")]), 3), c(-.098, -.077))
