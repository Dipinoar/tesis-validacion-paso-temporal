# Estabilidad numérica de dos promedios al comparar pasos 0,025 y 0,0125.
exigir <- function(ok,texto) if(!isTRUE(ok)) stop(texto,call.=FALSE)
leer <- function(p) read.csv(p,stringsAsFactors=FALSE,check.names=FALSE,fileEncoding="UTF-8-BOM")
estrato_G <- c("cv_x100","familia","mezcla_pct","N")
estrato_M <- c(estrato_G,"grado")
claves <- c("bloque","grafo",estrato_M,"m_ppm","s_pct","q_ppm")
campos <- c(claves,"l","d","brazo","cv0","media0","Y","alcance","grado_protegido0")
excluidos_M <- sprintf("C%04d",c(961,970,977,986,995,1003,1011,1019,1026,1035,1041,1049))
m_serie <- (6:9)*10000
s_serie <- c(65,72.5,77.5,85)

leer_reglas <- function(ruta){
  exigir(unname(tools::sha256sum(ruta))=="37ca239eb6b13cf7aa98d0127d9f46c2e4666cb694dead76726489396ad3ad60",
         "La ecuación difiere de la versión registrada")
  leer(ruta)
}

predecir <- function(a,b) {
  x <- (a$cv0-.56)/.10
  z <- (a$media0-28)/10
  u <- (a$m_ppm/1e6-.075)/.025
  v <- (a$s_pct/100-.75)/.15
  X <- cbind(constante=1,u,v,u2=u*u,v2=v*v,uv=u*v,x,z,x2=x*x,z2=z*z,xz=x*z,
             xu=x*u,xv=x*v,zu=z*u,zv=z*v)
  exigir(identical(colnames(X),b$termino),"Orden de términos inválido")
  p <- drop(X %*% b$continua)
  r <- drop(X[,1:6] %*% b$solo_cuotas[1:6])
  exigir(all(is.finite(c(p,r))),"Predicciones inválidas")
  data.frame(p,r)
}

ordenar <- function(a) {
  exigir(nrow(a)==75200 && identical(names(a),campos),"Se requieren las 75.200 trayectorias y los campos registrados")
  num <- setdiff(campos,c("bloque","grafo","familia","brazo"))
  exigir(!anyNA(a) && all(vapply(a[num],is.numeric,logical(1))) &&
           all(is.finite(as.matrix(a[num]))),"Faltan datos o hay números inválidos")
  exigir(all(a$cv_x100 %in% c(50,55,56,57,62) & a$mezcla_pct %in% c(10,30) &
               a$N %in% c(125000,250000,500000,750000,1000000) &
               a$familia %in% c("gamma_poisson","lognormal_poisson") & a$grado %in% c(8,12,16)),
         "Estrato ajeno al catálogo")
  exigir(all(a$l %in% 0:1 & a$d %in% 0:1 & a$brazo %in% c("D","K") &
               a$cv0>=0 & a$media0>0 & a$Y>=0 & a$grado_protegido0>=0 &
               a$alcance>=0 & a$alcance<=1000),"Mediciones o índices fuera de rango")
  exigir(all(a$q_ppm*100==a$m_ppm*a$s_pct),"Cuotas incompatibles")
  a <- a[order(a$grafo,a$m_ppm,a$l,a$d,match(a$brazo,c("D","K")),method="radix"),]
  rownames(a) <- NULL
  first <- seq.int(1L,nrow(a),by=8L)
  exigir(!anyDuplicated(a[first,c("grafo","m_ppm")]) &&
           all(vapply(claves,function(k) all(a[[k]]==rep(a[[k]][first],each=8)),logical(1))) &&
           all(a$l==rep(0:1,each=4)) && all(a$d==rep(0:1,each=2)) && all(a$brazo==c("D","K")),
         "Pares incompletos, repetidos o con datos de diseño discordantes")
  i <- seq.int(1L,nrow(a),by=4L)
  for (k in c("cv0","media0"))
    exigir(all(a[[k]]==rep(a[[k]][i],each=4)),"La información inicial cambia dentro de una muestra")
  for (k in c("alcance","grado_protegido0"))
    exigir(all(a[[k]][i]==a[[k]][i+2] & a[[k]][i+1]==a[[k]][i+3]),
           "La selección cambia entre realizaciones")
  a
}

parear <- function(fina,original) {
  f <- ordenar(fina)
  o <- ordenar(original)
  for (k in setdiff(campos,"Y")) {
    igual <- if (k %in% c("media0","cv0","alcance","grado_protegido0"))
      all(abs(f[[k]]-o[[k]])<1e-9) else all(f[[k]]==o[[k]])
    exigir(igual,paste("Las mallas difieren en",k))
  }
  i <- seq.int(1L,nrow(o),by=4L)
  x <- o[i,c(claves,"l","cv0","media0")]
  delta <- function(a) (a$Y[i]+a$Y[i+2])/2-(a$Y[i+1]+a$Y[i+3])/2
  x$delta_original <- delta(o)
  x$delta_fina <- delta(f)
  rownames(x) <- NULL
  x
}

por_G <- function(x) {
  z <- x[startsWith(x$grafo,"Z"),]
  exigir(nrow(z)==2000 && all(z$bloque %in% sprintf("Z%03d",1:500)) &&
           all(z$grado %in% c(8,16) & z$m_ppm==100000 & z$s_pct==75 & z$q_ppm==75000) &&
           all(z$grafo==sprintf("%s-G%02d",z$bloque,z$grado)) && all(table(z$bloque,z$grado)==2),
         "Bloques de conectividad incompletos")
  p <- aggregate(z[c("delta_original","delta_fina")],z[c("bloque",estrato_M)],mean)
  bajos <- p[p$grado==8,]
  altos <- p[p$grado==16,]
  keys <- c("bloque",estrato_G)
  altos <- altos[match(bajos$bloque,altos$bloque),]
  exigir(nrow(bajos)==500 && nrow(altos)==500 &&
           all(vapply(keys,function(k) all(bajos[[k]]==altos[[k]]),logical(1))) &&
           all(xtabs(~cv_x100+familia+mezcla_pct+N,bajos)==5),
         "G requiere cinco bloques completos en cada uno de 100 estratos")
  b <- bajos[keys]
  b$original <- altos$delta_original-bajos$delta_original
  b$fina <- altos$delta_fina-bajos$delta_fina
  b$cambio <- b$fina-b$original
  b
}

por_M <- function(x,b) {
  z <- x[startsWith(x$grafo,"C"),]
  z$grupo <- (match(z$s_pct,s_serie)-match(z$m_ppm,m_serie))%%4+1
  exigir(nrow(z)==16800 && !anyNA(z$grupo) &&
           all(z$grafo %in% sprintf("C%04d",1:2400)) && !any(z$grafo %in% excluidos_M) &&
           all(z$bloque==z$grafo) && all(table(z$grafo,z$m_ppm)==2) &&
           all(table(z$m_ppm,z$s_pct)==1050) && all(table(z$N,z$m_ppm,z$s_pct)==210),"M requiere 525 redes por cuota y ninguna red exploratoria")
  redes <- unique(z[c("grafo",estrato_M,"grupo")])
  repeticiones <- xtabs(~cv_x100+familia+mezcla_pct+N+grado+grupo,redes)
  exigir(nrow(redes)==2100 && length(repeticiones)==1200 &&
           all(repeticiones %in% 1:2) && all(apply(repeticiones,1:5,sum)==7),
          "M requiere siete redes y las cuatro rotaciones en cada uno de 300 estratos")
  z <- cbind(z,predecir(z,b))
  M <- function(delta) abs(delta-z$r)-abs(delta-z$p)
  z$original <- M(z$delta_original)
  z$fina <- M(z$delta_fina)
  z$cambio <- z$fina-z$original
  valores <- c("original","fina","cambio")
  celda <- c(estrato_M,"grupo")
  g <- aggregate(z[valores],z[c("grafo",celda)],mean)
  g$redes_grupo <- ave(rep(1,nrow(g)),g[celda],FUN=sum)
  g$peso <- 1/(1200*g$redes_grupo)
  rot <- aggregate(g[valores],g[celda],mean)
  exigir(abs(sum(g$peso)-1)<1e-10 && abs(sum(g$peso*g$cambio)-mean(rot$cambio))<1e-10,
         "Ponderación incorrecta")
  list(decisiones=z,redes=g,rotaciones=rot)
}

estratificar <- function(tabla,keys,H,k){
  grupos <- split(seq_len(nrow(tabla)),interaction(tabla[keys],drop=TRUE))
  exigir(length(grupos)==H && all(lengths(grupos)==k),"Recuento de estratos incorrecto")
  h <- tabla[vapply(grupos,function(j) j[1L],integer(1)),keys,drop=FALSE]
  for (v in c("original","fina","cambio"))
    h[[v]] <- vapply(grupos,function(j) mean(tabla[[v]][j]),numeric(1))
  h$varianza <- vapply(grupos,function(j) var(tabla$cambio[j]),numeric(1))
  h$aporte <- h$varianza/(k*H^2)
  h$gl_aporte <- k-1
  rownames(h) <- NULL
  h
}

equivalencia <- function(h,nombre,margen) {
  media <- mean(h$cambio)
  v <- sum(h$aporte)
  exigir(is.finite(media) && is.finite(v) && v>=0,"Resultado inválido")
  ee <- sqrt(v)
  gl_w <- gl <- li <- ls <- p_menos <- p_mas <- NA_real_
  if(ee>0 && sum(h$aporte^2)>0){
    gl_w <- v^2/sum(h$aporte^2/h$gl_aporte)
    gl <- min(100,gl_w)
    li <- media-qt(.95,gl)*ee
    ls <- media+qt(.95,gl)*ee
    p_menos <- pt((media+margen)/ee,gl,lower.tail=FALSE)
    p_mas <- pt((media-margen)/ee,gl)
  }
  data.frame(contraste=nombre,original=mean(h$original),fina=mean(h$fina),cambio=media,margen,
             ee,gl_w,gl,nivel_ic=.90,lim_inf=li,lim_sup=ls,p_menos,p_mas,p_TOST=max(p_menos,p_mas),
             cumple=is.finite(li) && is.finite(ls) && li> -margen && ls<margen)
}

analizar <- function(fina,original,b) {
  x <- parear(fina,original)
  g <- por_G(x)
  m <- por_M(x,b)
  hg <- estratificar(g,estrato_G,100,5)
  hm <- estratificar(m$rotaciones,estrato_M,300,4)
  t <- rbind(equivalencia(hg,"G",1),equivalencia(hm,"M",.10))
  resumen <- data.frame(nuevas=75200,originales=75200,bloques_G=500,redes_M=2100,
                        exito_conjunto=all(t$cumple),p_conjunto=max(t$p_TOST))
  list(contrastes=t,resumen=resumen,bloques_G=g,estratos_G=hg,decisiones_M=m$decisiones,
       por_red_M=m$redes,rotaciones_M=m$rotaciones,estratos_M=hm)
}
