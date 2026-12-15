package http

type ReviewRequest struct {
	Status    string `json:"status"`
	Reason    string `json:"reason"`
	ExpiresOn string `json:"expires_on"`
}
