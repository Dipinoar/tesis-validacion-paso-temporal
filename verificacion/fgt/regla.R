# Ejecutar desde la raíz del repositorio. Para predecir solo hacen falta los
# coeficientes publicados y las transformaciones de matriz_F en datos.R.
source("verificacion/fgt/datos.R")

predecir_F <- function(cv0, media0, entrevistas_pct, proteccion_pct) {
  args <- list(cv0, media0, entrevistas_pct, proteccion_pct)
  n <- max(lengths(args))
  exigir(n > 0 && all(lengths(args) %in% c(1, n)) &&
           all(vapply(args, is.numeric, logical(1))) && all(is.finite(unlist(args))),
         "Se requieren números finitos, escalares o vectores de la misma longitud.")
  exigir(all(cv0 >= 0) && all(media0 > 0) && all(entrevistas_pct > 0),
         "El CV debe ser no negativo y la media y las entrevistas deben ser positivas.")
  m <- entrevistas_pct * 10000
  s <- 100 * proteccion_pct / entrevistas_pct
  exigir(all(abs(m - round(m)) < 1e-8) && all(abs(s - round(s)) < 1e-8),
         "Las cuotas quedan fuera de las 15 combinaciones estudiadas.")
  a <- data.frame(cv0, media0, m_ppm = round(m), s_pct = round(s))
  b <- leer_csv("datos/fgt/coeficientes.csv")
  celdas <- sub("^celda", "", b$termino[b$penalizacion == 0])
  a$celda <- factor(sprintf("%.0f_%.0f", a$m_ppm, a$s_pct), levels = celdas)
  exigir(!anyNA(a$celda), "Las cuotas quedan fuera de las 15 combinaciones estudiadas.")
  X <- matriz_F(a)
  exigir(identical(colnames(X), b$termino) && ncol(X) == 24 && all(is.finite(b$valor)),
         "Coeficientes incompatibles con la regla F.")
  delta <- drop(X %*% b$valor)
  exigir(all(is.finite(delta)), "Predicción no finita.")
  data.frame(delta = delta, decision = ifelse(delta > 0, "K", "D"), row.names = NULL)
}
