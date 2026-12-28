# Rscript --vanilla codigo/contraste.R
# Cotas del MAE esperado, condicionadas a las 14.400 decisiones observadas.
# No son intervalos de confianza ni requieren simular errores de encuesta.

comprobar <- function(ok, mensaje) {
  if (!isTRUE(ok)) stop(mensaje, call. = FALSE)
}

leer <- function(path) read.csv(path, stringsAsFactors = FALSE, fileEncoding = "UTF-8-BOM")
clave <- function(d) paste(d$grafo, d$l, d$m_ppm, sep = "_")

predecir <- function(d, b) {
  # Definición de la ecuación continua en el protocolo de mezcla.
  u <- (d$m_ppm / 1e6 - .075) / .025
  v <- (d$s_pct / 100 - .75) / .15
  x <- (d$cv0 - .56) / .10
  z <- (d$media0 - 28) / 10
  a <- setNames(b$continua, b$termino)
  p <- a["constante"] + a["u"]*u + a["v"]*v + a["u2"]*u^2 +
    a["v2"]*v^2 + a["uv"]*u*v + a["x"]*x + a["z"]*z +
    a["x2"]*x^2 + a["z2"]*z^2 + a["xz"]*x*z +
    a["xu"]*x*u + a["xv"]*x*v + a["zu"]*z*u + a["zv"]*z*v
  comprobar(all(is.finite(p)) && max(abs(p - d$p)) < 1e-9,
            "La predicción reconstruida difiere de la registrada.")
  p
}

alinear <- function(d, ctos) {
  k <- clave(d)
  h <- clave(ctos)
  claves <- expand.grid(grafo = sprintf("M%04d", 1:1800), l = 0:1, m_ppm = (6:9)*1e4)
  comprobar(!anyDuplicated(k) && !anyDuplicated(h) &&
              setequal(k, clave(claves)) && setequal(k, h),
            "Faltan decisiones, hay claves repetidas o el diseño es distinto.")
  comprobar(all(table(d$grafo) == 8L) && all(d$mezcla_pct %in% c(15,20,25)) &&
              all(table(d$mezcla_pct) == 4800L) &&
              nrow(unique(d[c("grafo","mezcla_pct")])) == 1800L,
            "No se conservan las ocho decisiones por red y 600 redes por mezcla.")
  r <- ctos[match(k, h), ]
  campos <- c("n_D","t_D","x_D","n_todos","t_todos","x_todos")
  comprobar(all(vapply(r[campos], function(z) is.numeric(z) &&
                         all(is.finite(z) & z >= 0 & z == floor(z)), logical(1))),
            "Los recuentos deben ser enteros no negativos.")
  comprobar(all(r$n_D == ceiling(as.double(d$N)*d$q_ppm/1e6) &
                  r$n_todos == ceiling(as.double(d$N)*d$m_ppm/1e6) &
                  r$n_D <= r$n_todos & r$t_todos == round(d$media0*r$n_todos) &
                  r$x_D <= r$t_D & r$x_D <= r$x_todos & r$x_todos <= r$t_todos &
                  r$t_D-r$x_D <= r$t_todos-r$x_todos),
            "Los recuentos no respetan las cuotas, los grados o la inclusión de D.")
  r
}

cotas <- function(t, x, e, p, delta) {
  # X = Bin(x,1-e) + Bin(t-x,e), sumandos independientes.
  # Si X=0 o t=0 se usa p, en lugar de la predicción reescalada.
  # El primer y segundo momento del residuo se corrigen por ese evento.
  # Para t=0 no hay proporción observada, aunque se define la predicción.
  w <- e^x * (1-e)^(t-x)  # P(X=0), incluyendo 0^0 = 1
  mu <- ifelse(t > 0, e + (1-2*e)*x/t, NA_real_)
  a <- ifelse(t > 0, p*mu/.20, 0)
  v <- ifelse(t > 0, (p/.20)^2 * e*(1-e)/t, 0)
  # En X>0, Jensen y Cauchy-Schwarz dan cotas a E[|residuo|].
  # Se suma por separado la contribución exacta del respaldo.
  respaldo <- w * abs(p - delta)
  inferior <- respaldo + abs(a - (1-w)*delta)
  segundo <- (a - delta)^2 + v - w*delta^2
  superior <- respaldo + sqrt(pmax(0, (1-w)*segundo))
  comprobar(all(is.finite(inferior) & is.finite(superior) & inferior <= superior + 1e-9),
            "Cotas inconsistentes para el error esperado.")
  data.frame(mae_min = inferior, mae_max = pmax(inferior, superior), mu_esperada = mu)
}

evaluar <- function(d, r, p) {
  delta <- d$D - d$K
  comprobar(max(abs(delta - d$delta)) < 1e-9 &&
              max(abs(abs(delta - p) - d$error_original)) < 1e-9,
            "No se reproduce la diferencia de cargas o el error básico.")
  filas <- list()
  for (g in c("D", "todos")) {
    for (e in c(0, .05, .055, .06, .075, .10, .20)) {
      b <- cotas(r[[paste0("t_", g)]], r[[paste0("x_", g)]], e, p, delta)
      if (e == 0) comprobar(max(b$mae_max - b$mae_min) < 1e-9,
                           "Con medición exacta ambas cotas deben coincidir.")
      for (m in c(0,15,20,25)) {
        # Con ocho decisiones por red, cada red recibe el mismo peso.
        i <- m == 0 | d$mezcla_pct == m
        filas[[length(filas)+1L]] <- data.frame(
          grupo = g, mezcla = m, tasa = e,
          mae_min = mean(b$mae_min[i]), mae_max = mean(b$mae_max[i]),
          mu_esperada = mean(b$mu_esperada[i], na.rm = TRUE))
      }
    }
  }
  out <- do.call(rbind, filas)
  out[order(out$grupo, out$mezcla, out$tasa), ]
}

main <- function() {
  ruta <- sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE))
  raiz <- dirname(dirname(normalizePath(ruta, mustWork = TRUE)))
  archivo <- file.path(raiz, "datos", "referencias.csv")
  coef <- file.path(raiz, "datos", "coeficientes.csv")
  comprobar(unname(tools::sha256sum(coef)) ==
              "37ca239eb6b13cf7aa98d0127d9f46c2e4666cb694dead76726489396ad3ad60",
            "Los coeficientes difieren de la versión registrada.")
  d <- leer(archivo)
  p <- predecir(d, leer(coef))
  r <- alinear(d, leer(file.path(raiz, "datos", "conteos.csv")))
  out <- evaluar(d, r, p)
  destino <- file.path(raiz, "resultados", "verificacion_teorica.csv")
  write.csv(out, destino, row.names = FALSE, quote = FALSE)
  message(nrow(out), " contrastes teóricos guardados en ", destino)
}

if (sys.nframe() == 0L) main()
