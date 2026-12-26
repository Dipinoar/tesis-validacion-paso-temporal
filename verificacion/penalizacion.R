# Sensibilidad posterior a retirar la penalización de los nueve coeficientes de red.
# Se conserva el catálogo de desarrollo y se evalúa cada modelo en su propia reserva.
source("verificacion/fgt/datos.R")
continua <- new.env()
source("verificacion/continua/metodos.R", local = continua)
base <- "datos/fgt"
datos <- function(f) leer_csv(file.path(base, f))
a <- ajuste(datos("piloto.csv.gz"), datos("desarrollo.csv.gz"), catalogo_ajuste(base))
f <- reserva(datos("reserva.csv.gz"), catalogo_reserva(base))$ordinaria
v <- continua$emparejar(leer_csv("datos/continua/continua.csv.gz"), leer_csv("datos/continua/diseno.csv.gz"))

por_celda <- datos("coeficientes.csv")
b <- continua$leer_reglas("datos/continua/coeficientes.csv")
# Se obtiene cada columna de la matriz de diseño aplicando la función de
# predicción registrada con un solo coeficiente igual a uno y los demás a cero.
matriz_continua <- function(d) {
  X <- vapply(seq_len(nrow(b)), function(j) {
    unidad <- b
    unidad$continua <- as.numeric(seq_len(nrow(b)) == j)
    continua$predicciones(d, unidad)$p
  }, numeric(nrow(d)))
  colnames(X) <- b$termino
  X
}

comparar <- function(X, Z, registro) {
  stopifnot(setequal(colnames(X), names(registro)), setequal(colnames(Z), names(registro)))
  Z <- Z[, colnames(X)]
  S <- crossprod(X, a$peso*X)
  t <- crossprod(X, a$peso*a$delta)
  b0 <- drop(solve(S, t))
  b1 <- drop(solve(S + diag(c(rep(0, ncol(X)-9), rep(1, 9))), t))
  stopifnot(max(abs(b1 - registro[colnames(X)])) < 1e-9)
  cambios <- function(M) sum((M %*% b0 > 0) != (M %*% b1 > 0))
  data.frame(max_pct = 100*max(abs((b1-b0)/b0)), desarrollo = nrow(X),
             cambios_desarrollo = cambios(X), evaluacion = nrow(Z), cambios_evaluacion = cambios(Z))
}
resultado <- rbind(
  celdas = comparar(matriz_F(a), matriz_F(f), setNames(por_celda$valor, por_celda$termino)),
  continua = comparar(matriz_continua(a), matriz_continua(v), setNames(b$continua, b$termino))
)
stopifnot(all(round(resultado$max_pct, 2) == .42), all(resultado$cambios_desarrollo == 0),
          all(resultado$cambios_evaluacion == c(0, 1)))
print(resultado)
