-- name: ListAdminDriverApplicants :many
SELECT
    driver.id,
    COALESCE(NULLIF(profile.name, ''), driver.name, '')::text AS name,
    driver.email,
    driver.phone,
    driver.is_verified,
    driver.account_status,
    driver.created_at,
    COALESCE(profile.vehicle_type, '')::text AS vehicle_type,
    COALESCE(profile.plate_number, '')::text AS plate_number
FROM users AS driver
LEFT JOIN driver_profiles AS profile ON profile.user_id = driver.id
WHERE driver.role = 'driver'
  AND driver.account_status <> 'deleted'
  AND (sqlc.narg(driver_id)::int IS NULL OR driver.id = sqlc.narg(driver_id)::int)
ORDER BY driver.is_verified ASC, driver.created_at DESC, driver.id DESC
LIMIT sqlc.arg(row_limit)::int;

-- name: ListLatestDriverDocumentsForDrivers :many
SELECT DISTINCT ON (document.driver_id, document.document_type)
    document.id,
    document.driver_id,
    document.document_type,
    document.status,
    document.content_type,
    document.created_at,
    document.rejection_reason,
    document.expires_on
FROM driver_documents AS document
WHERE document.driver_id = ANY(sqlc.arg(driver_ids)::int[])
ORDER BY document.driver_id, document.document_type, document.created_at DESC, document.id DESC;
