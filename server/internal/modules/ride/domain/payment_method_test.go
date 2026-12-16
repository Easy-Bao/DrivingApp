package domain

import (
	"errors"
	"testing"
)

func TestParsePaymentMethod(t *testing.T) {
	t.Parallel()

	tests := []struct {
		name  string
		value string
		want  PaymentMethod
		err   error
	}{
		{name: "empty defaults to cash", value: "", want: PaymentMethodCash},
		{name: "cash", value: "cash", want: PaymentMethodCash},
		{name: "case and spaces", value: "  CASH ", want: PaymentMethodCash},
		{name: "unsupported provider", value: "card", err: ErrInvalidPaymentMethod},
	}
	for _, test := range tests {
		t.Run(test.name, func(t *testing.T) {
			t.Parallel()
			got, err := ParsePaymentMethod(test.value)
			if !errors.Is(err, test.err) {
				t.Fatalf("ParsePaymentMethod(%q) error = %v, want %v", test.value, err, test.err)
			}
			if got != test.want {
				t.Fatalf("ParsePaymentMethod(%q) = %q, want %q", test.value, got, test.want)
			}
		})
	}
}

func TestPaymentMethodOrCashFallsBackForUnknownValues(t *testing.T) {
	t.Parallel()

	if got := PaymentMethodOrCash("wallet"); got != PaymentMethodCash {
		t.Fatalf("PaymentMethodOrCash(wallet) = %q, want cash", got)
	}
}
