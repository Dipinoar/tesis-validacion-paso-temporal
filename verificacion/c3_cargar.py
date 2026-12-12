"""Carga independiente de los desenlaces crudos de la campaña de nominación (960 grafos)."""
import glob, os, sys
import pandas as pd

from rutas import NOMINACION as BASE, INTERMEDIOS
COLS = ["graph_id", "profile_id", "N", "l", "d", "policy", "arm_id", "m_ppm", "q_ppm",
        "intercommunity_infections", "susceptible_to_infectious", "ever_infected",
        "selected_unique_nodes", "logical_alias_of", "mode", "extinct", "reached_communities",
        "time_step", "final_horizon_step"]

def main():
    files = sorted(glob.glob(os.path.join(BASE, "graph_*", "outcomes.parquet")))
    print("archivos", len(files))
    parts = [pd.read_parquet(f, columns=COLS) for f in files]
    df = pd.concat(parts, ignore_index=True)
    print(df.shape)
    print(df["policy"].value_counts().to_string())
    print(df["mode"].value_counts().to_string())
    print("time_step", df["time_step"].unique(), "H steps", df["final_horizon_step"].unique())
    df.to_parquet(INTERMEDIOS / "c3_outcomes.parquet")

if __name__ == "__main__":
    main()
