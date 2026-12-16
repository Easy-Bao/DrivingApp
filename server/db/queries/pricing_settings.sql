-- name: GetPricingSettings :one
SELECT
    settings.config,
    settings.updated_at,
    COALESCE(editor.name, '')::text AS updated_by_name
FROM pricing_settings AS settings
LEFT JOIN users AS editor ON editor.id = settings.updated_by
WHERE settings.id = 1;

-- name: SavePricingSettings :one
INSERT INTO pricing_settings (id, config, updated_by, updated_at)
VALUES (1, sqlc.arg(config)::jsonb, sqlc.narg(updated_by), sqlc.arg(updated_at))
ON CONFLICT (id) DO UPDATE
SET config = EXCLUDED.config,
    updated_by = EXCLUDED.updated_by,
    updated_at = EXCLUDED.updated_at
RETURNING updated_at;
