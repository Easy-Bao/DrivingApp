-- name: GetRideReviewContext :one
SELECT id, passenger_id, driver_id, status
FROM rides
WHERE id = sqlc.arg('ride_id')
LIMIT 1;

-- name: ListDriverReviews :many
SELECT
    review.id,
    review.ride_id,
    review.driver_id,
    review.passenger_id,
    CASE
        WHEN NULLIF(BTRIM(review.passenger_name), '') IS NOT NULL THEN review.passenger_name
        ELSE COALESCE(NULLIF(BTRIM(passenger_profile.name), ''), BTRIM(user_account.name), '')
    END::text AS passenger_name,
    review.rating,
    review.comment,
    review.created_at,
    (moderation.review_id IS NOT NULL)::boolean AS comment_hidden
FROM reviews AS review
LEFT JOIN users AS user_account ON user_account.id = review.passenger_id
LEFT JOIN passenger_profiles AS passenger_profile ON passenger_profile.user_id = review.passenger_id
LEFT JOIN review_moderations AS moderation ON moderation.review_id = review.id
WHERE review.driver_id = sqlc.arg('driver_id')
AND (sqlc.narg('before_created_at')::timestamptz IS NULL
       OR (review.created_at, review.id) < (sqlc.narg('before_created_at')::timestamptz, sqlc.arg('before_id')::int))
ORDER BY review.created_at DESC, review.id DESC
OFFSET sqlc.arg('offset')::int
LIMIT sqlc.arg('limit')::int;

-- name: GetPassengerName :one
SELECT COALESCE(
    NULLIF(BTRIM(passenger_profile.name), ''),
    BTRIM(user_account.name),
    ''
)::text AS name
FROM users AS user_account
LEFT JOIN passenger_profiles AS passenger_profile ON passenger_profile.user_id = user_account.id
WHERE user_account.id = sqlc.arg('passenger_id');

-- name: GetReviewByRide :one
SELECT id, ride_id, driver_id, passenger_id, passenger_name, rating, comment, created_at
FROM reviews
WHERE ride_id = sqlc.arg('ride_id')
LIMIT 1;

-- name: GetDriverReviewByRideAndPassenger :one
SELECT id, ride_id, driver_id, passenger_id, passenger_name, rating, comment, created_at
FROM reviews
WHERE ride_id = sqlc.arg('ride_id')
  AND passenger_id = sqlc.arg('passenger_id')
LIMIT 1;

-- name: CreateReview :one
INSERT INTO reviews (
    ride_id,
    driver_id,
    passenger_id,
    passenger_name,
    rating,
    comment
)
VALUES (
    sqlc.arg('ride_id'),
    sqlc.arg('driver_id'),
    sqlc.arg('passenger_id'),
    sqlc.arg('passenger_name'),
    sqlc.arg('rating'),
    sqlc.arg('comment')
)
ON CONFLICT (ride_id) WHERE ride_id IS NOT NULL DO NOTHING
RETURNING id, ride_id, driver_id, passenger_id, passenger_name, rating, comment, created_at;

-- name: LockDriverProfileForRating :exec
-- Concurrent reviews must recompute the average one at a time; the refresh
-- statement that follows takes a new snapshot that includes every review
-- committed while this lock was awaited.
SELECT user_id
FROM driver_profiles
WHERE user_id = $1
FOR UPDATE;

-- name: RefreshDriverProfileRating :exec
UPDATE driver_profiles
SET rating = COALESCE(
        (SELECT AVG(rating) FROM reviews WHERE driver_id = $1),
        0
    ),
    updated_at = CURRENT_TIMESTAMP
WHERE user_id = $1;

-- name: GetPassengerReviewByRide :one
SELECT id, ride_id, driver_id, passenger_id, rating, comment, created_at
FROM passenger_reviews
WHERE ride_id = sqlc.arg('ride_id')
LIMIT 1;

-- name: CreatePassengerReview :one
INSERT INTO passenger_reviews (
    ride_id,
    driver_id,
    passenger_id,
    rating,
    comment
)
VALUES (
    sqlc.arg('ride_id'),
    sqlc.arg('driver_id'),
    sqlc.arg('passenger_id'),
    sqlc.arg('rating'),
    sqlc.arg('comment')
)
ON CONFLICT (ride_id) DO NOTHING
RETURNING id, ride_id, driver_id, passenger_id, rating, comment, created_at;

-- name: GetPublicDriverSummary :one
SELECT
    account.is_verified,
    profile.created_at AS driving_since,
    COALESCE(rating.average, 0)::double precision AS average_rating,
    rating.total AS rating_count,
    (
        SELECT COUNT(*)
        FROM rides AS ride
        WHERE ride.driver_id = profile.user_id
          AND ride.status = 'completed'
    ) AS completed_rides
FROM driver_profiles AS profile
JOIN users AS account ON account.id = profile.user_id
CROSS JOIN LATERAL (
    SELECT AVG(review.rating) AS average, COUNT(*) AS total
    FROM reviews AS review
    WHERE review.driver_id = profile.user_id
) AS rating
WHERE profile.user_id = sqlc.arg('driver_id')
  AND account.role = 'driver'
  AND account.account_status = 'active';
