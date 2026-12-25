# Desde la raíz del repositorio, con R 4.5 o posterior.
# Rscript --vanilla verificacion/estabilidad_gm/comprobar.R
local({
  sys.source("verificacion/estabilidad_gm/metodos.R", envir = environment())
  if (!("sha256sum" %in% getNamespaceExports("tools")))
    stop("Se requiere R 4.5 o posterior para comprobar las huellas SHA-256.")
  raiz <- "datos/estabilidad_gm"
  lineas <- function(ruta) {
    f <- gzfile(ruta, "rt")
    on.exit(close(f))
    readLines(f)
  }
  # Se conservan el orden de origen y todos los decimales, sin redondear en R.
  tabla <- function(filas, huella) {
    f <- tempfile(fileext = ".csv")
    on.exit(unlink(f))
    writeBin(charToRaw(paste0(paste(filas, collapse = "\n"), "\n")), f)
    exigir(unname(tools::sha256sum(f)) == huella, "La tabla difiere de las 75.200 filas archivadas")
    leer(f)
  }
  datos_finos <- tabla(lineas(file.path(raiz, "fino.csv.gz")),
    "ceaa1a29f9e73b42990dd6066a72e941b0db4eb7538e4aae89897bc0e188bc64")
  ids <- unique(datos_finos$grafo)
  diagnostico <- unique(leer("datos/diagnostico_temporal/trayectorias.csv")$grafo)
  stopifnot(length(ids) == 3100, length(diagnostico) == 24, !any(ids %in% diagnostico))
  reserva <- lineas("datos/fgt/reserva.csv.gz")
  continua <- lineas("datos/continua/continua.csv.gz")
  stopifnot(length(reserva) == 65601, length(continua) == 76801, reserva[1] == continua[1])
  elegir <- function(filas) {
    # La segunda columna identifica el grafo en ambos catálogos.
    grafo <- sub("^[^,]+,([^,]+),.*$", "\\1", filas[-1])
    filas[-1][grafo %in% ids]
  }
  g <- elegir(reserva)
  m <- elegir(continua)
  stopifnot(length(g) == 8000, length(m) == 67200)
  datos_originales <- tabla(c(reserva[1], g, m),
    "e53f3986e9e114aafdf108877ab69e3987e102e65b7408f17a7bb9d37054a8d2")

  b <- leer_reglas("datos/continua/coeficientes.csv")
  resultados_gm <- analizar(datos_finos, datos_originales, b)
  # Comparación a precisión completa, incluidas las dos colas y el valor p conjunto.
  for (nombre in c("contrastes", "resumen")) {
    ref <- leer(file.path(raiz, paste0(nombre, ".csv")))
    z <- resultados_gm[[nombre]]
    stopifnot(identical(names(z), names(ref)), nrow(z) == nrow(ref))
    for (k in names(ref)) {
      if (is.numeric(ref[[k]])) {
        stopifnot(all(abs(z[[k]] - ref[[k]]) <= 1e-9 * pmax(abs(ref[[k]]), 1e-10)))
      } else stopifnot(identical(z[[k]], ref[[k]]))
    }
  }
  print(resultados_gm$contrastes[c("contraste", "original", "fina", "cambio", "lim_inf",
                                   "lim_sup", "margen", "cumple")], row.names = FALSE)
  print(resultados_gm$resumen, row.names = FALSE)
  cat("Verificados 75.200 pares, 500 bloques de G y 2.100 redes de M.\n")
  # Se exponen solo las tres tablas de trabajo necesarias para análisis posteriores.
  invisible(list2env(list(datos_finos = datos_finos, datos_originales = datos_originales,
                          resultados_gm = resultados_gm), envir = parent.env(environment())))
})
