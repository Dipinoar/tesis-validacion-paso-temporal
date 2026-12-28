# Desde la raíz del repositorio, con R 4.5 o posterior.
# Un directorio nuevo como argumento deja copias para repetir la medición.
args <- commandArgs(trailingOnly = TRUE)
stopifnot(length(args) <= 1)
base <- "datos/encuesta"
codigo <- "verificacion/encuesta"
coef <- "datos/continua/coeficientes.csv"
source("verificacion/mu/metodos.R")
b <- leer_reglas(coef)
fases <- c("exploracion", "validacion")

# Los identificadores M0001, ... se reutilizan. Las semillas y las huellas
# son enteros de 64 bits y deben compararse como texto, sin redondearlos.
huellas <- lapply(fases, function(fase) {
  h <- read.csv(file.path(base, fase, "huellas.csv.gz"), colClasses = "character")
  stopifnot(nrow(h) == 1800, setequal(h$grafo, ids), !anyNA(h))
  h
})
h <- do.call(rbind, huellas)
stopifnot(!anyDuplicated(h$semilla_red), !anyDuplicated(h$huella_grafo))

if (length(args)) {
  exigir(!file.exists(args[1]) && dir.create(args[1]), "Se requiere un directorio nuevo")
}
clave <- function(d) paste(d$grafo, d$l, d$m_ppm, sep = "/")
alinear <- function(x, d) {
  stopifnot(!anyDuplicated(clave(x)), setequal(clave(x), clave(d)))
  x[match(clave(d), clave(x)), ]
}
comparar <- function(x, y) {
  stopifnot(isTRUE(all.equal(x, y, tolerance = 1e-9, check.attributes = FALSE)))
}
ejecutar <- function(nombre, ...) {
  cmd <- c("--vanilla", file.path(codigo, nombre), ...)
  salida <- system2(file.path(R.home("bin"), "Rscript"), shQuote(cmd), stdout = TRUE)
  if (!is.null(attr(salida, "status"))) stop(paste(salida, collapse = "\n"))
}

comprobar <- function(fase) {
  origen <- file.path(base, fase)
  previa <- fase == "exploracion"
  raiz <- if (previa) "datos/mu" else origen
  archivo <- if (previa) "mu.csv.gz" else "trayectorias.csv.gz"
  d <- emparejar(leer(file.path(raiz, archivo)), leer(file.path(raiz, "diseno.csv.gz")))
  d <- cbind(d, predicciones(d, b))
  d$error_original <- abs(d$delta - d$p)
  d$error_conocida <- abs(d$delta - d$p_conocida)
  d$error_estimada <- abs(d$delta - d$p_estimada)
  d$ganancia_conocida <- d$error_original - d$error_conocida
  d$ganancia_estimada <- d$error_original - d$error_estimada
  cc <- leer(file.path(origen, "conteos.csv.gz"))
  x <- alinear(cc, d)
  a <- alinear(leer(file.path(origen, "medias_decision.csv.gz")), d)
  stopifnot(nrow(d) == 14400, all(table(d$grafo) == 8), !any(d$sin_correccion),
            all(a$mezcla_pct == d$mezcla_pct), all(a$s_pct == d$s_pct),
            all(0 < x$x_D & x$x_D < x$t_D), all(x$n_D <= x$n_todos))
  comparar(a$basico, d$error_original)
  comparar(a$dirigido, d$error_estimada)
  comparar(a$exacto_00, abs(d$p * x$x_D / x$t_D / .20 - d$delta))

  # Cada columna de errores ya promedia las 1.000 respuestas por decisión.
  # Primero se agrupan las ocho decisiones de cada red.
  i <- !duplicated(a$grafo)
  red <- a[i, c("grafo", "mezcla_pct")]
  media_red <- function(v) as.numeric(rowsum(v, a$grafo, reorder = FALSE)) / 8
  red$basico <- media_red(a$basico)
  resumen <- leer(file.path(origen, "resumen.csv"))
  tabla <- resumen[resumen$mezcla == 0, ]
  medias <- lapply(seq_len(nrow(tabla)), function(j) {
    m <- tabla$mecanismo[j]
    e <- tabla$tasa[j]
    errores <- a[[sprintf("%s_%02d", m, round(100 * e))]]
    stopifnot(length(errores) == nrow(d), all(is.finite(errores)), all(errores >= 0))
    eam <- media_red(errores)
    comparar(mean(eam), tabla$eam[j])
    data.frame(red, mecanismo = m, tasa = e, eam = eam, ganancia = red$basico - eam)
  })
  tmp <- tempfile(pattern = fase)
  stopifnot(dir.create(tmp))
  write.csv(do.call(rbind, medias), file.path(tmp, "medias_red.csv"), row.names = FALSE)
  for (f in c("resumen.csv", "contrastes.csv")) {
    stopifnot(file.copy(file.path(origen, f), tmp))
  }
  salida <- file.path(tmp, "bonferroni_15.csv")
  ejecutar("bonferroni.R", tmp, salida, fase)
  ref <- leer(file.path(origen, "bonferroni_15.csv"))
  calculo <- leer(salida)
  stopifnot(identical(names(ref), names(calculo)))
  for (col in names(ref)) comparar(calculo[[col]], ref[[col]])
  if (previa) {
    ejecutar("potencia.R", tmp, tmp)
    comparar(leer(file.path(tmp, "potencia.csv")), leer(file.path(base, "potencia.csv")))
    inicial <- leer(file.path(origen, "simetrico_inicial.csv"))
    puntos <- subset(inicial, grupo == "D" & mezcla == 0 & tasa %in% c(0, .05, .10, .20))
    comparar(round(puntos$intermedio[order(puntos$tasa)], 3), c(1.660, 2.505, 3.923, 7.096))
    comparar(puntos$basico, rep(mean(a$basico), 4))
    comparar(puntos$mejora_pct, 100 * (1 - puntos$intermedio / puntos$basico))
    cat("Potencia de los doce contrastes y cifras de la lámina 20 comprobadas.\n")
  }
  if (length(args)) {
    destino <- file.path(args[1], fase)
    datos <- file.path(destino, "datos")
    stopifnot(dir.create(datos, recursive = TRUE), dir.create(file.path(destino, "resultados")))
    write.csv(d, file.path(datos, "referencias.csv"), row.names = FALSE)
    write.csv(cc, file.path(datos, "conteos.csv"), row.names = FALSE, quote = FALSE)
    stopifnot(file.copy(coef, datos), file.copy(file.path(origen, "histogramas.txt.gz"), datos))
    if (previa) {
      stopifnot(dir.create(file.path(destino, "inicial")),
                all(file.copy(list.files(file.path(codigo, "inicial"), full.names = TRUE),
                              file.path(destino, "inicial"))))
    }
  }
  cat(fase, "  57.600 trayectorias, 1.800 redes y 15 contrastes comprobados.\n")
  if (!previa) print(calculo[c("mecanismo","tasa","eam","ganancia","li15","ls15","resultado15")],
                     digits = 4, row.names = FALSE)
}
for (fase in fases) comprobar(fase)
