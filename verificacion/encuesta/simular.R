# Desde la carpeta del estudio, Rscript --vanilla codigo/simular.R exploracion independientes|correlacionados
# Para la reserva cambiar exploracion por validacion, con otra carpeta de datos y otras semillas.
options(stringsAsFactors=FALSE,digits=15,scipen=40)
arg <- commandArgs(TRUE)
stopifnot(length(arg)==2, arg[1] %in% c("exploracion","validacion"),arg[2] %in% c("independientes","correlacionados"))
fase <- arg[1]
dependencia <- arg[2]=="correlacionados"
dir.create("resultados",showWarnings=FALSE)
leer <- function(n) read.csv(file.path("datos",n),check.names=FALSE)
d <- leer("referencias.csv")
cc <- leer("conteos.csv")
key <- function(f) paste(f$grafo,f$l,f$m_ppm,sep="_")
stopifnot(!anyDuplicated(key(d)),!anyDuplicated(key(cc)),setequal(key(d),key(cc)))
d <- d[order(d$grafo,d$l,d$m_ppm),]
cc <- cc[match(key(d),key(cc)),]
n <- nrow(d); NREP <- 1000L
stopifnot(n==14400,nrow(cc)==n,length(unique(d$grafo))==1800,
          all(table(d$grafo)==8),all(table(d$mezcla_pct,d$m_ppm,d$s_pct)==300),
          max(abs(d$D-d$K-d$delta))<1e-8, all((d$p>0)==d$elige_K),
          max(abs(d$error_original-abs(d$p-d$delta)))<1e-8)
# Se comprueba la ecuación congelada, sin estimarla de nuevo.
co <- leer('coeficientes.csv')
stopifnot(unname(tools::sha256sum('datos/coeficientes.csv'))=='37ca239eb6b13cf7aa98d0127d9f46c2e4666cb694dead76726489396ad3ad60')
mat <- with(d, {
 x <- (cv0-.56)/.1; z <- (media0-28)/10; u <- (m_ppm/1e6-.075)/.025; v <- (s_pct/100-.75)/.15
 cbind(constante=1,u,v,u2=u*u,v2=v*v,uv=u*v,x,z,x2=x*x,z2=z*z,xz=x*z,xu=x*u,xv=x*v,zu=z*u,zv=z*v)
})
stopifnot(identical(colnames(mat),co$termino),max(abs(drop(mat%*%co$continua)-d$p))<1e-8)
t <- as.numeric(cc$t_D); x <- as.numeric(cc$x_D); u <- x/t
stopifnot(all(x>0 & x<t),all(t>=cc$n_D))
if(dependencia){
 con <- gzfile("datos/histogramas.txt.gz","rt")
 H <- lapply(readLines(con),function(line)as.numeric(strsplit(line," ",fixed=TRUE)[[1]]))
 close(con)
 stopifnot(length(H)==n)
 H <- lapply(seq_len(n),function(i){
   r <- H[[i]]
   stopifnot(r[1]==as.numeric(sub("M","",d$grafo[i])), r[2]==d$l[i],r[3]==d$m_ppm[i],(length(r)-3)%%2==0)
   h <- matrix(r[-(1:3)],nrow=2)
   z <- h[1,];w <- h[2,]
   stopifnot(all(diff(z)>0),all(w>0),sum(w)==cc$n_D[i],sum(w*z)==t[i]-2*x[i])
   list(z=z,w=w,s2=sum(w*z*z))
 })
 s2 <- vapply(H,function(a)a$s2,numeric(1))
}
orden <- c("simetrico","mas_externos","mas_internos","cor_baja","cor_alta")
mix <- list(general=seq_len(n),m15=which(d$mezcla_pct==15),m20=which(d$mezcla_pct==20),m25=which(d$mezcla_pct==25))
grupo <- match(d$mezcla_pct,c(15,20,25))
RNGkind("Mersenne-Twister","Inversion","Rejection")
simular <- function(tipo,e) {
  semilla <- (if(fase=="exploracion") 27122600L else 28122600L)+100L*match(tipo,orden)+as.integer(round(e*100))
  set.seed(semilla)
  inicio <- proc.time()
  razon <- switch(tipo,mas_externos=.5,mas_internos=2,1)
  rho <- switch(tipo,cor_baja=.05,cor_alta=.2,0)
  a <- e/((1-u)+razon*u); b <- razon*a
  stopifnot(max(abs((1-u)*a+u*b-e))<1e-12,all(a>=0&a<=1&b>=0&b<=1))
  mt <- (1-u)*a+u*(1-b)
  vt <- ((t-x)*a*(1-a)+x*b*(1-b))/(t*t)
  q <- 0; h <- 0
  if(rho>0){
     h <- (1-sqrt(1-4*(1-rho)*e*(1-e)))/2
     q <- (e-h)/(1-2*h)
     stopifnot(q>0,q<1,h>0,h<1,abs(h+(1-2*h)*q-e)<1e-12,
               abs((1-2*h)^2*q*(1-q)/(e*(1-e))-rho)<1e-12)
     vt <- e*(1-e)*((1-rho)*t+rho*s2)/t^2
  }
  avg <- vari <- eam <- varerr <- numeric(n)
  respaldos <- cambios <- 0
  # Una columna por repetición, sin multiplicar el número de redes.
  mc <- matrix(0,3,NREP)
  for(i in seq_len(n)) {
    if (rho==0) {
      ext <- rbinom(NREP,t[i]-x[i],a[i]) + rbinom(NREP,x[i],1-b[i])
    } else {
      z <- H[[i]]$z; w <- H[[i]]$w; k <- length(w)
      x1 <- x[i] + colSums(matrix(z*rbinom(k*NREP,w,q),k,NREP))
      stopifnot(all(x1>=0 & x1<=t[i]))
      ext <- rbinom(NREP,x1,1-h)+rbinom(NREP,t[i]-x1,h)
    }
    stopifnot(all(ext>=0 & ext<=t[i]))
    obs <- ext/t[i]; fac <- obs/.20
    if(any(ext==0)) {respaldos <- respaldos+sum(ext==0);fac[ext==0] <- 1}
    pred <- d$p[i]*fac
    cambios <- cambios+sum((pred>0)!=(d$p[i]>0))
    err <- abs(pred-d$delta[i])
    avg[i] <- sum(obs)/NREP; vari[i] <- sum((obs-avg[i])^2)/(NREP-1)
    eam[i] <- sum(err)/NREP; varerr[i] <- sum((err-eam[i])^2)/(NREP-1)
    m <- grupo[i]; mc[m,] <- mc[m,]+err
  }
  mc <- mc/(n/3)
  mc <- rbind(colMeans(mc),mc)
  # Las cotas por convexidad se refieren a la corrección sin respaldo.
  dif <- d$p*mt/.2-d$delta; li <- abs(dif); ls <- sqrt(dif^2+(d$p/.2)^2*vt)
  controles <- do.call(rbind,lapply(seq_along(mix),function(k){
    idx <- mix[[k]]; L <- length(idx); se <- sd(mc[k,])/sqrt(NREP)
    zmu <- sum(avg[idx]-mt[idx])/sqrt(sum(vt[idx])/NREP)
    ratio <- mean(vari[idx]/vt[idx])
    stopifnot(abs(mean(mc[k,])-mean(eam[idx]))<1e-9,abs(zmu)<7,abs(ratio-1)<.007,
              mean(eam[idx])>=mean(li[idx])-7*se-1e-9,mean(eam[idx])<=mean(ls[idx])+7*se+1e-9)
    data.frame(mecanismo=tipo,tasa=e,mezcla=c(0,15,20,25)[k],rho=rho,razon=razon,semilla=semilla,
      replicas=NREP,n=L,pi_interno_externo=mean(a[idx]),pi_externo_interno=mean(b[idx]),q=q,h=h,
      mu_teorica=mean(mt[idx]),mu_simulada=mean(avg[idx]),z_media=zmu,razon_var=ratio,
      eam=mean(eam[idx]),cota_inf=mean(li[idx]),cota_sup=mean(ls[idx]),ee_mc=se,
      ee_mc_directo=sqrt(sum(varerr[idx])/NREP)/L)
  }))
  stopifnot(cambios==0,respaldos==0)
  datos <- list(fase=fase,claves=key(d),mecanismo=tipo,tasa=e,semilla=semilla,reps=NREP,
                eam=eam,mu=avg,mu_var=vari,mc=mc,cambios=cambios,respaldos=respaldos,control=controles)
  arch <- file.path("resultados",sprintf("%s_%02d.rds",tipo,round(100*e)))
  saveRDS(datos,paste0(arch,".tmp"),version=3)
  stopifnot(file.rename(paste0(arch,".tmp"),arch))
  cat(tipo, e, "EAM", mean(eam),"EE MC",controles$ee_mc[1], "s", (proc.time()-inicio)[3],"\n")
  flush(stdout())
}
for(tipo in if(dependencia) orden[4:5] else orden[1:3]){
 for(e in c(.05,.10,.20)) simular(tipo,e)
}
