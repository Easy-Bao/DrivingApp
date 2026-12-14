package pgutil

import (
	"errors"
	"fmt"
	"math"
	"time"

	"github.com/jackc/pgx/v5/pgconn"
	"github.com/jackc/pgx/v5/pgtype"
)

const (
	_uniqueViolationCode     = "23505"
	_foreignKeyViolationCode = "23503"
)

func ToPositiveInt32(value int, field string) (int32, error) {
	if value <= 0 || int64(value) > math.MaxInt32 {
		return 0, fmt.Errorf("%s %d is outside PostgreSQL integer range", field, value)
	}
	return int32(value), nil
}

func ToPositiveInt32s(values []int, field string) ([]int32, error) {
	result := make([]int32, 0, len(values))
	for _, value := range values {
		converted, err := ToPositiveInt32(value, field)
		if err != nil {
			return nil, err
		}
		result = append(result, converted)
	}
	return result, nil
}

func ToNonNegativeInt32(value int, field string) (int32, error) {
	if value < 0 || int64(value) > math.MaxInt32 {
		return 0, fmt.Errorf("%s %d is outside PostgreSQL integer range", field, value)
	}
	return int32(value), nil
}

func ToInt32(value int, field string) (int32, error) {
	if int64(value) < math.MinInt32 || int64(value) > math.MaxInt32 {
		return 0, fmt.Errorf("%s %d is outside PostgreSQL integer range", field, value)
	}
	return int32(value), nil
}

func ToText(value string) pgtype.Text {
	return pgtype.Text{String: value, Valid: true}
}

func ToNonEmptyText(value string) pgtype.Text {
	if value == "" {
		return pgtype.Text{}
	}
	return ToText(value)
}

func TextValue(value pgtype.Text) string {
	if !value.Valid {
		return ""
	}
	return value.String
}

func ToTimestamptz(value time.Time) pgtype.Timestamptz {
	return pgtype.Timestamptz{Time: value, Valid: true}
}

func UniqueConstraint(err error) (string, bool) {
	databaseError, ok := errors.AsType[*pgconn.PgError](err)
	if !ok || databaseError.Code != _uniqueViolationCode {
		return "", false
	}
	return databaseError.ConstraintName, true
}

func IsUniqueViolation(err error) bool {
	_, ok := UniqueConstraint(err)
	return ok
}

func IsForeignKeyViolation(err error) bool {
	databaseError, ok := errors.AsType[*pgconn.PgError](err)
	return ok && databaseError.Code == _foreignKeyViolationCode
}
