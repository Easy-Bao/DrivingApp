package http

import (
	"net/http"

	adminapp "github.com/Easy-Bao/DrivingApp/server/internal/modules/admin/app"
	"github.com/Easy-Bao/DrivingApp/server/internal/platform/httpx/response"
)

type Services struct {
	Stats         *adminapp.StatsService
	Accounts      *adminapp.AccountService
	Overview      *adminapp.OverviewService
	Documents     *adminapp.DocumentService
	Applications  *adminapp.ApplicationService
	Users         *adminapp.UserService
	Trips         *adminapp.TripService
	Safety        *adminapp.SafetyService
	Payments      *adminapp.PaymentService
	Reviews       *adminapp.ReviewService
	Reports       *adminapp.ReportService
	Pricing       *adminapp.PricingService
	Operators     *adminapp.OperatorService
	Setup         *adminapp.SetupService
	Announcements *adminapp.AnnouncementService
	LostItems     *adminapp.LostItemService
}

type Handler struct {
	service       *adminapp.StatsService
	accounts      *adminapp.AccountService
	overview      *adminapp.OverviewService
	documents     *adminapp.DocumentService
	applications  *adminapp.ApplicationService
	users         *adminapp.UserService
	trips         *adminapp.TripService
	safety        *adminapp.SafetyService
	payments      *adminapp.PaymentService
	reviews       *adminapp.ReviewService
	reports       *adminapp.ReportService
	pricing       *adminapp.PricingService
	operators     *adminapp.OperatorService
	setup         *adminapp.SetupService
	announcements *adminapp.AnnouncementService
	lostItems     *adminapp.LostItemService
}

func NewHandler(services Services) *Handler {
	return &Handler{
		service:       services.Stats,
		accounts:      services.Accounts,
		overview:      services.Overview,
		documents:     services.Documents,
		applications:  services.Applications,
		users:         services.Users,
		trips:         services.Trips,
		safety:        services.Safety,
		payments:      services.Payments,
		reviews:       services.Reviews,
		reports:       services.Reports,
		pricing:       services.Pricing,
		operators:     services.Operators,
		setup:         services.Setup,
		announcements: services.Announcements,
		lostItems:     services.LostItems,
	}
}

func (handler *Handler) Stats(w http.ResponseWriter, r *http.Request) {
	if handler == nil || handler.service == nil {
		response.Error(w, http.StatusInternalServerError, "Dashboard statistics are temporarily unavailable.")
		return
	}
	stats, err := handler.service.Stats(r.Context())
	if err != nil {
		response.Error(w, http.StatusInternalServerError, "Dashboard statistics are temporarily unavailable.")
		return
	}
	response.JSON(w, http.StatusOK, statsResponseFromDomain(stats))
}
