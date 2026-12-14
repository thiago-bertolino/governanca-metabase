from datetime import datetime

from airflow import DAG
from airflow.providers.common.sql.operators.sql import SQLExecuteQueryOperator

with DAG(
    dag_id="arquivar_dashboards_inativos_metabase",
    description="Arquiva os dashboards do Metabase sem uso, de teste ou com poucos cards",
    start_date=datetime(2026, 1, 1),
    schedule="0 0 1 * *",
    catchup=False,
    max_active_runs=1,
    default_args={"owner": "airflow", "depends_on_past": False, "retries": 1},
    params={
        "meses_inatividade": 3,
        "maximo_cards": 1,
        "collection_arquivados": 69,
    },
    tags=["metabase", "governanca"],
) as dag:

    arquivar_dashboards = SQLExecuteQueryOperator(
        task_id="arquivar_dashboards_inativos",
        conn_id="metabase_postgres",
        sql="sql/arquivar_dashboards_inativos.sql",
    )
