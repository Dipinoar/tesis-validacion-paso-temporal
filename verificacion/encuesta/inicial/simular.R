# Genera reportes de contactos externos con errores aleatorios.
# Desde la carpeta del estudio: Rscript --vanilla codigo/simular.R
# Sin dependencias adicionales a R base.
options(stringsAsFactors=FALSE, digits=15, scipen=20)
args <- commandArgs(TRUE)
test <- length(args)==1 && args[1]=="--prueba"
base <- if (test) "../../tmp/obs_run/test" else "."
ruta <- function(...) file.path(base,...)
d <- read.csv(ruta("datos/referencias.csv"))
c0 <- read.csv(ruta("datos/conteos.csv"))
clave <- function(x) paste(x$grafo,x$l,x$m_ppm,sep="/")
if(test) d <- d[clave(d) %in% clave(c0),]
d <- d[order(d$grafo,d$l,d$m_ppm), ]
stopifnot(!anyDuplicated(clave(d)), !anyDuplicated(clave(c0)), setequal(clave(d),clave(c0)))
c0 <- c0[match(clave(d),clave(c0)),]
N <- nrow(d)
stopifnot(N==nrow(c0), all(table(d$grafo)==8), all(c0$t_D>0), all(c0$t_todos>0))
if(!test) stopifnot(N==14400, length(unique(d$grafo))==1800, all(table(d$mezcla_pct)==4800))
reps <- if(test) 10L else 1000L
batch <- if(test) 5L else 20L
seed <- 8917735L
RNGkind("Mersenne-Twister","Inversion","Rejection")
set.seed(seed)
tasas <- c(0,.05,.055,.06,.075,.10,.20)
M <- length(tasas)
opciones <- c("D","todos")
W <- function() array(0,c(N,M,2))
suma_mu <- suma_eam <- suma_cal <- suma_fallos <- W()
respaldo <- cal_resto <- cambios <- array(0,c(M,2))
# En cada repetición se genera un reporte para cada decisión.
# El conjunto D es subconjunto de todos. Simular el resto por separado permite
# comparar los grupos con los mismos errores de los entrevistados compartidos.
ex <- c0$x_D
it <- c0$t_D-ex
exr <- c0$x_todos-ex
itr <- c0$t_todos-c0$x_todos-it
stopifnot(all(ex>=0), all(it>=0), all(exr>=0), all(itr>=0))
ids <- lapply(c(0,15,20,25),function(m) which(m==0|d$mezcla_pct==m))
E_mc <- mu_mc <- cal_mc <- array(NA_real_,c(reps,M,2,4))
p <- d$p
delta <- d$delta
totales <- list(c0$t_D,c0$t_todos)
base_ext <- list(ex,c0$x_todos)
start <- proc.time()
for(j in seq.int(1L,reps,by=batch)){
  idx <- j:(j+batch-1L)
  n <- N*batch
  # Aumentar la probabilidad de inversión entre quienes aún no se equivocaron.
  # Equivale a usar el mismo uniforme por mención para los distintos umbrales.
  fe <- fi <- fer <- fir <- numeric(n)
  for(k in seq_len(M)){
    if(k>1L){
      u <- (tasas[k]-tasas[k-1])/(1-tasas[k-1])
      fe  <- fe  + rbinom(n,ex -fe, u)
      fi  <- fi  + rbinom(n,it -fi, u)
      fer <- fer + rbinom(n,exr-fer,u)
      fir <- fir + rbinom(n,itr-fir,u)
    }
    for(g in 1:2){
      t <- totales[[g]]
      nerr <- if(g==1L) fe+fi else fe+fi+fer+fir
      x <- if(g==1L) ex-fe+fi else c0$x_todos-fe+fi-fer+fir
      stopifnot(all(x>=0), all(x<=t))
      mu <- x/t
      fac <- mu/.20
      respaldo[k,g] <- respaldo[k,g]+sum(x==0)
      fac[x==0] <- 1
      pred <- p*fac
      cambios[k,g] <- cambios[k,g]+sum((pred>0)!=(p>0))
      # Sensibilidad secundaria si la probabilidad de error se conoce por otra vía.
      cal <- (mu-tasas[k])/(1-2*tasas[k])
      cal_resto[k,g] <- cal_resto[k,g]+sum(cal<=0)
      cal[cal<=0] <- .20
      cal[cal>1] <- 1
      error <- matrix(abs(pred-delta),N,batch)
      error_cal <- matrix(abs(p*(cal/.20)-delta),N,batch)
      mm <- matrix(mu,N,batch)
      suma_mu[,k,g] <- suma_mu[,k,g]+rowSums(mm)
      suma_fallos[,k,g] <- suma_fallos[,k,g]+rowSums(matrix(nerr/t,N,batch))
      suma_eam[,k,g] <- suma_eam[,k,g]+rowSums(error)
      suma_cal[,k,g] <- suma_cal[,k,g]+rowSums(error_cal)
      for(h in 1:4){
        E_mc[idx,k,g,h] <- colMeans(error[ids[[h]],,drop=FALSE])
        mu_mc[idx,k,g,h] <- colMeans(mm[ids[[h]],,drop=FALSE])
        cal_mc[idx,k,g,h] <- colMeans(error_cal[ids[[h]],,drop=FALSE])
      }
    }
  }
  if(j==1L || max(idx)%%100L==0L) cat("Repeticiones",max(idx), "de",reps,"· s",round((proc.time()-start)[3],2),"\n")
}
stopifnot(all(cambios==0),all(is.finite(E_mc)))
obj <- list(n=N,reps=reps,batch=batch,seed=seed,version=R.version.string,
          keys=clave(d),tasas=tasas,grupos=opciones,mezclas=c(0,15,20,25),
          mu=suma_mu/reps,fallos=suma_fallos/reps,eam=suma_eam/reps,
          cal=suma_cal/reps,respaldo=respaldo,cal_resto=cal_resto,cambios=cambios,
          E_mc=E_mc,mu_mc=mu_mc,cal_mc=cal_mc)
saveRDS(obj,ruta("resultados/medias.rds"),version=3)
