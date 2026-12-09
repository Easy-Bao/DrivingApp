package domain

import (
	"errors"
	"testing"
)

func TestParseFareDiscountAcceptsDeclaredCategories(t *testing.T) {
	cases := map[string]FareDiscount{
		"":         FareDiscountNone,
		"student":  FareDiscountStudent,
		" Senior ": FareDiscountSenior,
		"PWD":      FareDiscountPWD,
	}
	for input, want := range cases {
		got, err := ParseFareDiscount(input)
		if err != nil || got != want {
			t.Errorf("ParseFareDiscount(%q) = %q, %v; want %q", input, got, err, want)
		}
	}
	if _, err := ParseFareDiscount("vip"); !errors.Is(err, ErrInvalidFareDiscount) {
		t.Fatalf("ParseFareDiscount(vip) error = %v, want ErrInvalidFareDiscount", err)
	}
	if FareDiscountNone.Applies() || !FareDiscountPWD.Applies() {
		t.Fatal("only a declared category should apply the discount")
	}
}
