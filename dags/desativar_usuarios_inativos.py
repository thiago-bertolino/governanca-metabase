from datetime import datetime

from airflow import DAG
from airflow.providers.common.sql.operators.sql import SQLExecuteQueryOperator

with DAG(
    dag_id="desativar_usuarios_inativos_metabase",
    description="Desativa os usuários do Metabase sem login nos últimos meses",
    start_date=datetime(2026, 1, 1),
    schedule="0 0 1 * *",
    catchup=False,
    max_active_runs=1,
    default_args={"owner": "airflow", "depends_on_past": False, "retries": 1},
    params={
        "meses_inatividade": 3,
        "usuarios_protegidos": [1],
    },
    tags=["metabase", "governanca"],
) as dag:

    desativar_usuarios = SQLExecuteQueryOperator(
        task_id="desativar_usuarios_inativos",
        conn_id="metabase_postgres",
        sql="sql/desativar_usuarios_inativos.sql",
    )
