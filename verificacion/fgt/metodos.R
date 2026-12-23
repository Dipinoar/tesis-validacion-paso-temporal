# Las reglas usan las 7.200 decisiones de entrevista del desarrollo ordinario.
# Se conserva la escala de la penalización. Cada fila promedia dos réplicas.
entrenar <- function(a) {
  exigir(nrow(a)==7200 && all(substr(a$bloque,1,1) %in% c("P","D")) &&
           length(unique(a$bloque))==400,"Entrenamiento ajeno al desarrollo")
  A <- matriz_F(a)
  w <- a$peso
  pen <- diag(c(rep(0,15),rep(1,ncol(A)-15)))
  v <- crossprod(A,a$delta*w)
  beta <- drop(solve(crossprod(A,A*w)+pen,v))
  tab <- v[1:15]/as.vector(crossprod(A[,1:15],w))
  names(beta) <- colnames(A)
  names(tab) <- levels(a$celda)
  exigir(all(is.finite(c(beta,tab))) && length(beta)==24,"Reglas no finitas")
  list(version="fgt-reglas-1",beta=beta,tabla=tab)
}

tablas_reglas <- function(r) {
  list(coeficientes=data.frame(termino=names(r$beta),valor=unname(r$beta),
                              penalizacion=c(rep(0,15),rep(1,9))),
       tabla=data.frame(celda=names(r$tabla),delta_entrenamiento=unname(r$tabla),
                        decision=ifelse(unname(r$tabla)>0,"K","D")))
}

decidir <- function(a,r) {
  exigir(identical(r$version,"fgt-reglas-1") && length(r$beta)==24 && length(r$tabla)==15 &&
           all(is.finite(c(r$beta,r$tabla))) && setequal(levels(a$celda),names(r$tabla)),
         "Reglas congeladas incompatibles")
  # El orden del factor puede variar según la configuración regional del equipo.
  a$celda <- factor(as.character(a$celda),levels=names(r$tabla))
  X <- matriz_F(a)
  exigir(identical(colnames(X),names(r$beta)),"Cambió la matriz de predictores")
  pred <- drop(X %*% r$beta)
  tabla <- unname(r$tabla[as.integer(a$celda)])
  exigir(all(is.finite(c(pred,tabla))),"Predicción no finita")
  data.frame(prediccion=pred,tabla=tabla,usa_K=pred>0,tabla_K=tabla>0,
             discrepancia=(pred>0)!=(tabla>0),ahorro=((pred>0)-(tabla>0))*a$delta)
}

# Un único contraste por bloque y por estrato tras promediar las dos entrevistas.
agrupar_G <- function(x) {
  datos <- x[referencia(x) & x$grado %in% c(8,16),]
  exigir(all(table(datos$bloque,datos$grado)==2),"G requiere dos entrevistas por grado")
  u <- aggregate(delta~bloque+cv_x100+N+familia+mezcla_pct+grado,datos,mean)
  bajo <- u[u$grado==8,]
  alto <- u[u$grado==16,]
  k <- match(bajo$bloque,alto$bloque)
  exigir(!anyDuplicated(u[c("bloque","grado")]) && !anyNA(k) &&
           all(clave(bajo[estrato])==clave(alto[k,estrato])),"Bloque incompleto en G")
  data.frame(bajo[c("bloque",estrato)],grado8=bajo$delta,grado16=alto$delta[k],
             G=alto$delta[k]-bajo$delta,row.names=NULL)
}

# F y T estiman la incertidumbre entre los cinco tamaños del mismo CV.
# G la estima entre las seis realizaciones de cada estrato.
inferencia <- function(nombre,efecto,aportes,df,alfa) {
  exigir(is.finite(efecto) && all(is.finite(aportes)) && all(aportes>=0) &&
           length(aportes)==if (nombre=="G") 100 else 5,"Componentes de varianza incorrectos")
  ee <- sqrt(sum(aportes))
  t <- gl <- lim_inf <- lim_sup <- p <- NA_real_
  excluye <- sostiene <- material <- NA
  conclusion <- "Dispersión insuficiente para inferir"
  if(ee>1e-10) {
    gl <- sum(aportes)^2/sum(aportes^2/df)
    t <- efecto/ee
    p <- 2*pt(-abs(t),gl)
    margen <- qt(1-alfa/2,gl)*ee
    lim_inf <- efecto-margen
    lim_sup <- efecto+margen
    excluye <- lim_inf>0 || lim_sup<0
    sostiene <- if(nombre=="F") lim_inf>0 else excluye
    if(nombre=="F") material <- lim_inf>1
    conclusion <- if(lim_inf>0) "Positivo" else if(lim_sup<0) "Negativo" else "Incluye cero"
  }
  data.frame(hipotesis=nombre,efecto=efecto,ee=ee,gl=gl,t=t,p_bilateral=p,
             alfa=alfa,nivel_ic=1-alfa,lim_inf=lim_inf,lim_sup=lim_sup,
             excluye_cero=excluye,cumple=sostiene,supera_margen_F=material,conclusion=conclusion)
}

prueba_perfiles <- function(z,nombre) {
  exigir(length(z)==25 && nombre %in% c("F","T"),"Perfiles incompletos")
  v <- tapply(z,perfiles$cv_x100,var)
  inferencia(nombre,mean(z),v/125,4,.05/3)
}

analizar <- function(m,r) {
  x <- m$ordinaria
  exigir(all(startsWith(x$bloque,"R")) && all(startsWith(m$adicional$bloque,"Z")),
         "Se requiere una reserva independiente")
  a <- decidir(x,r)
  por_grupo <- function(y,id) as.numeric(tapply(y,factor(id,levels=1:25),mean))
  media_F <- function(y) por_grupo(y*x$peso,x$grupo)/mean(x$peso)
  F <- media_F(a$ahorro)
  decisiones <- cbind(x[c(claves,"l","cv0","media0","delta","celda","peso")],a)

  ref <- x[referencia(x),]
  ref$prioridad <- ref$DN-ref$KN
  ref$T <- ref$delta-ref$prioridad
  T <- por_grupo(ref$T,ref$grupo)
  rt <- aggregate(cbind(delta,prioridad,T)~bloque+cv_x100+N+familia+mezcla_pct,ref,mean)
  exigir(nrow(rt)==100 && !anyDuplicated(rt[estrato]),"Cada estrato debe aportar un bloque a T")

  bloques <- rbind(agrupar_G(ref),agrupar_G(m$adicional))
  exigir(nrow(bloques)==600 && !anyDuplicated(bloques$bloque) &&
           all(xtabs(~cv_x100+N+familia+mezcla_pct,bloques)==6),"Cada estrato debe aportar seis bloques a G")
  z <- aggregate(G~cv_x100+N+familia+mezcla_pct,bloques,function(v) c(mean(v),var(v),length(v)))
  est <- data.frame(z[estrato],media=z$G[,1],varianza=z$G[,2],n=z$G[,3])
  exigir(nrow(est)==100 && all(est$n==6),"Estratos incompletos en G")
  est$aporte <- est$varianza/(100^2*est$n)
  G <- inferencia("G",mean(est$media),est$aporte,5,.01)
  resultados <- rbind(prueba_perfiles(F,"F"),G,prueba_perfiles(T,"T"))
  disc <- media_F(as.numeric(a$discrepancia))
  perf <- data.frame(perfiles,F=F,T=T,discrepancia_F=disc)
  diagnostico <- data.frame(trayectorias=65600,grafos=2200,bloques_G=600,
    perfiles_F=sum(disc>0),discrepancia_F=mean(disc),
    alcance_extra_D=mean(ref$aDN-ref$aD),alcance_extra_K=mean(ref$aKN-ref$aK),
    afirmaciones_conjuntas=all(resultados$cumple),F_material=resultados$supera_margen_F[1])
  list(contrastes=resultados,perfiles=perf,bloques_G=bloques,estratos_G=est,
       decisiones_F=decisiones,referencia_T=rt,diagnosticos=diagnostico)
}

guardar_csv <- function(tablas,carpeta) {
  for(n in names(tablas))
    write.csv(tablas[[n]],file.path(carpeta,paste0(n,".csv")),row.names=FALSE)
}
