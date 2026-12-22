-- name: ListAdminLostItemReports :many
SELECT
    report.id,
    report.ride_id,
    COALESCE(ride.booking_reference, '')::text AS booking_reference,
    report.description,
    report.status,
    report.driver_note,
    report.created_at,
    report.responded_at,
    report.passenger_id,
    COALESCE(passenger.name, '')::text AS passenger_name,
    passenger.phone AS passenger_phone,
    report.driver_id,
    COALESCE(driver.name, '')::text AS driver_name,
    driver.phone AS driver_phone,
    COALESCE(ride.pickup_name, '')::text AS pickup_name,
    COALESCE(ride.dropoff_name, '')::text AS dropoff_name
FROM lost_item_reports AS report
JOIN rides AS ride ON ride.id = report.ride_id
JOIN users AS passenger ON passenger.id = report.passenger_id
JOIN users AS driver ON driver.id = report.driver_id
ORDER BY (report.status = 'pending') DESC, report.created_at DESC, report.id DESC
LIMIT sqlc.arg(row_limit)::int;
