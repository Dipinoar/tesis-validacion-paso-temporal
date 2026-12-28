# Planificación prospectiva con las diferencias por red de la exploración.
# Uso: Rscript --vanilla codigo/potencia.R [ruta_de_exploracion] [salida]
options(digits=15,scipen=40,stringsAsFactors=FALSE)
arg <- commandArgs(TRUE)
input <- if(length(arg)>0) arg[1] else "resultados"
out <- if(length(arg)>1) arg[2] else "potencia"
dir.create(out,recursive=TRUE,showWarnings=FALSE)
d <- read.csv(file.path(input,"medias_red.csv"))
res <- read.csv(file.path(input,"contrastes.csv"))
stopifnot(nrow(res)==12,all(res$fase=="exploracion"),all(res$mezcla==0))
a <- .05; K <- 12; n0 <- 1800L
# Tres estratos de mezcla con pesos fijos. Los demás factores se dejan en la dispersión.
param <- function(s2,n){
  stopifnot(length(s2)==3,n%%3==0,n>=6)
  v <- s2/(3*n)
  gl <- sum(v)^2/sum((v^2)/(n/3-1))
  list(sd=sqrt(mean(s2)),se=sqrt(sum(v)),df=gl,crit=qt(1-a/(2*K),gl))
}
pow <- function(dif,par){
  lam <- abs(dif)/par$se
  # Por encima de 20 la potencia redondea a uno en los tamaños considerados.
  if (lam>20) return(1)
  # Por simetría de la t no central se evitan restas de probabilidades pequeñas.
  f <- function(x)pt(-par$crit,par$df,ncp=x)
  min(1,f(lam) + f(-lam))
}
md <- function(p,par)uniroot(function(x)pow(x,par)-p,interval=c(0,par$se*15),tol=1e-10)$root
writeit <- function(o,filename)write.csv(o,file.path(out,filename),row.names=FALSE,quote=FALSE,na="")
pp <- details <- tamanos <- list()
for(j in seq_len(nrow(res))) {
  m <- res$mecanismo[j]; t <- res$tasa[j]
  z <- d[d$mecanismo==m & d$tasa==t,]
  stopifnot(nrow(z)==n0,!anyDuplicated(z$grafo),all(table(z$mezcla_pct)==600))
  g <- z$ganancia; delta <- mean(g)
  s2 <- tapply(g,z$mezcla_pct,var)
  par <- param(s2,n0)
  stopifnot(abs(par$se-res$ee[j])<1e-10,abs(delta-res$ganancia[j])<1e-10,
            abs(pow(0,par)-a/K)<1e-9)
  pp[[j]] <- data.frame(mecanismo=m,tasa=t,redes=n0,estudio=32*n0,controles=240L,
         alpha_familia=a,contrastes=K,delta_plan=delta,sd_plan=par$sd,
         potencia=pow(delta,par),mde80=md(.8,par))
  detalles <- data.frame(mecanismo=m,tasa=t,sd15=sqrt(s2[1]),sd20=sqrt(s2[2]),sd25=sqrt(s2[3]),
         gl=par$df,ee=par$se,critico=par$crit,semiancho=par$se*par$crit,
         mde90=md(.9,par),central=pow(delta,par),conservadora=pow(delta*.75,param(s2*1.25^2,n0)),
         efecto005=pow(.05,par),efecto010=pow(.10,par),efecto015=pow(.15,par),efecto020=pow(.20,par),
         mde80_sin_estratificar=md(.8,param(rep(var(g),3),n0)))
  details[[j]] <- detalles
  for(n in c(1800L,3600L,5400L,7200L,9000L,10800L)){
    parn <- param(s2,n)
    tamanos[[length(tamanos)+1]] <- data.frame(mecanismo=m,tasa=t,redes=n,estudio=n*32,
        central=pow(delta,parn),conservadora=pow(.75*delta,param(s2*1.25^2,n)),
        mde80=md(.8,parn),mde90=md(.9,parn))
  }
}
p <- do.call(rbind,pp); detalle <- do.call(rbind,details)
writeit(p,"potencia.csv"); writeit(detalle,"sensibilidad.csv")
writeit(do.call(rbind,tamanos),"otros_tamanos.csv")
conj <- function(z){
 c(minima=min(z),con_80=sum(z>=.8),con_90=sum(z>=.9),cota_inferior=max(0,1-sum(1-z)),cota_superior=min(z))
}
conjuntos <- as.data.frame(t(sapply(detalle[c("central","conservadora","efecto005","efecto010","efecto015","efecto020")],conj)))
writeit(data.frame(escenario=rownames(conjuntos),conjuntos),"potencia_conjunta.csv")
print(p[c("mecanismo","tasa","delta_plan","sd_plan","potencia","mde80")],digits=4,row.names=FALSE)
print(conjuntos)
