UPDATE core_user
SET is_active = FALSE
WHERE is_active IS TRUE
  AND COALESCE(last_login, date_joined) < NOW() - INTERVAL '{{ params.meses_inatividade }} months'
  AND NOT (id = ANY(ARRAY{{ params.usuarios_protegidos }}::INTEGER[]));

UPDATE core_user
SET is_superuser = FALSE
WHERE is_active IS FALSE
  AND is_superuser IS TRUE;
