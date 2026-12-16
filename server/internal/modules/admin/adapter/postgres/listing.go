package postgres

import (
	"github.com/Easy-Bao/DrivingApp/server/internal/modules/admin/domain"
	"github.com/jackc/pgx/v5/pgtype"
)

func listCursorParams(query domain.ListQuery) (pgtype.Timestamptz, pgtype.Int8) {
	if query.After == nil {
		return pgtype.Timestamptz{}, pgtype.Int8{}
	}
	return pgtype.Timestamptz{Time: query.After.At, Valid: true},
		pgtype.Int8{Int64: query.After.ID, Valid: true}
}
