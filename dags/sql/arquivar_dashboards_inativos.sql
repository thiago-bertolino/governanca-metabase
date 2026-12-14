UPDATE report_dashboard
SET
    archived = TRUE,
    collection_id = {{ params.collection_arquivados }}
WHERE archived IS FALSE
  AND id IN (
      SELECT rd.id
      FROM report_dashboard rd
      LEFT JOIN (
          SELECT
              dashboard_id,
              COUNT(card_id) AS n_card
          FROM report_dashboardcard
          GROUP BY dashboard_id
      ) rdc
          ON rdc.dashboard_id = rd.id
      LEFT JOIN (
          SELECT
              model_id,
              MAX(timestamp) AS last_used
          FROM view_log
          WHERE model = 'dashboard'
          GROUP BY model_id
      ) u
          ON u.model_id = rd.id
      WHERE rd.archived IS FALSE
        AND rd.created_at < NOW() - INTERVAL '{{ params.meses_inatividade }} months'
        AND (
            COALESCE(rdc.n_card, 0) <= {{ params.maximo_cards }}
            OR rd.name ILIKE '%teste%'
            OR COALESCE(u.last_used, rd.created_at) < NOW() - INTERVAL '{{ params.meses_inatividade }} months'
        )
  );
