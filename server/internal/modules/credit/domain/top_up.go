package domain

import (
	"crypto/rand"
	"errors"
	"strconv"
	"strings"
	"time"
	"unicode/utf8"
)

const (
	MinTopUpAmount           int64 = 50
	MaxTopUpAmount           int64 = 5000
	CreditBasePriceAmount    int64 = 70
	TopUpCommissionBPS       int64 = 2_000
	MaxPendingTopUps               = 3
	MaxPayerReferenceLength        = 64
	MaxRejectionReasonLength       = 500
	MaxBankNameLength              = 80
	MaxAccountNameLength           = 80
	MaxAccountNumberLength         = 40
	TopUpReferencePrefix           = "TU-"
	topUpReferenceAlphabet         = "23456789ABCDEFGHJKLMNPQRSTUVWXYZ"
	topUpReferenceLength           = 8
)

var (
	ErrInvalidTopUpAmount       = errors.New("top-up amount is out of range")
	ErrInvalidPayerReference    = errors.New("payer reference is invalid")
	ErrTooManyPendingTopUps     = errors.New("too many pending top-ups")
	ErrTopUpNotFound            = errors.New("top-up not found")
	ErrTopUpAlreadyReviewed     = errors.New("top-up was already reviewed")
	ErrRejectionReasonRequired  = errors.New("rejection reason is required")
	ErrRejectionReasonTooLong   = errors.New("rejection reason is too long")
	ErrInvalidTopUpStatus       = errors.New("invalid top-up status")
	ErrUnsupportedImage         = errors.New("only JPEG and PNG images are supported")
	ErrInvalidImage             = errors.New("image is empty or too large")
	ErrPaymentDetailsMissing    = errors.New("top-up payment details are not set up")
	ErrInvalidPaymentDetails    = errors.New("payment details are invalid")
	ErrPaymentQRCodeRequired    = errors.New("a payment QR code is required")
	ErrTopUpReferenceExhausted  = errors.New("could not allocate a top-up reference")
	ErrProofUnavailable         = errors.New("top-up proof is unavailable")
	ErrPaymentQRCodeUnavailable = errors.New("payment QR code is unavailable")
)

type TopUpStatus string

const (
	TopUpPending  TopUpStatus = "pending"
	TopUpApproved TopUpStatus = "approved"
	TopUpRejected TopUpStatus = "rejected"
	TopUpAll      TopUpStatus = "all"
)

func ParseTopUpStatusFilter(raw string) (TopUpStatus, error) {
	switch status := TopUpStatus(strings.ToLower(strings.TrimSpace(raw))); status {
	case "":
		return TopUpPending, nil
	case TopUpPending, TopUpApproved, TopUpRejected, TopUpAll:
		return status, nil
	default:
		return "", ErrInvalidTopUpStatus
	}
}

type PaymentMethod string

const PaymentMethodBankQR PaymentMethod = "bank_qr"

type TopUpPrice struct {
	BaseAmount       int64
	CommissionAmount int64
	TotalAmount      int64
}

func PriceTopUp(credits int64) TopUpPrice {
	base := credits * CreditBasePriceAmount
	commission := base * TopUpCommissionBPS / 10_000
	return TopUpPrice{BaseAmount: base, CommissionAmount: commission, TotalAmount: base + commission}
}

type TopUp struct {
	ID               int64
	Reference        string
	DriverID         int
	Amount           int64
	PriceAmount      int64
	CommissionAmount int64
	PaymentMethod    PaymentMethod
	PayerReference   string
	ProofStorageKey  string
	ProofContentType string
	Status           TopUpStatus
	RejectionReason  string
	ReviewedAt       *time.Time
	CreatedAt        time.Time
	DriverName       string
	DriverPhone      string
	DriverBalance    int64
	ReviewerName     string
}

type TopUpRequest struct {
	DriverID       int
	Amount         int64
	PayerReference string
}

func NewTopUpRequest(driverID int, amount int64, rawPayerReference string) (TopUpRequest, error) {
	if driverID <= 0 {
		return TopUpRequest{}, ErrInvalidEntry
	}
	if amount < MinTopUpAmount || amount > MaxTopUpAmount {
		return TopUpRequest{}, ErrInvalidTopUpAmount
	}
	payerReference := strings.Join(strings.Fields(rawPayerReference), " ")
	if utf8.RuneCountInString(payerReference) > MaxPayerReferenceLength || hasControl(payerReference) {
		return TopUpRequest{}, ErrInvalidPayerReference
	}
	return TopUpRequest{DriverID: driverID, Amount: amount, PayerReference: payerReference}, nil
}

type TopUpDecision struct {
	Status TopUpStatus
	Reason string
}

func ApproveTopUp() TopUpDecision {
	return TopUpDecision{Status: TopUpApproved}
}

func RejectTopUp(rawReason string) (TopUpDecision, error) {
	reason := strings.TrimSpace(rawReason)
	if reason == "" {
		return TopUpDecision{}, ErrRejectionReasonRequired
	}
	if utf8.RuneCountInString(reason) > MaxRejectionReasonLength {
		return TopUpDecision{}, ErrRejectionReasonTooLong
	}
	return TopUpDecision{Status: TopUpRejected, Reason: reason}, nil
}

func TopUpReviewNotice(topUp TopUp, decision TopUpDecision) (string, string) {
	if decision.Status == TopUpApproved {
		return "Top up approved",
			strconv.FormatInt(topUp.Amount, 10) + " credits were added for top up " + topUp.Reference + "."
	}
	return "Top up not approved",
		"Top up " + topUp.Reference + " was not approved: " + decision.Reason
}

func NewTopUpReference() (string, error) {
	var random [topUpReferenceLength]byte
	if _, err := rand.Read(random[:]); err != nil {
		return "", err
	}
	reference := []byte(TopUpReferencePrefix)
	for _, value := range random {
		reference = append(reference, topUpReferenceAlphabet[int(value)%len(topUpReferenceAlphabet)])
	}
	return string(reference), nil
}

type PaymentDetails struct {
	BankName      string
	AccountName   string
	AccountNumber string
	QRStorageKey  string
	QRContentType string
	UpdatedAt     time.Time
	UpdatedByName string
}

type PaymentDetailsInput struct {
	BankName      string
	AccountName   string
	AccountNumber string
}

func NewPaymentDetailsInput(bankName, accountName, accountNumber string) (PaymentDetailsInput, error) {
	input := PaymentDetailsInput{
		BankName:      strings.Join(strings.Fields(bankName), " "),
		AccountName:   strings.Join(strings.Fields(accountName), " "),
		AccountNumber: strings.Join(strings.Fields(accountNumber), " "),
	}
	valid := validLabel(input.BankName, MaxBankNameLength) &&
		validLabel(input.AccountName, MaxAccountNameLength) &&
		validLabel(input.AccountNumber, MaxAccountNumberLength)
	if !valid {
		return PaymentDetailsInput{}, ErrInvalidPaymentDetails
	}
	return input, nil
}

func validLabel(value string, maxLength int) bool {
	length := utf8.RuneCountInString(value)
	return length > 0 && length <= maxLength && !hasControl(value)
}

func hasControl(value string) bool {
	return strings.ContainsFunc(value, func(character rune) bool {
		return character < 0x20 || character == 0x7f
	})
}

func AllowedImageType(contentType string) bool {
	return contentType == "image/jpeg" || contentType == "image/png"
}
