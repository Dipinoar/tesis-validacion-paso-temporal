# Ejecutar desde la raíz con Rscript --vanilla verificacion/continua/comprobar.R
# Las funciones de cada protocolo se cargan en su propio entorno.
datos_continua <- read.csv("datos/continua/continua.csv.gz", check.names = FALSE)
resultados_continua <- local({
  source("verificacion/continua/metodos.R", local = TRUE)
  b <- leer_reglas("datos/continua/coeficientes.csv")

  # Reajuste de control. Solo se utilizan las 7.200 decisiones ordinarias previas.
  a <- local({
    source("verificacion/fgt/datos.R", local = TRUE)
    ajuste(leer_csv("datos/fgt/piloto.csv.gz"), leer_csv("datos/fgt/desarrollo.csv.gz"),
           catalogo_ajuste("datos/fgt"))
  })
  stopifnot(nrow(a) == 7200, length(unique(a$grafo)) == 1200,
            !any(a$grafo %in% datos_continua$grafo))
  X <- with(a, {
    u <- (m_ppm/1e6 - .075)/.025
    v <- (s_pct/100 - .75)/.15
    x <- (cv0 - .56)/.10
    z <- (media0 - 28)/10
    cbind(constante = 1, u, v, u2 = u^2, v2 = v^2, uv = u*v, x, z, x2 = x^2, z2 = z^2,
          xz = x*z, xu = x*u, xv = x*v, zu = z*u, zv = z*v)
  })
  reajustar <- function(n) {
    Z <- X[,seq_len(n)]
    penalizacion <- diag(as.numeric(seq_len(n) > 6), nrow = n)
    drop(solve(crossprod(Z, a$peso*Z) + penalizacion, crossprod(Z, a$peso*a$delta)))
  }
  stopifnot(identical(colnames(X), b$termino),
            max(abs(b$continua - reajustar(15))) < 1e-9,
            max(abs(b$solo_cuotas - c(reajustar(6), rep(0,9)))) < 1e-9)

  # La evaluación utiliza los coeficientes registrados y los pares completos.
  res <- analizar(datos_continua, leer("datos/continua/diseno.csv.gz"), b)
  ref <- leer("datos/continua/contrastes.csv")
  stopifnot(identical(names(res$contrastes), names(ref)),
            isTRUE(all.equal(res$contrastes, ref, tolerance = 1e-10, check.attributes = FALSE)),
            res$resumen$exito_conjunto, res$resumen$cambios == 1785)
  print(res$contrastes, row.names = FALSE)
  cat("Verificados los dos ajustes y las 19.200 decisiones en 2.400 redes.\n")
  ejemplo <- data.frame(cv0 = .56, media0 = c(20,37), m_ppm = 80000, s_pct = 77.5)
  print(cbind(ejemplo, predicciones(ejemplo, b)), row.names = FALSE)
  res
})
decisiones_continua <- resultados_continua$decisiones
redes_continua <- resultados_continua$por_grafo
