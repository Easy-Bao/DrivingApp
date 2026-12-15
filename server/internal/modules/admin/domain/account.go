package domain

import "errors"

var ErrAccountNotFound = errors.New("admin account not found")

type Account struct {
	ID     int
	Name   string
	Email  string
	Role   string
	Status string
}
