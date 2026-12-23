# Contrato de las asignaciones y trayectorias. Las parejas y la matriz F siguen el registro del desarrollo.
cv_catalogo <- c(50,55,56,57,62)
n_catalogo <- c(125000,250000,500000,750000,1000000)
claves <- c("bloque","grafo","cv_x100","familia","mezcla_pct","N","grado","m_ppm","s_pct","q_ppm")
estrato <- c("cv_x100","N","familia","mezcla_pct")
campos <- c(claves,"l","d","brazo","cv0","media0","Y","alcance","grado_protegido0")
brazos <- c("D","K","DN","KN")
perfiles <- data.frame(cv_x100=rep(cv_catalogo,each=5),N=rep(n_catalogo,5))
exigir <- function(cond, msg) if(!isTRUE(cond)) stop(msg,call.=FALSE)
clave <- function(d) do.call(paste,c(d,sep="|"))


referencia <- function(a) a$m_ppm==100000 & a$s_pct==75
leer_csv <- function(r) read.csv(r,stringsAsFactors=FALSE,check.names=FALSE,fileEncoding="UTF-8-BOM")
asignaciones <- function(raiz,nombre) {
  read.csv(file.path(raiz,"diseno",paste0(nombre,".gz")),sep=";",fileEncoding="UTF-8-BOM",stringsAsFactors=FALSE)
}

fijar <- function(z,fase,pref,n) {
  exigir(all(z$etapa==fase),"Fase imprevista en asignaciones")
  k <- if(fase=="refuerzo") 2 else 4
  n_bloques <- if(k==2) n/2 else n/9
  exigir(nrow(z)==n && setequal(z$bloque,sprintf(paste0(pref,"%03d"),seq_len(n_bloques))) &&
           all(z$trayectorias==k*4 & z$brazos==k & z$muestras==2 & z$replicas==2),
         "Número de celdas, brazos o réplicas incorrecto")
  m <- data.frame(bloque=z$bloque,grafo=z$grafo_propuesto,cv_x100=z$CV_objetivo_x100,
                  familia=tolower(sub("-","_",z$familia)),mezcla_pct=z$mezcla_pct,
                  N=z$nodos,grado=z$grado_medio_dirigido,m_ppm=z$entrevistas_ppm,
                  s_pct=z$saturacion_pct,q_ppm=z$proteccion_ppm)
  exigir(!anyNA(m) && !anyDuplicated(m) && all(startsWith(m$bloque,pref)) &&
          all(m$q_ppm*100==m$s_pct*m$m_ppm & m$N %in% n_catalogo & m$cv_x100 %in% cv_catalogo &
              m$mezcla_pct %in% c(10,30) & m$familia %in% c("gamma_poisson","lognormal_poisson")) &&
          all(m$grafo==paste0(m$bloque,sprintf("-G%02d",m$grado))) &&
          !anyDuplicated(unique(m[c("bloque",estrato)])$bloque),"Inconsistencia del catálogo")
  if(k==2) {
    exigir(all(referencia(m)) && setequal(m$grado,c(8,16)) && length(unique(m$bloque))==n/2 &&
             all(table(m$bloque,m$grado)==1),"El refuerzo requiere dos grados por estrato")
  } else {
    exigir(length(unique(m$bloque))==n/9 && length(unique(m$grafo))==n/3 &&
             setequal(m$grado,c(8,12,16)) && all(table(m$bloque,m$grado)==3) &&
             all(table(clave(m[c("bloque","m_ppm","s_pct")]),m$grado)==1),"Bloques incompletos")
  }
  m
}

cobertura <- function(m,r) {
  ref <- m[referencia(m) & m$grado==8,]
  exigir(nrow(ref)==100*r && length(unique(ref$bloque))==100*r &&
           all(xtabs(~cv_x100+N+familia+mezcla_pct,ref)==r) &&
           length(unique(clave(ref[estrato])))==100,"Referencia incompleta por estrato")
}

catalogo_ajuste <- function(raiz) {
  a <- asignaciones(raiz,"catalogo.csv")
  p <- fijar(a[a$etapa=="piloto",],"piloto","P",1800)
  d <- fijar(a[a$etapa=="desarrollo",],"desarrollo","D",1800)
  x <- fijar(asignaciones(raiz,"refuerzo_desarrollo.csv"),"refuerzo","X",200)
  cobertura(rbind(p,d),1)
  cobertura(x,1)
  list(p=p,d=d,x=x)
}

catalogo_reserva <- function(raiz) {
  cat <- asignaciones(raiz,"catalogo.csv")
  original <- fijar(cat[cat$etapa=="reserva",],"reserva","R",3600)
  r <- fijar(asignaciones(raiz,"reserva.csv"),"reserva","R",3600)
  exigir(setequal(clave(original),clave(r)), "La reserva ordinaria cambió respecto al catálogo")
  z <- fijar(asignaciones(raiz,"refuerzo.csv"),"refuerzo","Z",1000)
  cobertura(r,1)
  cobertura(z,5)
  list(r=r,z=z)
}

pares <- function(a,m,politicas) {
  k <- length(politicas)
  exigir(nrow(a)==nrow(m)*4*k && setequal(names(a),campos) && !anyDuplicated(names(a)),
         "Cantidad de trayectorias o columnas incorrecta")
  nums <- setdiff(campos,c("bloque","grafo","familia","brazo"))
  exigir(!anyNA(a) && all(vapply(a[nums],is.numeric,logical(1))) &&
           all(is.finite(as.matrix(a[nums]))),"Hay datos faltantes o no numéricos")
  exigir(all(a$l %in% 0:1 & a$d %in% 0:1 & a$brazo %in% politicas) &&
           all(a$cv0>=0 & a$media0>0 & a$grado_protegido0>=0 & a$Y>=0 &
               a$alcance>=0 & a$alcance<=1000),"Valor, brazo o índice fuera de rango")
  j <- match(clave(a[claves]),clave(m))
  pos <- 4*k*(j-1)+2*k*a$l+k*a$d+match(a$brazo,politicas)
  exigir(!anyNA(pos) && !anyDuplicated(pos),"Fila no prevista o par duplicado")
  a <- a[order(pos),]
  i <- seq(1,nrow(a),2*k)
  for (col in c("media0","cv0")) {
    z <- a[[col]]
    exigir(all(abs(z-rep(z[i],each=2*k))<1e-8),"Observación inicial distinta entre brazos o réplicas")
    id <- clave(a[i,c("grafo","m_ppm","l")])
    exigir(all(abs(z[i]-z[i[match(id,id)]])<1e-8),"Entrevista inicial distinta entre coberturas")
  }
  p <- a$grado_protegido0
  for (offset in c(0,1)) for (shift in seq(2,2*k-2,by=2))
    exigir(all(abs(p[i+offset]-p[i+offset+shift])<1e-8),
           "La prioridad alteró el grado inicial o la réplica alteró la selección")
  x <- a[i,c(claves,"l","cv0","media0")]
  for (b in seq_along(politicas)) {
    r <- i+b-1
    exigir(all(abs(a$alcance[r]-a$alcance[r+k])<1e-8),"Alcance distinto entre réplicas")
    x[[politicas[b]]] <- (a$Y[r]+a$Y[r+k])/2
    x[[paste0("a",politicas[b])]] <- a$alcance[r]
  }
  x$delta <- x$D-x$K
  rownames(x) <- NULL
  x
}


# Las 15 celdas tienen el mismo peso efectivo en cada perfil.
completar <- function(x) {
  x$celda <- factor(paste(x$m_ppm,x$s_pct,sep="_"))
  x$peso <- ifelse(x$s_pct %in% c(60,90),2,1)
  x$grupo <- 1+5*(match(x$cv_x100,cv_catalogo)-1)+match(x$N,n_catalogo)-1
  exigir(!anyNA(x) && nrow(x)==7200 && nlevels(x$celda)==15 &&
           all(table(x$grupo)==288) && all(xtabs(peso ~ grupo + celda + grado,x)==8) &&
           all(table(x$grupo[referencia(x)],x$grado[referencia(x)])==8),
         "Balance incorrecto de cuotas, perfiles y grados")
  rownames(x) <- NULL
  x
}

ajuste <- function(p,d,m) {
  exigir(nrow(p)==28800 && nrow(d)==30400, "Se requieren piloto y desarrollo completos")
  ref <- startsWith(d$bloque,"X")
  invisible(pares(d[ref,],m$x,brazos[1:2]))
  completar(rbind(pares(p,m$p,brazos),pares(d[!ref,],m$d,brazos)))
}

reserva <- function(y,m) {
  exigir(nrow(y)==65600,"Se requieren 65.600 trayectorias confirmatorias")
  ref <- startsWith(y$bloque,"Z")
  list(ordinaria=completar(pares(y[!ref,],m$r,brazos)),adicional=pares(y[ref,],m$z,brazos[1:2]))
}

matriz_F <- function(a) {
  x <- (a$cv0-0.56)/0.1
  z <- (a$media0-28)/10
  u <- (a$m_ppm-75000)/25000
  v <- (a$s_pct-75)/15
  cbind(model.matrix(~0+celda,a),x,z,x2=x*x,z2=z*z,xz=x*z,xu=x*u,xv=x*v,zu=z*u,zv=z*v)
}

validar_auxiliar <- function(ruta) {
  aux <- read.csv(ruta)
  exigir(nrow(aux)==30 && all(aux$m_ppm==100000) && all(aux$grafos==10 & aux$muestras==20) &&
           setequal(aux$grado,c(8,12,16)) && setequal(aux$cv_x100,cv_catalogo) &&
           setequal(aux$familia,c("gamma_poisson","lognormal_poisson")) &&
           all(xtabs(~grado+familia+cv_x100,aux)==1) && all(abs(aux$cv_medio-aux$cv_x100/100)<.005),
         "Verificar la calibración auxiliar del CV por grado, familia y objetivo")
}
