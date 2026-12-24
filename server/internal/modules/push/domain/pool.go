package domain

import "time"

type PoolQuery struct {
	ExcludeDriverID  int
	OnlineSince      time.Time
	MinCreditBalance int64
	PassengerCount   int
	SeatLimit        int
	Limit            int
}
