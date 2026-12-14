TRUNCATE limpeza_questions_metabase;

INSERT INTO limpeza_questions_metabase (
    question_id,
    question_name,
    question_link,
    created_date,
    last_updated_date,
    last_months_total,
    execution_total,
    disable_question
)
SELECT
    rc.id,
    rc.name,
    CONCAT('{{ params.url_metabase }}/question/', rc.id),
    DATE(rc.created_at),
    DATE(rc.updated_at),
    COALESCE(qe.last_months_total, 0),
    COALESCE(qe.execution_total, 0),
    COALESCE(qe.last_months_total, 0) = 0
        AND rc.created_at < NOW() - INTERVAL '{{ params.meses_inatividade }} months'
FROM report_card rc
LEFT JOIN (
    SELECT
        card_id,
        COUNT(*) FILTER (
            WHERE started_at >= NOW() - INTERVAL '{{ params.meses_inatividade }} months'
        ) AS last_months_total,
        COUNT(*) AS execution_total
    FROM query_execution
    WHERE card_id IS NOT NULL
    GROUP BY card_id
) qe
    ON qe.card_id = rc.id
WHERE rc.archived IS FALSE;

UPDATE report_card
SET
    archived = TRUE,
    name = CONCAT('Desativado em: ', CURRENT_DATE, ' ', name)
WHERE archived IS FALSE
  AND id IN (
      SELECT question_id
      FROM limpeza_questions_metabase
      WHERE disable_question
  );
