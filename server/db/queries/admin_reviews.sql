-- name: ListAdminReviews :many
SELECT *
FROM (
    SELECT
        'rider'::text AS kind,
        review.id,
        COALESCE(review.ride_id, 0)::int AS ride_id,
        COALESCE(ride.booking_reference, '')::text AS reference,
        review.passenger_id AS author_id,
        COALESCE(NULLIF(BTRIM(review.passenger_name), ''), NULLIF(passenger_profile.name, ''), passenger.name, '')::text AS author_name,
        review.driver_id AS subject_id,
        COALESCE(NULLIF(driver_profile.name, ''), driver.name, '')::text AS subject_name,
        review.rating,
        COALESCE(review.comment, '')::text AS comment,
        review.created_at,
        (moderation.review_id IS NOT NULL)::boolean AS hidden,
        COALESCE(moderation.reason, '')::text AS hidden_reason,
        moderation.hidden_at,
        COALESCE(moderator.name, '')::text AS hidden_by_name
    FROM reviews AS review
    LEFT JOIN rides AS ride ON ride.id = review.ride_id
    LEFT JOIN users AS passenger ON passenger.id = review.passenger_id
    LEFT JOIN passenger_profiles AS passenger_profile ON passenger_profile.user_id = review.passenger_id
    LEFT JOIN users AS driver ON driver.id = review.driver_id
    LEFT JOIN driver_profiles AS driver_profile ON driver_profile.user_id = review.driver_id
    LEFT JOIN review_moderations AS moderation ON moderation.review_id = review.id
    LEFT JOIN users AS moderator ON moderator.id = moderation.hidden_by
    UNION ALL
    SELECT
        'driver'::text AS kind,
        review.id,
        review.ride_id,
        COALESCE(ride.booking_reference, '')::text AS reference,
        review.driver_id AS author_id,
        COALESCE(NULLIF(driver_profile.name, ''), driver.name, '')::text AS author_name,
        review.passenger_id AS subject_id,
        COALESCE(NULLIF(passenger_profile.name, ''), passenger.name, '')::text AS subject_name,
        review.rating,
        COALESCE(review.comment, '')::text AS comment,
        review.created_at,
        false AS hidden,
        ''::text AS hidden_reason,
        NULL::timestamptz AS hidden_at,
        ''::text AS hidden_by_name
    FROM passenger_reviews AS review
    LEFT JOIN rides AS ride ON ride.id = review.ride_id
    LEFT JOIN users AS passenger ON passenger.id = review.passenger_id
    LEFT JOIN passenger_profiles AS passenger_profile ON passenger_profile.user_id = review.passenger_id
    LEFT JOIN users AS driver ON driver.id = review.driver_id
    LEFT JOIN driver_profiles AS driver_profile ON driver_profile.user_id = review.driver_id
) AS combined
WHERE (
      sqlc.narg(cursor_at)::timestamptz IS NULL
      OR combined.created_at < sqlc.narg(cursor_at)::timestamptz
      OR (
          combined.created_at = sqlc.narg(cursor_at)::timestamptz
          AND combined.kind > sqlc.arg(cursor_kind)::text
      )
      OR (
          combined.created_at = sqlc.narg(cursor_at)::timestamptz
          AND combined.kind = sqlc.arg(cursor_kind)::text
          AND combined.id < sqlc.narg(cursor_id)::bigint
      )
  )
  AND (
      sqlc.arg(search)::text = ''
      OR combined.author_name ILIKE sqlc.arg(search)::text
      OR combined.subject_name ILIKE sqlc.arg(search)::text
      OR combined.comment ILIKE sqlc.arg(search)::text
      OR combined.reference ILIKE sqlc.arg(search)::text
      OR combined.id = sqlc.arg(search_id)::bigint
  )
ORDER BY combined.created_at DESC, combined.kind, combined.id DESC
LIMIT sqlc.arg(row_limit)::int;

-- name: GetReviewComment :one
SELECT COALESCE(comment, '')::text AS comment
FROM reviews
WHERE id = sqlc.arg(review_id);

-- name: HideReviewComment :exec
INSERT INTO review_moderations (review_id, reason, hidden_by, hidden_at)
VALUES (sqlc.arg(review_id), sqlc.arg(reason), sqlc.narg(hidden_by), sqlc.arg(hidden_at))
ON CONFLICT (review_id) DO UPDATE
SET reason = EXCLUDED.reason,
    hidden_by = EXCLUDED.hidden_by,
    hidden_at = EXCLUDED.hidden_at;

-- name: RestoreReviewComment :execrows
DELETE FROM review_moderations
WHERE review_id = sqlc.arg(review_id);
