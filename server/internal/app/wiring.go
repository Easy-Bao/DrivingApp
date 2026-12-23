package app

import (
	"context"
	"log/slog"
	"time"

	adminapp "github.com/Easy-Bao/DrivingApp/server/internal/modules/admin/app"
	authapp "github.com/Easy-Bao/DrivingApp/server/internal/modules/auth/app"
	chatapplication "github.com/Easy-Bao/DrivingApp/server/internal/modules/chat/app"
	creditapplication "github.com/Easy-Bao/DrivingApp/server/internal/modules/credit/app"
	dispatchapplication "github.com/Easy-Bao/DrivingApp/server/internal/modules/dispatch/app"
	dispatchdomain "github.com/Easy-Bao/DrivingApp/server/internal/modules/dispatch/domain"
	documentapplication "github.com/Easy-Bao/DrivingApp/server/internal/modules/driver/app"
	pushapplication "github.com/Easy-Bao/DrivingApp/server/internal/modules/push/app"
	reviewapplication "github.com/Easy-Bao/DrivingApp/server/internal/modules/review/app"
	rideapplication "github.com/Easy-Bao/DrivingApp/server/internal/modules/ride/app"
	ridedomain "github.com/Easy-Bao/DrivingApp/server/internal/modules/ride/domain"
	userapplication "github.com/Easy-Bao/DrivingApp/server/internal/modules/user/app"
	"github.com/Easy-Bao/DrivingApp/server/internal/platform/httpx/middleware"
	platformstorage "github.com/Easy-Bao/DrivingApp/server/internal/platform/storage"
	"github.com/go-chi/chi/v5"
	"github.com/jackc/pgx/v5/pgxpool"
	redisclient "github.com/redis/go-redis/v9"
)

type rideRuntimeStore interface {
	rideapplication.RideStore
	rideapplication.PassengerActiveRideChecker
	rideapplication.RideLifecycleStore
	rideapplication.CashSettlementStore
	rideapplication.CounterpartyReader
	rideapplication.RideHistoryReader
	rideapplication.RecentPassengerRidesReader
	rideapplication.PassengerActivityReader
	rideapplication.DriverEarningsReader
	rideapplication.DriverStatisticsReader
	rideapplication.SafetyReportStore
	rideapplication.LostItemStore
	ActiveRidesForDriver(context.Context, int) ([]ridedomain.Ride, error)
}

type dispatchRuntimeStore interface {
	dispatchapplication.BiddingStore
	dispatchapplication.DriverAvailabilityReader
	dispatchapplication.DriverRealtimeAccessReader
	ExpireAllElapsedBidSessions(context.Context, time.Time, int) ([]dispatchdomain.ExpiredBidSession, error)
}

type pushRuntimeStore interface {
	pushapplication.DeviceStore
	pushapplication.DeviceDirectory
	pushapplication.InboxOutbox
	pushapplication.InboxWriter
	pushapplication.PoolDriverDirectory
}

type authRuntimeStore interface {
	authapp.VerifiedUserStore
	authapp.EmailChangeStore
	authapp.AccountDeletionStore
}

type profileRuntimeStore interface {
	userapplication.ProfileStore
	userapplication.AvatarStore
	userapplication.NotificationStore
	IsDriverOnline(ctx context.Context, userID int, maxAge time.Duration) (bool, error)
	TouchDriverOnlineLastSeen(ctx context.Context, userID int) error
}

type httpRouterDependencies struct {
	config             Config
	postgresPool       *pgxpool.Pool
	redisClient        *redisclient.Client
	applicationLogger  *slog.Logger
	authStore          authRuntimeStore
	sessionStore       authapp.SessionStore
	rideStore          rideRuntimeStore
	dispatchStore      dispatchRuntimeStore
	pricingSource      *rideapplication.PricingSource
	reviewStore        reviewapplication.ReviewRepository
	pushStore          pushRuntimeStore
	pushDispatcher     *pushapplication.Dispatcher
	profileStore       profileRuntimeStore
	statsReader        adminapp.Store
	documentStore      documentapplication.DocumentStore
	creditStore        creditapplication.Store
	creditTopUpStore   creditapplication.TopUpStore
	chatStore          chatapplication.RoomStore
	privateObjectStore platformstorage.ObjectStore
	otpAttemptStore    middleware.CounterStore
	routeSecurity      *middleware.RouteSecurity
}

func newHTTPRouter(
	dependencies httpRouterDependencies,
) (*chi.Mux, applicationModules) {
	modules := buildApplicationModules(dependencies)
	router := registerApplicationRoutes(dependencies, modules)
	return router, modules
}
