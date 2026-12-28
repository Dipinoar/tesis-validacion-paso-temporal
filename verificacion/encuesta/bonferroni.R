# Desde una copia de la carpeta de trabajo, con los resultados procesados y verificados.
# Rscript --vanilla bonferroni.R CARPETA_RESULTADOS SALIDA_CSV exploracion|validacion
options(digits=16,stringsAsFactors=FALSE,warn=2)
args <- commandArgs(trailingOnly=TRUE)
stopifnot(length(args)==3L,args[3] %in% c("exploracion","validacion"))
leer <- function(s) read.csv(file.path(args[1],s),check.names=FALSE)
red <- leer("medias_red.csv")
ref <- subset(leer("resumen.csv"),mezcla==0)
ant <- leer("contrastes.csv")
stopifnot(nrow(red)==1800*16,nrow(ref)==16,nrow(ant)==12,
          all(ant$fase==args[3]),all(ref$fase==args[3]),all(ant$mezcla==0),
          all(ref$redes==1800),all(ref$decisiones==14400),all(ref$repeticiones[ref$tasa>0]==1000))
tasas <- c(.05,.10,.20)
escenarios <- c("mas_externos","mas_internos","cor_baja","cor_alta","simetrico")
stopifnot(setequal(ant$mecanismo,escenarios[1:4]), setequal(ant$tasa,tasas), !anyDuplicated(ant[c('mecanismo','tasa')]))
grupos <- subset(red,mecanismo=="exacto"&tasa==0)
stopifnot(nrow(grupos)==1800L,!anyDuplicated(grupos$grafo),all(table(grupos$mezcla_pct)==600))
cerca <- function(a,b,tol=1e-10)stopifnot(all(is.finite(c(a,b))),all(abs(a-b)<tol*pmax(1,abs(b))))
resultado <- function(li,ls)ifelse(li>0,"mejora",ifelse(ls<0,"empeora","inconcluso"))
calcular <- function(m,e) {
  u <- red[red$mecanismo==m & red$tasa==e,]
  y <- ref[ref$mecanismo==m & ref$tasa==e,]
  stopifnot(nrow(u)==1800,nrow(y)==1L,!anyDuplicated(u$grafo),setequal(u$grafo,grupos$grafo))
  i <- match(grupos$grafo,u$grafo)
  stopifnot(all(u$mezcla_pct[i]==grupos$mezcla_pct))
  cerca(u$basico[i],grupos$basico)
  cerca(u$basico-u$eam,u$ganancia)
  g <- split(u$ganancia,u$mezcla_pct)
  n <- lengths(g)
  stopifnot(identical(names(g),c('15','20','25')),all(n==600))
  est <- mean(vapply(g,mean,numeric(1)))
  v <- vapply(g,var,numeric(1))/(n*9)
  ee <- sqrt(sum(v)); gl <- sum(v)^2/sum(v^2/(n-1))
  stopifnot(is.finite(gl),ee>0)
  bas <- mean(u$basico); eam <- mean(u$eam)
  cerca(c(bas,eam,est,ee,gl),unlist(y[c('basico','eam','ganancia','ee','gl')]))
  lp <- log(2)+pt(-abs(est/ee),gl,log.p=TRUE)
  stopifnot(is.finite(lp),lp<=1e-14)
  # Una sola corrección a partir del valor p bilateral sin ajustar.
  ci <- function(k){
    ancho <- qt(1-.05/(2*k),gl)*ee
    c(est-ancho,est+ancho,exp(min(0,lp+log(k))))
  }
  indiv <- ci(1); full <- ci(15)
  cerca(indiv[1:2],c(y$li95,y$ls95))
  original <- rep(NA_real_,3)
  primaria <- m!="simetrico"
  if(primaria){
    original <- ci(12)
    r <- ant[ant$mecanismo==m & ant$tasa==e,]
    stopifnot(nrow(r)==1L)
    cerca(c(est,ee,gl,original[1:2]),c(r$ganancia,r$ee,r$gl,r$li_familiar,r$ls_familiar))
    if(args[3]=="validacion"){
      cerca(original[3],r$p_bonf)
      stopifnot(resultado(r$li_familiar,r$ls_familiar)==r$conclusion)
    }
    stopifnot(full[1]<original[1],full[2]>original[2],full[3]>=original[3])
  }
  res <- resultado(full[1],full[2])
  stopifnot((full[3]<.05)==(res!="inconcluso"))
  data.frame(fase=args[3],mecanismo=m,tasa=e,familia=if(primaria)"primaria" else "secundaria",
      redes=nrow(u),basico=bas,eam=eam,ganancia=est,ee=ee,gl=gl,
      li95=indiv[1],ls95=indiv[2],p=indiv[3],
      li12=original[1],ls12=original[2],p12=original[3],
      li15=full[1],ls15=full[2],p15=full[3],resultado15=res,
      log10_p=lp/log(10),log10_p15=min(0,lp+log(15))/log(10))
}
out <- do.call(rbind,lapply(escenarios,function(m) do.call(rbind,lapply(tasas,function(z) calcular(m,z)))))
stopifnot(nrow(out)==15L,sum(out$familia=="secundaria")==3L,all(table(out$mecanismo,out$tasa)==1L))
write.csv(out,args[2],row.names=FALSE,na="",quote=FALSE)
sel <- out$familia=="primaria"
cambios <- sum(resultado(out$li12[sel],out$ls12[sel])!=out$resultado15[sel])
cat(args[3], " 12 contrastes originales reproducidos. Tres contrastes simétricos secundarios. Cambios entre los 12 al ampliar el ajuste a 15 =",cambios,"\n")
print(out[!sel,c("tasa","eam","ganancia","li95","ls95","li15","ls15","resultado15")],row.names=FALSE,digits=6)
