# Tabla B.2. Recalcular las predicciones congeladas y las diferencias pareadas.
fgt <- new.env()
sys.source("verificacion/fgt/regla.R", envir=fgt)
ec <- new.env()
sys.source("verificacion/continua/metodos.R", envir=ec)
ruta <- "datos/diagnostico_temporal"
y <- read.csv(file.path(ruta,"trayectorias.csv"))
tabla <- read.csv(file.path(ruta,"resumen.csv"),row.names=1)

# Primera red de cada combinación de familia, mezcla y grado, sin usar la carga.
seleccion <- function(archivo, prefijo, m, q) {
  a <- read.csv(archivo)
  a <- subset(a, startsWith(grafo,prefijo) & N==125000 & cv_x100==56 &
                m_ppm==m & q_ppm==q & l==0)
  a <- a[order(a$grafo),]
  ids <- a$grafo[!duplicated(a[c("familia","mezcla_pct","grado")])]
  stopifnot(length(ids)==12)
  a[a$grafo %in% ids,]
}
res <- seleccion("datos/fgt/reserva.csv.gz","R",100000,75000)
val <- seleccion("datos/continua/continua.csv.gz","C",80000,62000)
x <- rbind(res,val)
k <- with(x,paste(grafo,l,d,brazo))
j <- with(y,paste(grafo,secuencia,dinamica,politica))
stopifnot(nrow(res)==96, nrow(val)==48, !anyDuplicated(k), !anyDuplicated(j),
          setequal(k,j), !anyNA(y), all(y$cruces_fino>=0), all(y$cruces_fino%%1==0))
y <- y[match(k,j),]
stopifnot(all(abs(y$cruces_original/125 - x$Y)<1e-9))
r <- unique(res[c("grafo","bloque","grado","cv0","media0")])
v <- unique(val[c("grafo","m_ppm","s_pct","cv0","media0")])
stopifnot(nrow(v)==12, nrow(r)==12, all(table(r$bloque,r$grado)==1))
red <- fgt$predecir_F(r$cv0,r$media0,10,7.5)$delta
base <- subset(read.csv("datos/fgt/tabla.csv"),celda=="100000_75")$delta_entrenamiento
p <- ec$predicciones(v,ec$leer_reglas("datos/continua/coeficientes.csv"))
stopifnot(length(base)==1)

calcular <- function(cruces) {
  # Media de dos realizaciones en 125.000 nodos, expresada por mil.
  carga <- tapply(cruces,list(y$grafo,y$politica),mean)/125
  delta <- carga[,"D"]-carga[,"K"]
  dr <- delta[r$grafo]
  dv <- delta[v$grafo]
  por_grado <- tapply(dr,list(r$bloque,r$grado),mean)
  prioridad <- carga[r$grafo,"DN"]-carga[r$grafo,"KN"]
  list(F=dr*((red>0)-(base>0)), G=por_grado[,"16"]-por_grado[,"8"],
       T=tapply(dr-prioridad,r$bloque,mean), A=dv*(p$K_continua-p$K_cuotas),
       M=abs(dv-p$r)-abs(dv-p$p))
}
antes <- calcular(y$cruces_original)
despues <- calcular(y$cruces_fino)
stopifnot(identical(names(antes),rownames(tabla)))
for (h in names(antes)) {
  a <- antes[[h]]
  b <- despues[[h]]
  incluir <- a!=0 | b!=0
  fila <- tabla[h,]
  stopifnot(abs(mean(a)-fila$original)<1e-9, abs(mean(b)-fila$fino)<1e-9,
            abs(mean(b-a)-fila$cambio)<1e-9,
            sum(incluir)==fila$unidades_sin_ceros_comunes,
            sum(incluir & sign(a)==sign(b))==fila$mismo_signo_sin_ceros)
}
print(tabla)
cat("Tabla B.2 verificada en 24 redes y 144 pares de trayectorias.\n")
