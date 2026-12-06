-- Driver lookups now read the stored rating instead of averaging reviews on
-- every request, so bring any rating that drifted before reviews locked the
-- profile back to the exact average.
UPDATE driver_profiles AS profile
SET rating = review_average.rating,
    updated_at = CURRENT_TIMESTAMP
FROM (
    SELECT driver_id, AVG(rating) AS rating
    FROM reviews
    GROUP BY driver_id
) AS review_average
WHERE review_average.driver_id = profile.user_id
  AND profile.rating IS DISTINCT FROM review_average.rating;
