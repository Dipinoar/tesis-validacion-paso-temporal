# Resúmenes emparejados por red. Los intervalos son descriptivos, sin ajuste múltiple.
options(stringsAsFactors=FALSE,digits=15,scipen=15)
test <- "--prueba" %in% commandArgs(TRUE)
base <- if(test) "../../tmp/obs_run/test" else "."
dato <- function(x) file.path(base,"datos",x)
dest <- function(x) file.path(base,"resultados",x)
obj <- readRDS(dest("medias.rds"))
d <- read.csv(dato("referencias.csv"))
c0 <- read.csv(dato("conteos.csv"))
cl <- function(d) paste(d$grafo,d$l,d$m_ppm,sep="/")
d <- d[match(obj$keys,cl(d)),]
c0 <- c0[match(obj$keys,cl(c0)),]
stopifnot(identical(cl(d),obj$keys), identical(cl(c0),obj$keys))
eam_b <- abs(d$p-d$delta)
eam_f <- abs(d$p_estimada-d$delta)
stopifnot(max(abs(eam_b-d$error_original))<1e-9,max(abs(eam_f-d$error_estimada))<1e-9)
if(!test){
  stopifnot(abs(mean(eam_b)-2.6504213116513)<1e-10,
            abs(mean(eam_f)-1.65939234795929)<1e-10, obj$n==14400, obj$reps==1000)
  teor <- read.csv(dest("verificacion_teorica.csv"))
}
ee <- function(x) sd(x)/sqrt(length(x))
tabla <- list()
comparar <- list()
redes <- list()
desgloses <- list()
decision <- d[,c("grafo","l","m_ppm","s_pct","mezcla_pct","p","delta","error_original","error_estimada")]
for(g in 1:2){
  grupo <- obj$grupos[g]
  for(k in seq_along(obj$tasas)){
    t <- obj$tasas[k]
    interv <- obj$eam[,k,g]
    est <- obj$mu[,k,g]
    cal <- obj$cal[,k,g]
    if(t==0) stopifnot(max(abs(est-c0[[paste0("x_",grupo)]]/c0[[paste0("t_",grupo)]]))<1e-10)
    suf <- paste0(grupo,"_",round(1000*t))
    decision[[paste0("mu_",suf)]] <- est
    decision[[paste0("eam_",suf)]] <- interv
    decision[[paste0("cal_",suf)]] <- cal
    # Medias dentro de red, tras promediar sobre errores de encuesta.
    mat <- cbind(basico=eam_b,completo=eam_f,intermedio=interv,calibrado=cal,
                 mu=est,fallos=obj$fallos[,k,g],D_menos_todos=obj$eam[,k,1]-obj$eam[,k,2])
    matred <- rowsum(mat,d$grafo)/8
    id <- rownames(matred)
    mix <- d$mezcla_pct[match(id,d$grafo)]
    redes[[suf]] <- data.frame(grafo=id,mezcla=mix,grupo=grupo,tasa=t,matred)
    for(h in 1:4){
      m <- obj$mezclas[h]
      i <- m==0|mix==m
      a <- matred[i,,drop=FALSE]
      n <- nrow(a)
      if(n<2) next
      B <- mean(a[,"basico"])
      F <- mean(a[,"completo"])
      I <- mean(a[,"intermedio"])
      C <- mean(a[,"calibrado"])
      u <- mean(a[,"mu"])
      ruido <- obj$E_mc[,k,g,h]
      ru_mu <- obj$mu_mc[,k,g,h]
      errmc <- ee(ruido)
      stopifnot(abs(mean(ruido)-I)<1e-10,abs(mean(ru_mu)-u)<1e-10,
                abs(mean(obj$cal_mc[,k,g,h])-C)<1e-10)
      if(!test) {
        z <- subset(teor,grupo==obj$grupos[g]&tasa==t&mezcla==m)
        stopifnot(nrow(z)==1L,I>=z$mae_min-6*errmc-1e-10, I<=z$mae_max+6*errmc+1e-10,
                  abs(u-z$mu_esperada)<6*ee(ru_mu)+1e-10)
      }
      # IC95 de diferencias de errores y de la reducción relativa (método delta).
      q <- qt(.975,n-1)
      gain <- a[,"basico"]-a[,"intermedio"]
      diff <- a[,"intermedio"]-a[,"completo"]
      cmp <- a[,"D_menos_todos"]
      gan <- mean(gain)
      dif <- mean(diff)
      gse <- ee(gain)
      dse <- ee(diff)
      mejora <- 100*(1-I/B)
      ee_pct <- ee(100*(I*a[,"basico"]/B^2-a[,"intermedio"]/B))
      objetivo <- mean(mix[i])/100
      # Solo tiene sentido hablar de porcentaje conservado si la referencia mejora.
      proc <- if (B>F) 100*(B-I)/(B-F) else NA_real_
      dato1 <- data.frame(grupo=grupo,mezcla=m,tasa=t,redes=n,decisiones=n*8,
         repeticiones=if(t==0) 1L else obj$reps,basico=B,completo=F,intermedio=I,
         ganancia=gan,li_ganancia=gan-q*gse,ls_ganancia=gan+q*gse,
         mejora_pct=mejora,li_pct=mejora-q*ee_pct,ls_pct=mejora+q*ee_pct,
         diferencia_completo=dif,li_diferencia=dif-q*dse,ls_diferencia=dif+q*dse,
         conserva_pct=proc,mu_objetivo=objetivo,mu_reportada=u,sesgo_pp=100*(u-objetivo),
         error_realizado=mean(a[,"fallos"]),ee_mc=errmc,ee_mc_mu=ee(ru_mu),
         eam_corregido=C,mejora_corregida_pct=100*(1-C/B),ee_mc_corregido=ee(obj$cal_mc[,k,g,h]))
      tabla[[length(tabla)+1L]] <- dato1
      if(g==1L){
        comparar[[length(comparar)+1L]] <- data.frame(mezcla=m,tasa=t,
            D_menos_todos=mean(cmp),LI=mean(cmp)-q*ee(cmp),LS=mean(cmp)+q*ee(cmp),
            ee_mc=ee(ruido-obj$E_mc[,k,2,h]))
      }
    }
    des <- aggregate(cbind(basico=eam_b,completo=eam_f,intermedio=interv,corregido=cal) ~
                     m_ppm+s_pct+mezcla_pct,data=d,FUN=mean)
    desgloses[[suf]] <- data.frame(grupo=grupo,tasa=t,des)
  }
}
writeout <- function(z,path) write.csv(z,dest(path),row.names=FALSE,quote=FALSE,na="")
res <- do.call(rbind,tabla)
writeout(res,"resumen.csv")
writeout(do.call(rbind,comparar),"comparacion_grupos.csv")
writeout(do.call(rbind,desgloses),"por_cuota.csv")
writeout(do.call(rbind,redes),"medias_red.csv")
salida <- gzfile(dest("medias_decision.csv.gz"),"wt")
write.csv(decision,salida,row.names=FALSE,quote=FALSE)
close(salida)
writeout(data.frame(grupo=rep(obj$grupos,each=length(obj$tasas)),tasa=rep(obj$tasas,2),
                   cambios=as.vector(obj$cambios),respaldos=as.vector(obj$respaldo),
                   respaldos_corregido=as.vector(obj$cal_resto)),"control.csv")
writeout(data.frame(grupo=c("D","todos"),personas_promedio=c(mean(c0$n_D),mean(c0$n_todos)),
  contactos_promedio=c(mean(c0$t_D),mean(c0$t_todos)),min_contactos=c(min(c0$t_D),min(c0$t_todos)),
  max_contactos=c(max(c0$t_D),max(c0$t_todos))),"cobertura.csv")
stopifnot(max(abs(res$error_realizado-res$tasa))<if(test) .001 else .0001,all(obj$cambios==0))
print(res[res$mezcla==0,c("grupo","tasa","basico","completo","intermedio","mejora_pct","eam_corregido","ee_mc")],digits=6,row.names=FALSE)
cat("Simulación",obj$version,"· semilla",obj$seed,"· repeticiones",obj$reps,"\n")
