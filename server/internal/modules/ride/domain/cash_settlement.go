package domain

type CashOutcome string

const (
	CashOutcomePaid     CashOutcome = "paid"
	CashOutcomePartial  CashOutcome = "partial"
	CashOutcomeRefused  CashOutcome = "refused"
	CashOutcomeUnpaid   CashOutcome = "unpaid"
	CashOutcomeDisputed CashOutcome = "disputed"
)

type CashSettlementRequest struct {
	RideID         int
	DriverID       int
	ReceivedAmount int64
	ChangeAmount   int64
	Outcome        CashOutcome
}

type CashSettlement struct {
	Outcome         CashOutcome
	ReceivedAmount  int64
	ChangeAmount    int64
	CollectedAmount int64
	PaymentStatus   string
	Snapshot        SettlementSnapshot
}

func NewCashSettlement(
	fareAmount int64,
	receivedAmount int64,
	changeAmount int64,
	outcome CashOutcome,
	commissionBPS int64,
) (CashSettlement, error) {
	if fareAmount <= 0 || receivedAmount < 0 || changeAmount < 0 || changeAmount > receivedAmount {
		return CashSettlement{}, ErrInvalidSettlement
	}
	collectedAmount := receivedAmount - changeAmount
	switch outcome {
	case CashOutcomePaid:
		if collectedAmount != fareAmount {
			return CashSettlement{}, ErrInvalidSettlement
		}
	case CashOutcomePartial:
		if collectedAmount <= 0 || collectedAmount >= fareAmount || changeAmount != 0 {
			return CashSettlement{}, ErrInvalidSettlement
		}
	case CashOutcomeRefused, CashOutcomeUnpaid:
		if receivedAmount != 0 || changeAmount != 0 {
			return CashSettlement{}, ErrInvalidSettlement
		}
	default:
		return CashSettlement{}, ErrInvalidSettlement
	}

	snapshot := SettlementSnapshot{}
	if collectedAmount > 0 {
		var err error
		snapshot, err = NewSettlementSnapshot(collectedAmount, commissionBPS)
		if err != nil {
			return CashSettlement{}, err
		}
	}
	paymentStatus := "unpaid"
	if outcome == CashOutcomePaid {
		paymentStatus = "paid"
	}
	return CashSettlement{
		Outcome:         outcome,
		ReceivedAmount:  receivedAmount,
		ChangeAmount:    changeAmount,
		CollectedAmount: collectedAmount,
		PaymentStatus:   paymentStatus,
		Snapshot:        snapshot,
	}, nil
}
