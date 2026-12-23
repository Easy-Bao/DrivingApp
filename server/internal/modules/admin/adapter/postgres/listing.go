package postgres

import (
	"github.com/Easy-Bao/DrivingApp/server/internal/modules/admin/domain"
	"github.com/Easy-Bao/DrivingApp/server/internal/platform/database/pgutil"
	"github.com/jackc/pgx/v5/pgtype"
)

func listCursorParams(query domain.ListQuery) (pgtype.Timestamptz, pgtype.Int8) {
	if query.After == nil {
		return pgtype.Timestamptz{}, pgtype.Int8{}
	}
	return pgutil.ToTimestamptz(query.After.At),
		pgtype.Int8{Int64: query.After.ID, Valid: true}
}

func listCursorRank(query domain.ListQuery) int32 {
	if query.After == nil {
		return 0
	}
	return int32(query.After.Rank())
}

func clampRowLimit(limit, ceiling int) int32 {
	if limit <= 0 {
		return 0
	}
	if ceiling > 0 && limit > ceiling {
		limit = ceiling
	}
	return int32(limit)
}

func optionalAdminID(adminID int) (pgtype.Int4, error) {
	if adminID <= 0 {
		return pgtype.Int4{}, nil
	}
	dbAdminID, err := pgutil.ToPositiveInt32(adminID, "admin id")
	if err != nil {
		return pgtype.Int4{}, err
	}
	return pgtype.Int4{Int32: dbAdminID, Valid: true}, nil
}
