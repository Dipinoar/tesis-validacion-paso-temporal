# Rscript --vanilla verificacion/ampliacion_cv.R
# Recalcula las reglas y los contrastes de la ampliación con R base.
leer <- function(nombre) read.csv(file.path("datos/ampliacion_cv", nombre))
muestras <- function(nombre, grafos, filas) {
  x <- leer(paste0(nombre, ".csv.gz"))
  stopifnot(nrow(x) == filas, length(unique(x$grafo)) == grafos, !anyNA(x),
            !anyDuplicated(x[c("grafo", "muestra", "cobertura")]),
            all(x$muestra %in% 0:1), all(x$M*10 == x$N),
            all(x$cruces_D_d0 >= 0 & x$cruces_D_d0 <= x$cruces_D),
            all(x$cruces_K_d0 >= 0 & x$cruces_K_d0 <= x$cruces_K))
  cv <- ifelse(x$S > 0, sqrt(as.numeric(x$M)*x$Q - as.numeric(x$S)^2)/x$S, 0)
  stopifnot(max(abs(cv - x$cv), abs(x$S/x$M - x$grado),
                abs(500*x$cruces_D/x$N - x$D), abs(500*x$cruces_K/x$N - x$K),
                abs(x$D - x$K - x$dif)) < 1e-9)
  x
}

des <- muestras("exploracion", 1760, 3920)
a <- subset(des, cobertura == 7.5)
stopifnot(nrow(a) == 3520, all(table(a$grafo) == 2), all(table(a$estrato, a$g) == 2))
# Validación cruzada por grafo. Las dos muestras de una red viajan juntas.
umbral <- function(x, rejilla) {
  carga <- vapply(rejilla, function(c) mean(ifelse(x$cv <= c, x$dif, 0)), numeric(1))
  rejilla[which.min(carga)]
}
pliegues <- lapply(0:7, function(i) {
  train <- subset(a, g != i)
  test <- subset(a, g == i)
  stopifnot(!any(test$grafo %in% train$grafo))
  local <- subset(train, cv <= .605)
  k <- cbind(simple = test$cv > umbral(train, (50:70)/100),
             fino = test$cv > umbral(train, (500:700)/1000),
             media = predict(lm(dif ~ cv + grado, local), test) > 0,
             nombres = predict(lm(dif ~ cv + grado + repeticion, local), test) > 0)
  test$D - k*test$dif
})
carga <- colMeans(do.call(rbind, pliegues))
stopifnot(names(which.min(carga)) == "media")
b <- unname(round(coef(lm(dif ~ cv + grado, a, subset = cv <= .605)), 6))
stopifnot(all(b == c(-126.917635, 119.228557, 2.141108)))
regla <- function(x) x$S > 0 & b[2]*x$cv + b[3]*x$grado > -b[1]
# Diagnóstico descriptivo al trasladar esta regla a otras coberturas.
panel <- subset(des, extra == 1)
stopifnot(length(unique(panel$grafo)) == 100, all(table(panel$grafo, panel$cobertura) == 2))
panel$R <- ifelse(regla(panel), panel$K, panel$D)
medias <- aggregate(cbind(D, K, R) ~ cobertura, panel, mean)
exceso <- with(medias, R - pmin(D, K))
stopifnot(all(medias$cobertura == c(7, 7.5, 8)),
          max(abs(exceso - c(5.828675, .013858333333, 1.65202))) < 1e-9)

x <- muestras("reserva", 1440, 2880)
stopifnot(!any(x$grafo %in% des$grafo), all(x$cobertura == 7.5), all(table(x$grafo) == 2))
r <- regla(x)
simple <- x$S > 0 & x$cv > .56
x$DR <- r*x$dif
x$KR <- (r-1)*x$dif
x$DC <- simple*x$dif
x$KC <- (simple-1)*x$dif
x$CR <- x$DR - x$DC
g <- aggregate(cbind(DR, KR, DC, KC, CR, dif) ~ grafo + estrato, x, mean)
stopifnot(nrow(g) == 1440, length(unique(g$estrato)) == 180, all(table(g$estrato) == 8))
contraste <- function(nombre) {
  z <- split(g[[nombre]], g$estrato)
  v <- vapply(z, var, numeric(1))/(8*180^2)
  ee <- sqrt(sum(v))
  gl <- sum(v)^2/sum(v^2/7)
  media <- mean(vapply(z, mean, numeric(1)))
  margen <- qt(.975, gl)*ee
  data.frame(contraste = nombre, media, ee, gl, LI = media-margen, LS = media+margen)
}
res <- do.call(rbind, lapply(c("DR", "KR", "DC", "KC", "CR", "dif"), contraste))
p1 <- all(res$LI[1:2] > 0)
p2 <- p1 && all(res$LI[3:4] > 0)
res$confirmatorio <- c(TRUE, TRUE, p1, p1, p2, FALSE)
stopifnot(isTRUE(all.equal(res, leer("contrastes.csv"), tolerance = 1e-9)))
# Para cada muestra, recuperar ambos signos a partir de los conteos enteros.
d0 <- x$cruces_D_d0 - x$cruces_K_d0
d1 <- x$cruces_D - x$cruces_K - d0
perdida <- ifelse(r, -x$dif, x$dif)
stopifnot(sum(sign(d0)*sign(d1) < 0) == 563, sum(perdida > 0) == 360,
          sum(perdida > 1) == 171)
print(res, row.names = FALSE)
cat("Ampliación verificada. Coeficientes de la regla a cuota fija", sprintf("%.6f", b), "\n")
