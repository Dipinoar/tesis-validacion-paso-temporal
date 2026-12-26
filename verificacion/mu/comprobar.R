# Ejecutar desde la raíz con Rscript --vanilla verificacion/mu/comprobar.R
datos_mu <- read.csv("datos/mu/mu.csv.gz", check.names = FALSE)
resultados_mu <- local({
  source("verificacion/mu/metodos.R", local = TRUE)
  archivos <- c("datos/mu/diseno.csv.gz", "datos/mu/mu.csv.gz")
  huellas <- c("0ee685537a7882b8e7e08d03a2a2a2e157d356240e9654a35ed7a16a3a29e3a8",
               "0c41bc384e7b52e4363129bcb70a932b1e5321449c5fa5c2cd2a6d305996d023")
  stopifnot(identical(unname(tools::sha256sum(archivos)), huellas))
  b <- leer_reglas("datos/continua/coeficientes.csv")
  res <- analizar(datos_mu, leer("datos/mu/diseno.csv.gz"), b)
  ref <- leer("datos/mu/contrastes.csv")
  # Comparar también los valores p en escala relativa por su orden de magnitud.
  stopifnot(identical(names(res$contrastes), names(ref)),
            isTRUE(all.equal(res$contrastes, ref, tolerance = 1e-10, check.attributes = FALSE)),
            all(abs(res$contrastes$p_unilateral / ref$p_unilateral - 1) < 1e-9),
            res$resumen$exito_conjunto, res$resumen$criterios == 5,
            res$resumen$respaldos == 0, res$resumen$cambios == 0)
  print(res$contrastes, row.names = FALSE)
  print(res$resumen, row.names = FALSE)
  mejora <- 100 * (1 - res$resumen$error_estimada / res$resumen$error_original)
  cat(sprintf("Con la mezcla estimada el error medio disminuyó un %.1f %%.\n", mejora))
  res
})
decisiones_mu <- resultados_mu$decisiones
redes_mu <- resultados_mu$por_grafo
