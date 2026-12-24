package app

import (
	"context"
	"fmt"
	"net/http"
	"strconv"

	adminapp "github.com/Easy-Bao/DrivingApp/server/internal/modules/admin/app"
	admindomain "github.com/Easy-Bao/DrivingApp/server/internal/modules/admin/domain"
	adminhttp "github.com/Easy-Bao/DrivingApp/server/internal/modules/admin/transport/http"
	"github.com/Easy-Bao/DrivingApp/server/internal/modules/auth/adapter/email"
	authgoogle "github.com/Easy-Bao/DrivingApp/server/internal/modules/auth/adapter/google"
	authredis "github.com/Easy-Bao/DrivingApp/server/internal/modules/auth/adapter/redis"
	authapp "github.com/Easy-Bao/DrivingApp/server/internal/modules/auth/app"
	authhttp "github.com/Easy-Bao/DrivingApp/server/internal/modules/auth/transport/http"
	chatredis "github.com/Easy-Bao/DrivingApp/server/internal/modules/chat/adapter/redis"
	chatapplication "github.com/Easy-Bao/DrivingApp/server/internal/modules/chat/app"
	creditapplication "github.com/Easy-Bao/DrivingApp/server/internal/modules/credit/app"
	creditdomain "github.com/Easy-Bao/DrivingApp/server/internal/modules/credit/domain"
	credithttp "github.com/Easy-Bao/DrivingApp/server/internal/modules/credit/transport/http"
	dispatchredis "github.com/Easy-Bao/DrivingApp/server/internal/modules/dispatch/adapter/redis"
	dispatchapplication "github.com/Easy-Bao/DrivingApp/server/internal/modules/dispatch/app"
	dispatchhttp "github.com/Easy-Bao/DrivingApp/server/internal/modules/dispatch/transport/http"
	dispatchwebsocket "github.com/Easy-Bao/DrivingApp/server/internal/modules/dispatch/transport/ws"
	documentapplication "github.com/Easy-Bao/DrivingApp/server/internal/modules/driver/app"
	documenthttp "github.com/Easy-Bao/DrivingApp/server/internal/modules/driver/transport/http"
	"github.com/Easy-Bao/DrivingApp/server/internal/modules/places/adapter/mapbox"
	placesredis "github.com/Easy-Bao/DrivingApp/server/internal/modules/places/adapter/redis"
	placesapplication "github.com/Easy-Bao/DrivingApp/server/internal/modules/places/app"
	placesdomain "github.com/Easy-Bao/DrivingApp/server/internal/modules/places/domain"
	pushapplication "github.com/Easy-Bao/DrivingApp/server/internal/modules/push/app"
	pushhttp "github.com/Easy-Bao/DrivingApp/server/internal/modules/push/transport/http"
	reviewapplication "github.com/Easy-Bao/DrivingApp/server/internal/modules/review/app"
	reviewhttp "github.com/Easy-Bao/DrivingApp/server/internal/modules/review/transport/http"
	rideapplication "github.com/Easy-Bao/DrivingApp/server/internal/modules/ride/app"
	ridedomain "github.com/Easy-Bao/DrivingApp/server/internal/modules/ride/domain"
	ridehttp "github.com/Easy-Bao/DrivingApp/server/internal/modules/ride/transport/http"
	ridewebsocket "github.com/Easy-Bao/DrivingApp/server/internal/modules/ride/transport/ws"
	trackingredis "github.com/Easy-Bao/DrivingApp/server/internal/modules/tracking/adapter/redis"
	trackingapplication "github.com/Easy-Bao/DrivingApp/server/internal/modules/tracking/app"
	userapplication "github.com/Easy-Bao/DrivingApp/server/internal/modules/user/app"
	userhttp "github.com/Easy-Bao/DrivingApp/server/internal/modules/user/transport/http"
	eventadapter "github.com/Easy-Bao/DrivingApp/server/internal/platform/events"
	"github.com/Easy-Bao/DrivingApp/server/internal/platform/security"
	websockethub "github.com/Easy-Bao/DrivingApp/server/internal/platform/ws"
)

const _realtimeDeliveryQueueSize = 4096

type applicationModules struct {
	verifier                  *security.TokenManager
	authRouter                *authhttp.Router
	usersRouter               *userhttp.Router
	documentRouter            *documenthttp.Router
	creditRouter              *credithttp.Router
	ridesRouter               *ridehttp.Router
	dispatchRouter            *dispatchhttp.Router
	dispatchService           *dispatchapplication.Service
	checkDriverSearches       func(context.Context) (int64, error)
	sweepDriverLocations      func(context.Context) (int64, error)
	checkDriverDocuments      func(context.Context) (int64, error)
	remindDocumentExpiries    func(context.Context) (int64, error)
	reviewRouter              *reviewhttp.Router
	pushRouter                *pushhttp.Router
	adminRouter               *adminhttp.Router
	locationService           *placesapplication.Service
	passengerRideContextQuery *rideapplication.QueryService
	trackingService           *trackingapplication.TrackingService
	chatService               *chatapplication.Service
	eventHub                  *websockethub.Hub
	eventSubscriber           *eventadapter.DistributedSubscriber
	otpDelivery               *email.AsyncSender
}

func buildApplicationModules(dependencies httpRouterDependencies) applicationModules {
	config := dependencies.config
	if dependencies.pricingSource == nil {
		dependencies.pricingSource = rideapplication.NewPricingSource(config.Pricing, nil)
	}
	redisClient := dependencies.redisClient
	applicationLogger := dependencies.applicationLogger
	authStore := dependencies.authStore
	sessionStore := dependencies.sessionStore
	rideStore := dependencies.rideStore
	profileStore := dependencies.profileStore
	statsReader := dependencies.statsReader
	documentStore := dependencies.documentStore
	privateObjectStore := dependencies.privateObjectStore
	routeSecurity := dependencies.routeSecurity

	verifier := security.NewTokenManager(config.JWTSecret).WithAccessRevocations(
		authredis.NewAccessRevocationStore(redisClient),
		applicationLogger,
	)
	adminAuthorizer := security.NewAdminAuthorizer(config.AdminUserIDs)

	registerService := authapp.NewRegisterService(authapp.RegisterDependencies{
		Repository: authStore,
		Tokens:     verifier,
		Sessions:   sessionStore,
	})
	authenticateService := authapp.NewAuthenticateService(
		authapp.AuthenticateDependencies{
			Repository: authStore,
			Tokens:     verifier,
			Sessions:   sessionStore,
		},
	).WithLogger(applicationLogger)
	emailGateway := email.NewMailGateway(config.Mail)
	// Send codes asynchronously to prevent timing-based email enumeration.
	otpDelivery := email.NewAsyncSender(emailGateway, email.WithAsyncLogger(applicationLogger))
	otpService := authapp.NewOTPService(
		authapp.OTPDependencies{
			Users:         authStore,
			EmailChanges:  authStore,
			EmailNotifier: emailGateway,
			Store:         authredis.NewOTPStore(redisClient).WithHashSecret(config.JWTSecret),
			Gateway:       otpDelivery,
			Tokens:        verifier,
			Sessions:      sessionStore,
		},
		authapp.WithPendingRegistration(
			authredis.NewPendingRegistrationStore(redisClient),
			registerService,
		),
		authapp.WithAccessRevoker(verifier),
		authapp.WithRequestLimiter(authredis.NewOTPRequestLimiter(redisClient)),
		authapp.WithAccountDeletion(authStore, privateObjectStore),
	).WithLogger(applicationLogger)
	googleSignInService := authapp.NewGoogleSignInService(authapp.GoogleSignInDependencies{
		Verifier: authgoogle.NewVerifier(config.GoogleClientIDs),
		Users:    authStore,
		Tokens:   verifier,
		Sessions: sessionStore,
	})
	authRouter := authhttp.NewRouter(
		authhttp.RouterDependencies{
			Register:      registerService,
			Authenticate:  authenticateService,
			OTP:           otpService,
			Google:        googleSignInService,
			Verifier:      verifier,
			RouteSecurity: routeSecurity,
		},
		authhttp.WithOTPAttemptStore(dependencies.otpAttemptStore),
	)

	driverLocationStore := trackingredis.NewDriverLocationStore(redisClient).
		WithTTL(config.RideLifecycle.DriverLocationMaxAge).
		WithLogger(applicationLogger)
	driverPresenceCache := trackingredis.NewDriverPresenceCache(
		redisClient,
		profileStore.IsDriverOnline,
		config.RideLifecycle.DriverLocationMaxAge,
		applicationLogger,
	)

	profileService := userapplication.NewProfileService(
		userapplication.ProfileServiceDependencies{
			Repository:    profileStore,
			Avatars:       profileStore,
			Notifications: profileStore,
			PresenceCache: driverPresenceCache,
			Locations:     driverLocationStore,
		},
		userapplication.WithContentTypeDetector(http.DetectContentType),
	)
	usersRouter := userhttp.NewRouter(
		userhttp.Dependencies{
			Service:       profileService,
			Verifier:      verifier,
			RouteSecurity: routeSecurity,
		},
	)
	operatorService := adminapp.NewOperatorService(statsReader)
	adminAudit := adminhttp.NewAuditRecorder(operatorService)
	documentService := documentapplication.NewDocumentService(
		documentapplication.DocumentServiceDependencies{
			Repository: documentStore,
			Storage:    privateObjectStore,
			Approvals:  otpDelivery,
		},
		documentapplication.WithContentTypeDetector(http.DetectContentType),
		documentapplication.WithMaxDocumentBytes(config.Security.UploadBodyLimit),
	)
	documentRouter := documenthttp.NewRouter(documenthttp.RouterDependencies{
		Service:       documentService,
		Audit:         adminAudit,
		Logger:        applicationLogger,
		Verifier:      verifier,
		Authorizer:    adminAuthorizer,
		RouteSecurity: routeSecurity,
	})

	creditRouter := credithttp.NewRouter(credithttp.Dependencies{
		Service: creditapplication.NewService(dependencies.creditStore),
		TopUps: creditapplication.NewTopUpService(
			dependencies.creditTopUpStore,
			privateObjectStore,
			http.DetectContentType,
			creditapplication.WithMaxImageBytes(min(config.Security.UploadBodyLimit, creditapplication.DefaultMaxImageBytes)),
		),
		Verifier:      verifier,
		Authorizer:    adminAuthorizer,
		RouteSecurity: routeSecurity,
		Audit:         adminAudit,
		Logger:        applicationLogger,
	})

	routingProvider := mapbox.NewRoutingProvider(config.MapboxAccessToken)
	// Fare estimates reuse the route cache warmed by passenger map requests.
	locationService := placesapplication.NewService(
		placesapplication.Dependencies{Provider: routingProvider},
		placesapplication.WithCache(placesredis.NewCache(redisClient)),
	).WithLogger(applicationLogger)
	routeCalculator := rideapplication.RouteProviderFunc(
		func(
			ctx context.Context,
			originLatitude float64,
			originLongitude float64,
			destinationLatitude float64,
			destinationLongitude float64,
		) (rideapplication.RouteMetrics, error) {
			route, err := locationService.Route(
				ctx,
				placesdomain.Coordinates{Latitude: originLatitude, Longitude: originLongitude},
				placesdomain.Coordinates{Latitude: destinationLatitude, Longitude: destinationLongitude},
				placesdomain.RouteOptions{
					Profile: placesdomain.RouteProfileDrivingTraffic,
				},
			)
			if err != nil {
				return rideapplication.RouteMetrics{}, fmt.Errorf("calculate route metrics: %w", err)
			}
			return rideapplication.RouteMetrics{DistanceKm: route.DistanceKm, DurationMinutes: route.DurationMin}, nil
		},
	)
	eventHub := websockethub.NewHub(websockethub.WithAsyncDelivery(_realtimeDeliveryQueueSize))
	assignmentProjection := dispatchapplication.NewMemoryProjection()
	eventPublisher, eventSubscriber := eventadapter.NewDistributedTransport(
		redisClient,
		assignmentProjection,
		eventHub,
	)
	eventSubscriber.WithLogger(applicationLogger)
	eventHub.SetTopicListener(eventSubscriber)
	realtimeNotifications := pushapplication.NewRealtimeNotifications(
		dependencies.pushDispatcher,
		dependencies.pushStore,
		dependencies.pushStore,
		pushapplication.RealtimeConfig{
			MinDriverCredits: creditdomain.BookingFee,
			MaxActiveRides:   ridedomain.MaxActiveRidesPerDriver,
		},
		applicationLogger,
	)
	notifyingPublisher := newPushingEventPublisher(eventPublisher, realtimeNotifications)
	rideEventPublisher := ridewebsocket.NewEventPublisher(notifyingPublisher)
	dispatchEventPublisher := dispatchwebsocket.NewEventPublisher(notifyingPublisher)
	rideAssignments := dispatchapplication.NewResolver(
		dispatchapplication.ResolverDependencies{
			Routing:       assignmentProjection,
			CachedRouting: assignmentProjection,
			Projection:    assignmentProjection,
			Authority:     dispatchapplication.NewRideLookup(rideStore),
		},
	)
	trackingService := trackingapplication.NewTrackingService(
		trackingapplication.TrackingDependencies{
			Repository: driverLocationStore,
			MaxAge:     config.RideLifecycle.DriverLocationMaxAge,
		},
		trackingapplication.WithRideAssignments(&trackingAssignmentAdapter{resolver: rideAssignments}),
		trackingapplication.WithDriverPresence(driverPresenceCache),
		trackingapplication.WithPresenceHeartbeat(trackingredis.NewPresenceHeartbeat(
			redisClient,
			profileStore.TouchDriverOnlineLastSeen,
			0,
			applicationLogger,
		)),
		trackingapplication.WithEventPublisher(eventPublisher),
		trackingapplication.WithLogger(applicationLogger),
	)
	ridesService := rideapplication.NewService(
		rideapplication.Dependencies{
			Repository:        rideStore,
			ActiveRideChecker: rideStore,
			Lifecycle:         rideStore,
			Settlement:        rideStore,
			Counterparties:    rideStore,
			History:           rideStore,
			RecentRides:       rideStore,
			PassengerActivity: rideStore,
			DriverEarnings:    rideStore,
			DriverStats:       rideStore,
			SafetyReports:     rideStore,
			LostItems:         rideStore,
			PricingConfig:     config.Pricing,
			Pricing:           dependencies.pricingSource,
			EventPublisher:    rideEventPublisher,
			LifecycleConfig:   config.RideLifecycle,
			DriverLocation: rideapplication.DriverLocationReaderFunc(
				func(ctx context.Context, driverID int) (rideapplication.DriverLocation, error) {
					point, err := trackingService.Get(ctx, strconv.Itoa(driverID))
					if err != nil {
						return rideapplication.DriverLocation{}, err
					}
					if point.DriverID != strconv.Itoa(driverID) {
						return rideapplication.DriverLocation{}, fmt.Errorf("driver location identity mismatch")
					}
					return rideapplication.DriverLocation{
						Latitude:   point.Latitude,
						Longitude:  point.Longitude,
						ObservedAt: point.ObservedAt,
					}, nil
				},
			),
		},
		rideapplication.WithRouteCalculator(routeCalculator),
	).WithReportingLocation(config.ReportingLocation).WithLogger(applicationLogger)
	dispatchService := dispatchapplication.NewService(dispatchapplication.Dependencies{
		Store:          dependencies.dispatchStore,
		ExpireSessions: dependencies.dispatchStore.ExpireAllElapsedBidSessions,
		ResolveRoute: func(
			ctx context.Context,
			pickupLatitude float64,
			pickupLongitude float64,
			dropoffLatitude float64,
			dropoffLongitude float64,
			distanceKm float64,
			durationMinutes float64,
		) (dispatchapplication.RouteMetrics, error) {
			metrics, _, err := ridesService.Fare(
				ctx,
				&pickupLatitude,
				&pickupLongitude,
				&dropoffLatitude,
				&dropoffLongitude,
				distanceKm,
				durationMinutes,
				ridedomain.FareDiscountNone,
				1,
			)
			if err != nil {
				return dispatchapplication.RouteMetrics{}, err
			}
			return dispatchapplication.RouteMetrics{
				DistanceKm:      metrics.DistanceKm,
				DurationMinutes: metrics.DurationMinutes,
			}, nil
		},
		CalculateFare: func(query dispatchapplication.FareQuery) int64 {
			return dependencies.pricingSource.Current().FareAmount(rideapplication.FareQuery{
				DistanceKm:      query.DistanceKm,
				DurationMinutes: query.DurationMinutes,
				PickupLatitude:  &query.PickupLatitude,
				PickupLongitude: &query.PickupLongitude,
				Discount:        query.Discount,
				PassengerCount:  query.PassengerCount,
			})
		},
		EventPublisher: dispatchEventPublisher,
		Config:         config.Bidding,
	}).WithLogger(applicationLogger)
	dispatchAvailability := dispatchapplication.NewAvailabilityService(dependencies.dispatchStore)
	driverSearches := dispatchapplication.NewDriverSearchService(dispatchapplication.DriverSearchDependencies{
		Store:             dispatchredis.NewDriverSearchStore(redisClient),
		HasDriverNearby:   nearbyDriverLookup(trackingService, dispatchAvailability),
		NotifyDriverFound: realtimeNotifications.DriverNearby,
		NotifyNoDriver:    realtimeNotifications.NoDriversNearby,
		Logger:            applicationLogger,
	})

	ridesRouter := ridehttp.NewRouter(ridehttp.Dependencies{
		Service:       ridesService,
		Verifier:      verifier,
		RouteSecurity: routeSecurity,
	})
	dispatchRouter := dispatchhttp.NewRouter(dispatchhttp.Dependencies{
		Service:        dispatchService,
		Availability:   dispatchAvailability,
		DriverSearches: driverSearches,
		Verifier:       verifier,
		RouteSecurity:  routeSecurity,
	})
	reviewRouter := reviewhttp.NewRouter(reviewhttp.Dependencies{
		Service:       reviewapplication.NewService(dependencies.reviewStore),
		Verifier:      verifier,
		RouteSecurity: routeSecurity,
	})
	pushRouter := pushhttp.NewRouter(pushhttp.Dependencies{
		Devices:       pushapplication.NewDeviceService(dependencies.pushStore),
		Verifier:      verifier,
		RouteSecurity: routeSecurity,
	})
	adminRouter := adminhttp.NewRouter(adminhttp.RouterDependencies{
		Services: adminhttp.Services{
			Stats:         adminapp.NewStatsService(statsReader),
			Accounts:      adminapp.NewAccountService(statsReader),
			Overview:      adminapp.NewOverviewService(statsReader, config.ReportingLocation),
			Documents:     adminapp.NewDocumentService(statsReader),
			Applications:  adminapp.NewApplicationService(statsReader),
			Users:         adminapp.NewUserService(statsReader).WithAccessRevoker(verifier).WithLogger(applicationLogger),
			Trips:         adminapp.NewTripService(statsReader),
			Safety:        adminapp.NewSafetyService(statsReader),
			Payments:      adminapp.NewPaymentService(statsReader),
			Reviews:       adminapp.NewReviewService(statsReader),
			Announcements: adminapp.NewAnnouncementService(statsReader),
			LostItems:     adminapp.NewLostItemService(statsReader),
			Reports:       adminapp.NewReportService(statsReader, config.ReportingLocation),
			Pricing: adminapp.NewPricingService(
				adminPricingManager{source: dependencies.pricingSource},
				admindomain.OperationalSettings{
					PassengerWait:        config.RideLifecycle.PassengerWaitDuration,
					DriverLocationMaxAge: config.RideLifecycle.DriverLocationMaxAge,
					ArrivalRadiusMeters:  config.RideLifecycle.ArrivalRadiusMeters,
					BidSessionDuration:   config.Bidding.SessionDuration,
					ReportingTimezone:    config.ReportingLocation.String(),
				},
			),
			Operators: operatorService,
			Setup:     adminapp.NewSetupService(statsReader, security.HashPassword),
		},
		Verifier:      verifier,
		Authorizer:    adminAuthorizer,
		Audit:         adminAudit,
		Logger:        applicationLogger,
		SetupToken:    config.AdminSetupToken,
		RouteSecurity: routeSecurity,
	})
	passengerRideContextQuery := rideapplication.NewQueryService(
		rideapplication.QueryDependencies{
			RecentDestinations: rideapplication.NewRidesReader(ridesService),
			AddressResolver:    newLocationResolver(locationService),
		},
	).WithLogger(applicationLogger)

	chatRoomStore := dependencies.chatStore
	if chatRoomStore == nil {
		chatRoomStore = chatredis.NewHistoryStore(redisClient)
	}
	chatService := chatapplication.NewService(chatapplication.Dependencies{History: chatRoomStore, Images: privateObjectStore}).
		WithEventPublisher(notifyingPublisher).
		WithRideAssignmentLookup(chatapplication.RideAssignmentLookupFunc(
			func(ctx context.Context, rideID string) (chatapplication.RideAssignment, bool, error) {
				a, found, err := rideAssignments.ForRide(ctx, rideID)
				if err != nil || !found {
					return chatapplication.RideAssignment{}, found, err
				}
				return chatapplication.RideAssignment{
					RideID:      a.RideID,
					DriverID:    a.DriverID,
					PassengerID: a.PassengerID,
					Status:      a.Status,
					ContactOpen: a.ContactOpen,
					CompletedAt: a.CompletedAt,
				}, true, nil
			},
		)).
		WithLogger(applicationLogger)

	return applicationModules{
		verifier:                  verifier,
		authRouter:                authRouter,
		usersRouter:               usersRouter,
		documentRouter:            documentRouter,
		creditRouter:              creditRouter,
		ridesRouter:               ridesRouter,
		dispatchRouter:            dispatchRouter,
		dispatchService:           dispatchService,
		checkDriverSearches:       driverSearches.CheckRunning,
		sweepDriverLocations:      driverLocationStore.SweepExpired,
		checkDriverDocuments:      profileService.TakeDriversWithoutDocumentsOffline,
		remindDocumentExpiries:    documentService.RemindUpcomingExpiries,
		reviewRouter:              reviewRouter,
		pushRouter:                pushRouter,
		adminRouter:               adminRouter,
		locationService:           locationService,
		passengerRideContextQuery: passengerRideContextQuery,
		trackingService:           trackingService,
		chatService:               chatService,
		eventHub:                  eventHub,
		eventSubscriber:           eventSubscriber,
		otpDelivery:               otpDelivery,
	}
}

const _nearbyDriverRadiusKm = 5

func nearbyDriverLookup(
	tracking *trackingapplication.TrackingService,
	availability *dispatchapplication.AvailabilityService,
) func(ctx context.Context, latitude, longitude float64) (bool, error) {
	return func(ctx context.Context, latitude, longitude float64) (bool, error) {
		points, err := tracking.Nearby(ctx, latitude, longitude, _nearbyDriverRadiusKm)
		if err != nil {
			return false, err
		}
		driverIDs := make([]int, 0, len(points))
		for _, point := range points {
			if driverID, parseErr := strconv.Atoi(point.DriverID); parseErr == nil && driverID > 0 {
				driverIDs = append(driverIDs, driverID)
			}
		}
		if len(driverIDs) == 0 {
			return false, nil
		}
		drivers, err := availability.OnlineDrivers(ctx, driverIDs)
		return len(drivers) > 0, err
	}
}

type trackingAssignmentAdapter struct {
	resolver *dispatchapplication.Resolver
}

func (adapter *trackingAssignmentAdapter) ForDriver(
	ctx context.Context,
	driverID string,
) ([]trackingapplication.RideAssignment, error) {
	items, err := adapter.resolver.ForDriver(ctx, driverID)
	if err != nil {
		return nil, err
	}
	result := make([]trackingapplication.RideAssignment, 0, len(items))
	for _, item := range items {
		result = append(result, trackingapplication.RideAssignment{
			RideID:      item.RideID,
			DriverID:    item.DriverID,
			PassengerID: item.PassengerID,
			Status:      item.Status,
		})
	}
	return result, nil
}

func (adapter *trackingAssignmentAdapter) ForRide(
	ctx context.Context,
	rideID string,
) (trackingapplication.RideAssignment, bool, error) {
	item, found, err := adapter.resolver.ForRide(ctx, rideID)
	if err != nil || !found {
		return trackingapplication.RideAssignment{}, found, err
	}
	return trackingapplication.RideAssignment{
		RideID:      item.RideID,
		DriverID:    item.DriverID,
		PassengerID: item.PassengerID,
		Status:      item.Status,
	}, true, nil
}
