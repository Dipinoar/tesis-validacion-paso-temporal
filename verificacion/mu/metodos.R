# Validación de la corrección por mezcla. Cada contraste usa 600 medias de red.
exigir <- function(ok, texto) if (!isTRUE(ok)) stop(texto,call.=FALSE)
leer <- function(p) read.csv(p,stringsAsFactors=FALSE,check.names=FALSE,fileEncoding="UTF-8-BOM")
ids <- sprintf("M%04d",1:1800)
malla_m <- (6:9)*1e4
malla_s <- c(65,72.5,77.5,85)
estrato <- c("cv_x100","familia","mezcla_pct","N","grado")
claves <- c("bloque","grafo",estrato,"m_ppm","s_pct","q_ppm")
campos <- c(claves,"l","d","brazo","cv0","media0","Y","alcance","grado_protegido0","aristas","externas")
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
  ver_campos(z,c(claves,"grupo"),7200)
  k <- indice(z)
  exigir(!anyNA(k) && !anyDuplicated(k) && all(z$bloque==z$grafo),
         "La asignación debe incluir cuatro cuotas por grafo")
  z <- z[order(k),]
  g <- (match(z$s_pct,malla_s)-match(z$m_ppm,malla_m)) %% 4 + 1
  exigir(all(z$grupo==g) && all(z$q_ppm*100==z$m_ppm*z$s_pct) &&
         all(table(z$m_ppm,z$s_pct,z$mezcla_pct)==150),"Cuotas o rotación distintas del catálogo")
  exigir(all(z$cv_x100 %in% c(50,55,56,57,62)) &&
         all(z$N %in% c(125000,250000,500000,750000,1000000)) &&
         all(z$grado %in% c(8,12,16)) && all(z$mezcla_pct %in% c(15,20,25)) &&
         all(z$familia %in% c("gamma_poisson","lognormal_poisson")),"Estrato inválido")
  redes <- unique(z[c("grafo",estrato,"grupo")])
  exigir(nrow(redes)==1800 && all(xtabs(~cv_x100+familia+mezcla_pct+N+grado+grupo,redes)==1),
         "Se requiere una red de cada grupo en cada uno de los 450 estratos")
  z
}
emparejar <- function(a,diseno) {
  z <- ver_diseno(diseno)
  ver_campos(a,campos,57600)
  j <- indice(a)
  exigir(!anyNA(j) && all(vapply(claves,function(k) all(a[[k]]==z[[k]][j]),logical(1))),
         "Una trayectoria no corresponde a su asignación")
  exigir(all(a$l %in% 0:1 & a$d %in% 0:1 & a$brazo %in% c("D","K")) &&
         all(a$cv0>=0 & a$media0>0 & a$grado_protegido0>=0 & a$Y>=0 &
             a$alcance>=0 & a$alcance<=1000),"Índice o medición fuera de rango")
  externas_red <- a$N*a$grado*a$mezcla_pct/100
  exigir(all(a$aristas==floor(a$aristas) & a$externas==floor(a$externas) &
             a$externas>=0 & a$externas<=a$aristas & a$externas<=externas_red &
             a$aristas-a$externas<=a$N*a$grado-externas_red),
         "Conteos de aristas fuera de rango")
  pos <- 8L*(j-1L)+4L*a$l+2L*a$d+match(a$brazo,c("D","K"))
  exigir(!anyDuplicated(pos),"Trayectoria duplicada o par incompleto")
  a <- a[order(pos),]
  i <- seq(1L,nrow(a),4L)
  for(k in c("cv0","media0","aristas","externas"))
    exigir(all(a[[k]]==rep(a[[k]][i],each=4)),"Los brazos o réplicas difieren en la muestra inicial")
  for(k in c("grado_protegido0","alcance"))
    exigir(all(a[[k]][i]==a[[k]][i+2] & a[[k]][i+1]==a[[k]][i+3]),
           "Las réplicas difieren en la selección")
  x <- a[i,c(claves,"l","cv0","media0","aristas","externas")]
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
  # En la muestra l se usan solo las aristas incidentes a la selección
  # hipotética D de la primera ronda. No se consulta el desenlace.
  mu <- a$mezcla_pct/100
  sin_correccion <- a$aristas==0 | a$externas==0
  mu_est <- ifelse(a$aristas>0,a$externas/pmax(1,a$aristas),NA_real_)
  factor_est <- ifelse(sin_correccion,1,mu_est/.20)
  p_conocida <- p*(a$mezcla_pct/20)
  p_estimada <- p*factor_est
  exigir(all(is.finite(c(p,p_conocida,p_estimada))) &&
         all(p_conocida[mu==.20]==p[mu==.20]) &&
         all(sign(p)==sign(p_conocida) & sign(p)==sign(p_estimada)),
         "Identidad, signo o predicción inválidos")
  data.frame(mu,mu_est,sin_correccion,factor_est,p,p_conocida,p_estimada,elige_K=p>0)
}
cumple_limite <- function(li,ls,ni) {
  is.finite(li) && is.finite(ls) && if (ni) ls<.10 else li>0
}
contraste <- function(v,mezcla,regla) {
  ni <- mezcla==20
  exigir(length(v)==600 && all(is.finite(v)) && mezcla %in% c(15,20,25) &&
         regla %in% c("conocida","estimada") && (!ni || regla=="estimada"),
         "Contraste incompleto o ajeno al protocolo")
  n <- length(v)
  media <- mean(v)
  ee <- sd(v)/sqrt(n)
  gl <- n-1L
  limite <- if (ni) .10 else 0
  t <- li <- ls <- prob <- NA_real_
  if (is.finite(ee) && ee>0) {
    t <- (media-limite)/ee
    prob <- pt(t,gl,lower.tail=ni)
    radio <- qt(.975,gl)*ee
    li <- media-radio
    ls <- media+radio
  }
  data.frame(mezcla_pct=mezcla,regla,
             contraste=if(ni) "aumento_error" else "reduccion_error",
             redes=n,media,ee,gl,t,p_unilateral=prob,nivel_ic=.95,
             lim_inf=li,lim_sup=ls,umbral=limite,cumple=cumple_limite(li,ls,ni))
}
analizar <- function(a,diseno,b) {
  d <- emparejar(a,diseno)
  d <- cbind(d,predicciones(d,b))
  d$error_original <- abs(d$delta-d$p)
  d$error_conocida <- abs(d$delta-d$p_conocida)
  d$error_estimada <- abs(d$delta-d$p_estimada)
  d$ganancia_conocida <- d$error_original-d$error_conocida
  d$ganancia_estimada <- d$error_original-d$error_estimada
  exigir(all(table(d$grafo)==8) && all(table(d$m_ppm,d$s_pct,d$mezcla_pct)==300) &&
         all(d$ganancia_conocida[d$mezcla_pct==20]==0),"Error de emparejamiento o de identidad")
  cols <- c("delta","p","p_conocida","p_estimada","elige_K","sin_correccion",
            "error_original","error_conocida","error_estimada","ganancia_conocida","ganancia_estimada")
  redes <- aggregate(d[cols],d[c("grafo",estrato,"grupo")],mean)
  cuotas <- aggregate(d[cols],d[c("mezcla_pct","m_ppm","s_pct","q_ppm")],mean)
  cuotas$redes <- 150L
  cuotas$decisiones <- 300L
  exigir(nrow(redes)==1800 && nrow(cuotas)==48 && all(table(redes$mezcla_pct)==600),
         "Ponderación incorrecta")
  for (m in c(15,20,25))
    exigir(max(abs(colMeans(redes[redes$mezcla_pct==m,cols])-
                       colMeans(cuotas[cuotas$mezcla_pct==m,cols])))<1e-9,"Pesos por mezcla incorrectos")
  extremos <- function(m) {
    u <- redes[redes$mezcla_pct==m,]
    rbind(contraste(u$ganancia_conocida,m,"conocida"),contraste(u$ganancia_estimada,m,"estimada"))
  }
  pruebas <- rbind(extremos(15),extremos(25),
                   contraste(-redes$ganancia_estimada[redes$mezcla_pct==20],20,"estimada"))
  resumen <- data.frame(trayectorias=nrow(a),grafos=nrow(redes),cuotas=16L,decisiones=nrow(d),
                        respaldos=sum(d$sin_correccion),cambios=sum(d$elige_K!=(d$p_estimada>0)),
                        criterios=sum(pruebas$cumple),exito_conjunto=all(pruebas$cumple),
                        p_conjunto=max(pruebas$p_unilateral),
                        error_original=mean(d$error_original),error_conocida=mean(d$error_conocida),
                        error_estimada=mean(d$error_estimada))
  list(contrastes=pruebas,decisiones=d,por_grafo=redes,por_cuota=cuotas,resumen=resumen)
}
