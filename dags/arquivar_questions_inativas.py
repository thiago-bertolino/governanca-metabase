from datetime import datetime

from airflow import DAG
from airflow.providers.common.sql.operators.sql import SQLExecuteQueryOperator

with DAG(
    dag_id="arquivar_questions_inativas_metabase",
    description="Arquiva as questions do Metabase sem execução nos últimos meses",
    start_date=datetime(2026, 1, 1),
    schedule="0 0 1 * *",
    catchup=False,
    max_active_runs=1,
    default_args={"owner": "airflow", "depends_on_past": False, "retries": 1},
    params={
        "meses_inatividade": 3,
        "url_metabase": "https://metabase.suaempresa.com.br",
    },
    tags=["metabase", "governanca"],
) as dag:

    criar_tabela_auditoria = SQLExecuteQueryOperator(
        task_id="criar_tabela_auditoria",
        conn_id="metabase_postgres",
        sql="sql/criar_tabela_auditoria.sql",
    )

    arquivar_questions = SQLExecuteQueryOperator(
        task_id="arquivar_questions_inativas",
        conn_id="metabase_postgres",
        sql="sql/arquivar_questions_inativas.sql",
    )

    criar_tabela_auditoria >> arquivar_questions
