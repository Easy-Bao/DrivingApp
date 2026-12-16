package domain

import (
	"errors"
	"strings"
)

var ErrInvalidPaymentMethod = errors.New("invalid payment method")

type PaymentMethod string

const PaymentMethodCash PaymentMethod = "cash"

func ParsePaymentMethod(value string) (PaymentMethod, error) {
	switch method := PaymentMethod(strings.ToLower(strings.TrimSpace(value))); method {
	case "":
		return PaymentMethodCash, nil
	case PaymentMethodCash:
		return method, nil
	default:
		return "", ErrInvalidPaymentMethod
	}
}

func PaymentMethodOrCash(value string) PaymentMethod {
	method, err := ParsePaymentMethod(value)
	if err != nil {
		return PaymentMethodCash
	}
	return method
}
