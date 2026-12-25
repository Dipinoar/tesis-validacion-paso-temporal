# Validación externa. La inferencia se realiza sobre 2.400 promedios de red.
exigir <- function(ok, texto) if (!isTRUE(ok)) stop(texto,call.=FALSE)
leer <- function(p) read.csv(p,stringsAsFactors=FALSE,check.names=FALSE,fileEncoding="UTF-8-BOM")
ids <- sprintf("C%04d",1:2400)
malla_m <- (6:9)*1e4
malla_s <- c(65,72.5,77.5,85)
estrato <- c("cv_x100","familia","mezcla_pct","N","grado")
claves <- c("bloque","grafo",estrato,"m_ppm","s_pct","q_ppm")
campos <- c(claves,"l","d","brazo","cv0","media0","Y","alcance","grado_protegido0")
ver_campos <- function(z,vars,n) {
  exigir(nrow(z)==n && !anyDuplicated(names(z)) && setequal(names(z),vars),
         "Cantidad de filas o columnas incorrecta")
  nums <- setdiff(vars,c("bloque","grafo","familia","brazo"))
  exigir(!anyNA(z) && all(vapply(z[nums],is.numeric,logical(1))) &&
         all(is.finite(as.matrix(z[nums]))),"Se detectaron valores faltantes o inválidos")
}
leer_reglas <- function(ruta="reglas/coeficientes.csv") {
  exigir(unname(tools::sha256sum(ruta))=="37ca239eb6b13cf7aa98d0127d9f46c2e4666cb694dead76726489396ad3ad60",
         "Los coeficientes difieren del registro previo")
  b <- leer(ruta)
  exigir(identical(names(b),c("termino","continua","solo_cuotas")) && nrow(b)==15 &&
         !anyNA(b) && all(b$solo_cuotas[7:15]==0),"Coeficientes inválidos")
  b
}
indice <- function(z) 4L*(match(z$grafo,ids)-1L)+match(z$m_ppm,malla_m)
ver_diseno <- function(z) {
  ver_campos(z,c(claves,"grupo"),9600)
  k <- indice(z)
  exigir(!anyNA(k) && !anyDuplicated(k) && all(z$bloque==z$grafo),
         "La asignación debe incluir cuatro cuotas por grafo")
  z <- z[order(k),]
  g <- (match(z$s_pct,malla_s)-match(z$m_ppm,malla_m)) %% 4 + 1
  exigir(all(z$grupo==g) && all(z$q_ppm*100==z$m_ppm*z$s_pct) &&
         all(table(z$m_ppm,z$s_pct)==600),"Cuotas o rotación distintas del catálogo")
  exigir(all(z$cv_x100 %in% c(50,55,56,57,62)) &&
         all(z$N %in% c(125000,250000,500000,750000,1000000)) &&
         all(z$grado %in% c(8,12,16)) && all(z$mezcla_pct %in% c(10,30)) &&
         all(z$familia %in% c("gamma_poisson","lognormal_poisson")),"Estrato inválido")
  redes <- unique(z[c("grafo",estrato,"grupo")])
  exigir(nrow(redes)==2400 && all(xtabs(~cv_x100+familia+mezcla_pct+N+grado+grupo,redes)==2),
         "Se requieren dos redes de cada grupo en cada uno de los 300 estratos")
  z
}
emparejar <- function(a,diseno) {
  z <- ver_diseno(diseno)
  ver_campos(a,campos,76800)
  j <- indice(a)
  exigir(!anyNA(j) && all(vapply(claves,function(k) all(a[[k]]==z[[k]][j]),logical(1))),
         "Una trayectoria no corresponde a su asignación")
  exigir(all(a$l %in% 0:1 & a$d %in% 0:1 & a$brazo %in% c("D","K")) &&
         all(a$cv0>=0 & a$media0>0 & a$grado_protegido0>=0 & a$Y>=0 &
             a$alcance>=0 & a$alcance<=1000),"Índice o medición fuera de rango")
  pos <- 8L*(j-1L)+4L*a$l+2L*a$d+match(a$brazo,c("D","K"))
  exigir(!anyDuplicated(pos),"Trayectoria duplicada o par incompleto")
  a <- a[order(pos),]
  i <- seq(1L,nrow(a),4L)
  for(k in c("cv0","media0"))
    exigir(all(a[[k]]==rep(a[[k]][i],each=4)),"Los brazos o réplicas difieren en la muestra inicial")
  for(k in c("grado_protegido0","alcance"))
    exigir(all(a[[k]][i]==a[[k]][i+2] & a[[k]][i+1]==a[[k]][i+3]),
           "Las réplicas difieren en la selección")
  x <- a[i,c(claves,"l","cv0","media0")]
  x$grupo <- rep(z$grupo,each=2)
  x$D <- (a$Y[i]+a$Y[i+2])/2
  x$K <- (a$Y[i+1]+a$Y[i+3])/2
  x$delta <- x$D-x$K
  rownames(x) <- NULL
  x
}
predicciones <- function(a,b) {
  x <- (a$cv0-.56)/.10
  z <- (a$media0-28)/10
  u <- (a$m_ppm/1e6-.075)/.025
  v <- (a$s_pct/100-.75)/.15
  X <- cbind(constante=1,u,v,u2=u*u,v2=v*v,uv=u*v,x,z,x2=x*x,z2=z*z,xz=x*z,
             xu=x*u,xv=x*v,zu=z*u,zv=z*v)
  exigir(identical(colnames(X),b$termino),"Orden de coeficientes incorrecto")
  p <- drop(X %*% b$continua)
  r <- drop(X[,1:6] %*% b$solo_cuotas[1:6])
  exigir(all(is.finite(c(p,r))),"Predicción inválida")
  data.frame(p,r,K_continua=p>0,K_cuotas=r>0)
}
contraste <- function(v,nombre) {
  exigir(length(v)==2400 && all(is.finite(v)),"Contraste incompleto")
  n <- length(v)
  media <- mean(v)
  ee <- sd(v)/sqrt(n)
  gl <- n-1L
  t <- li <- ls <- prob <- NA_real_
  if (ee>0) {
    t <- media/ee
    prob <- 2*pt(-abs(t),gl)
    margen <- qt(.975,gl)*ee
    li <- media-margen
    ls <- media+margen
  }
  data.frame(contraste=nombre,redes=n,media,ee,gl,t,p_bilateral=prob,nivel_ic=.95,
             lim_inf=li,lim_sup=ls,cumple=is.finite(li) && li>0)
}
analizar <- function(a,diseno,b) {
  d <- emparejar(a,diseno)
  d <- cbind(d,predicciones(d,b))
  d$cambio <- d$K_continua!=d$K_cuotas
  d$Y_continua <- ifelse(d$K_continua,d$K,d$D)
  d$Y_cuotas <- ifelse(d$K_cuotas,d$K,d$D)
  d$error_continua <- abs(d$delta-d$p)
  d$error_cuotas <- abs(d$delta-d$r)
  d$sesgo_continua <- d$p-d$delta
  d$sesgo_cuotas <- d$r-d$delta
  d$A <- d$delta*(d$K_continua-d$K_cuotas)
  d$M <- d$error_cuotas-d$error_continua
  exigir(max(abs(d$A-(d$Y_cuotas-d$Y_continua)))<1e-9 &&
         all(table(d$grafo)==8) && all(table(d$m_ppm,d$s_pct)==1200),"Error de emparejamiento")
  cols <- c("delta","K_continua","K_cuotas","cambio","Y_continua","Y_cuotas","error_continua",
            "error_cuotas","sesgo_continua","sesgo_cuotas","A","M")
  redes <- aggregate(d[cols],d[c("grafo",estrato,"grupo")],mean)
  cuotas <- aggregate(d[cols],d[c("m_ppm","s_pct","q_ppm")],mean)
  cuotas$redes <- 600L
  cuotas$decisiones <- 1200L
  exigir(nrow(redes)==2400 && nrow(cuotas)==16 &&
         max(abs(colMeans(redes[cols])-colMeans(cuotas[cols])))<1e-9,"Ponderación incorrecta")
  pruebas <- rbind(contraste(redes$A,"A"),contraste(redes$M,"M"))
  resumen <- data.frame(trayectorias=nrow(a),grafos=nrow(redes),cuotas=nrow(cuotas),decisiones=nrow(d),
                        cambios=sum(d$cambio),cumple_A=pruebas$cumple[1],cumple_M=pruebas$cumple[2],
                        exito_conjunto=all(pruebas$cumple),as.data.frame(as.list(colMeans(redes[cols]))))
  list(contrastes=pruebas,decisiones=d,por_grafo=redes,por_cuota=cuotas,resumen=resumen)
}
