# La unidad independiente es la red. Las repeticiones no crean redes.
options(stringsAsFactors=FALSE,digits=15,scipen=40)
arg <- commandArgs(TRUE)
stopifnot(length(arg)==1 && arg %in% c("exploracion","validacion"))
fase <- arg[1]
savecsv <- function(o,nm)write.csv(o,file.path("resultados",paste0(nm,".csv")),row.names=FALSE,quote=FALSE,na="")
d <- read.csv("datos/referencias.csv")
d <- d[order(d$grafo,d$l,d$m_ppm),]
key <- function(f) paste(f$grafo,f$l,f$m_ppm,sep="_")
c0 <- read.csv("datos/conteos.csv")
c0 <- c0[match(key(d),key(c0)),]
stopifnot(identical(key(c0),key(d)),nrow(d)==14400,length(unique(d$grafo))==1800,
          all(table(d$grafo)==8),all(table(d$grafo,d$l)==4))
agg <- function(v) as.numeric(rowsum(v,d$grafo)[,1]/8)
i <- !duplicated(d$grafo)
r <- d[i,c("grafo","mezcla_pct","N","grado","cv_x100","familia","grupo")]
stopifnot(nrow(r)==1800,all(table(r$mezcla_pct)==600),all(xtabs(~mezcla_pct+N+grado+cv_x100+familia+grupo,r)==1))
b <- abs(d$delta-d$p)
completo <- abs(d$delta-d$p_estimada)
clases <- c("simetrico","mas_externos","mas_internos","cor_baja","cor_alta")
kname <- function(m,e) sprintf("%s_%02d",m,round(100*e))
todo <- control <- list()
todo$exacto_00 <- list(eam=abs(d$p*((c0$x_D/c0$t_D)/.2)-d$delta),
            mu=c0$x_D/c0$t_D,mecanismo="exacto",tasa=0,reps=1L,mc=matrix(0,4,1000))
for (m in clases)for(e in c(.05,.10,.20)){
  k <- kname(m,e)
  o <- readRDS(file.path("resultados",paste0(k,".rds")))
  stopifnot(identical(o$claves,key(d)),o$fase==fase,o$reps==1000,o$tasa==e,o$mecanismo==m,
            all(is.finite(o$eam)),o$cambios==0,o$respaldos==0)
  todo[[k]] <- o
  control[[k]] <- o$control
}
stopifnot(!anyDuplicated(vapply(todo[-1],function(o)o$semilla,numeric(1))))
savecsv(do.call(rbind,control),"verificacion")
# Estimador estratificado de las diferencias emparejadas. Las tres mezclas tienen peso 1/3.
contraste <- function(g,mezc,alpha) {
 partes <- split(g,mezc)
 h <- length(partes)
 n <- lengths(partes)
 stopifnot(all(n==600L), h %in% c(1,3))
 gbar <- mean(vapply(partes,mean,numeric(1)))
 v <- vapply(partes,var,numeric(1))/(n*h*h)
 vtot <- sum(v)
 if(vtot<=0) return(c(gbar,0,NA,gbar,gbar,NA))
 ee <- sqrt(vtot); gl <- vtot^2/sum(v^2/(n-1))
 dist <- qt(1-alpha/2,gl)*ee
 p <- 2*pt(-abs(gbar)/ee,gl)
 c(gbar,ee,gl,gbar-dist,gbar+dist,p)
}
res <- compar <- red <- cuota <- list()
out <- d[c("grafo","l","m_ppm","s_pct","mezcla_pct")]
out$basico <- b; out$dirigido <- completo
for(k in names(todo)){
  o <- todo[[k]]
  m <- o$mecanismo; e <- o$tasa
  ref <- if(e>0) todo[[kname("simetrico",e)]] else o
  prim <- !m %in% c("exacto","simetrico")
  out[[k]] <- o$eam
  red[[k]] <- data.frame(r,mecanismo=m,tasa=e,basico=agg(b),dirigido=agg(completo),
               eam=agg(o$eam),mu_reportada=agg(o$mu),ganancia=agg(b-o$eam),
               vs_simetrico=agg(ref$eam-o$eam))
  bycell <- aggregate(cbind(basico=b,dirigido=completo,eam=o$eam,ganancia=b-o$eam,
                     vs_simetrico=ref$eam-o$eam),
                     d[c("mezcla_pct","m_ppm","s_pct","q_ppm")],mean)
  stopifnot(nrow(bycell)==48L,abs(mean(bycell$ganancia)-mean(b-o$eam))<1e-8)
  cuota[[k]] <- data.frame(mecanismo=m,tasa=e,bycell,redes=150,decisiones=300)
  for (j in seq_along(c(0,15,20,25))) {
    mu <- c(0,15,20,25)[j]; ia <- mu==0|r$mezcla_pct==mu
    s <- red[[k]][ia,]
    G <- s$ganancia; H <- s$vs_simetrico; n <- length(G)
    v <- contraste(G,s$mezcla_pct,.05)
    w <- contraste(G,s$mezcla_pct,.05/12)
    h <- contraste(H,s$mezcla_pct,.05)
    B <- mean(s$basico); E <- mean(s$eam)
    stopifnot(isTRUE(all.equal(B-E,v[1],tolerance=1e-10)))
    z <- (B-E)/B
    se <- contraste(100*(G-z*s$basico)/B,s$mezcla_pct,.05)
    ancho <- qt(.975,se[3])*se[2]
    calif <- if(!prim || mu>0 || fase=="exploracion") "descriptivo" else
        if(w[4]>0) "mejora" else if(w[5]<0) "empeora" else "inconcluso"
    res[[length(res)+1]] <- data.frame(fase=fase,mecanismo=m,tasa=e,mezcla=mu,
       redes=n,decisiones=n*8,repeticiones=o$reps,basico=B,dirigido=mean(s$dirigido),
       eam=E,mu_reportada=mean(s$mu_reportada),ganancia=v[1],ee=v[2],gl=v[3],
       li95=v[4],ls95=v[5],mejora_pct=100*z,li_pct=100*z-ancho,ls_pct=100*z+ancho,
       ee_simple=sd(G)/sqrt(n),ee_mc=sd(o$mc[j,])/sqrt(1000))
    if(prim) {
      compar[[length(compar)+1]] <- data.frame(fase=fase,mecanismo=m,tasa=e,mezcla=mu,redes=n,
        ganancia=v[1],ee=v[2],gl=v[3],li95=v[4],ls95=v[5],
        li_familiar=if(mu==0)w[4] else NA, ls_familiar=if(mu==0)w[5] else NA,
        p_bonf=if(mu==0 && fase=="validacion")min(1,w[6]*12) else NA,
        conclusion=calif,vs_simetrico=h[1],ee_sec=h[2],li_sec=h[4],ls_sec=h[5],
        ee_mc_sec=sd(ref$mc[j,]-o$mc[j,])/sqrt(1000))
    }
  }
}
allres <- do.call(rbind,res)
allcmp <- do.call(rbind,compar)
stopifnot(nrow(allres)==64,nrow(allcmp)==48)
savecsv(allres,"resumen")
savecsv(allcmp,"comparaciones")
savecsv(allcmp[allcmp$mezcla==0,],"contrastes")
savecsv(do.call(rbind,cuota),"por_cuota")
savecsv(do.call(rbind,red),"medias_red")
z <- gzfile(file.path("resultados","medias_decision.csv.gz"),"wt")
write.csv(out,z,row.names=FALSE,quote=FALSE)
close(z)
print(subset(allres,mezcla==0,c(mecanismo,tasa,eam,ganancia,ee,mejora_pct)),digits=5,row.names=FALSE)
