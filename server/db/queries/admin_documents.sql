-- name: ListAdminDriverDocuments :many
SELECT
    document.id,
    document.driver_id,
    COALESCE(NULLIF(profile.name, ''), driver.name, '')::text AS driver_name,
    driver.email AS driver_email,
    driver.phone AS driver_phone,
    COALESCE(profile.vehicle_type, '')::text AS vehicle_type,
    COALESCE(profile.plate_number, '')::text AS plate_number,
    document.document_type,
    document.status,
    document.content_type,
    document.size_bytes,
    document.created_at,
    document.reviewed_at,
    COALESCE(reviewer.name, '')::text AS reviewer_name,
    document.rejection_reason,
    document.expires_on,
    document.expiry_reminder_sent_at,
    EXISTS (
        SELECT 1
        FROM driver_documents AS newer
        WHERE newer.driver_id = document.driver_id
          AND newer.document_type = document.document_type
          AND (newer.created_at, newer.id) > (document.created_at, document.id)
    )::boolean AS replaced
FROM driver_documents AS document
JOIN users AS driver ON driver.id = document.driver_id
LEFT JOIN driver_profiles AS profile ON profile.user_id = document.driver_id
LEFT JOIN users AS reviewer ON reviewer.id = document.reviewed_by
WHERE (sqlc.arg(view)::text = 'pending' AND document.status = 'pending')
   OR (sqlc.arg(view)::text = 'rejected' AND document.status = 'rejected')
   OR (
       sqlc.arg(view)::text = 'expiring'
       AND document.status = 'approved'
       AND document.expires_on IS NOT NULL
       AND document.expires_on <= sqlc.arg(expiring_by)::date
       AND NOT EXISTS (
           SELECT 1
           FROM driver_documents AS newer
           WHERE newer.driver_id = document.driver_id
             AND newer.document_type = document.document_type
             AND (newer.created_at, newer.id) > (document.created_at, document.id)
       )
   )
ORDER BY
    CASE WHEN sqlc.arg(view)::text = 'expiring' THEN document.expires_on END ASC,
    CASE WHEN sqlc.arg(view)::text = 'rejected' THEN document.reviewed_at END DESC,
    document.created_at ASC,
    document.id ASC
LIMIT sqlc.arg(row_limit)::int;
