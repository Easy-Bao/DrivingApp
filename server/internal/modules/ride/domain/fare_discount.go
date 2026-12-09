package domain

import (
	"errors"
	"strings"
)

var ErrInvalidFareDiscount = errors.New("invalid fare discount")

type FareDiscount string

const (
	FareDiscountNone    FareDiscount = ""
	FareDiscountStudent FareDiscount = "student"
	FareDiscountSenior  FareDiscount = "senior"
	FareDiscountPWD     FareDiscount = "pwd"
)

func ParseFareDiscount(value string) (FareDiscount, error) {
	switch discount := FareDiscount(strings.ToLower(strings.TrimSpace(value))); discount {
	case FareDiscountNone, FareDiscountStudent, FareDiscountSenior, FareDiscountPWD:
		return discount, nil
	default:
		return FareDiscountNone, ErrInvalidFareDiscount
	}
}

func (discount FareDiscount) Applies() bool {
	return discount != FareDiscountNone
}
