package app

import (
	"context"
	"errors"
	"log/slog"
	"net/http"
	"sync"
	"time"

	"github.com/Easy-Bao/DrivingApp/server/internal/platform/httpx/middleware"
	"github.com/Easy-Bao/DrivingApp/server/internal/platform/httpx/response"
	"github.com/go-chi/chi/v5"
	"github.com/jackc/pgx/v5/pgxpool"
	redisclient "github.com/redis/go-redis/v9"
)

type readinessState uint8

const (
	_readinessNotReady readinessState = iota + 1
	_readinessReady
)

type subscriberReadinessChecker interface {
	Connected() bool
}

func registerHealthRoutes(
	router chi.Router,
	redisClient *redisclient.Client,
	postgresPool *pgxpool.Pool,
	routeSecurity ...*middleware.RouteSecurity,
) {
	registerHealthRoutesWithSubscriber(router, redisClient, postgresPool, nil, nil, routeSecurity...)
}

func registerHealthRoutesWithSubscriber(
	router chi.Router,
	redisClient *redisclient.Client,
	postgresPool *pgxpool.Pool,
	subscriber subscriberReadinessChecker,
	logger *slog.Logger,
	routeSecurity ...*middleware.RouteSecurity,
) {
	var security *middleware.RouteSecurity
	if len(routeSecurity) > 0 {
		security = routeSecurity[0]
	}
	if logger == nil {
		logger = slog.Default()
	}
	health := security.Middleware(middleware.RouteHealth)
	// Liveness answers from the process alone: a database or cache blip must
	// not make an orchestrator restart an otherwise healthy server.
	liveness := func(writer http.ResponseWriter, _ *http.Request) {
		response.JSON(writer, http.StatusOK, map[string]string{
			"status":  "ok",
			"service": _serviceName,
		})
	}
	checks := readinessChecks(postgresPool, redisClient, subscriber)
	readiness := func(writer http.ResponseWriter, request *http.Request) {
		checkContext, cancel := context.WithTimeout(request.Context(), _readinessTimeout)
		defer cancel()
		failed := failedReadinessChecks(checkContext, checks)
		if len(failed) > 0 {
			logger.WarnContext(request.Context(), "api is not ready", "dependencies", failed)
			writeReadinessResponse(writer, http.StatusServiceUnavailable, _readinessNotReady)
			return
		}
		writeReadinessResponse(writer, http.StatusOK, _readinessReady)
	}
	router.With(health).Get("/health", liveness)
	router.With(health).Get("/healthz", liveness)
	router.With(health).Get("/readyz", readiness)
}

const _readinessTimeout = 2 * time.Second

type readinessCheck struct {
	name  string
	check func(context.Context) error
}

func readinessChecks(
	postgresPool *pgxpool.Pool,
	redisClient *redisclient.Client,
	subscriber subscriberReadinessChecker,
) []readinessCheck {
	checks := []readinessCheck{
		{name: "postgres", check: func(ctx context.Context) error {
			if postgresPool == nil {
				return errors.New("not configured")
			}
			return postgresPool.Ping(ctx)
		}},
		{name: "redis", check: func(ctx context.Context) error {
			if redisClient == nil {
				return errors.New("not configured")
			}
			return redisClient.Ping(ctx).Err()
		}},
	}
	if subscriber != nil {
		checks = append(checks, readinessCheck{name: "realtime_subscriber", check: func(context.Context) error {
			if !subscriber.Connected() {
				return errors.New("disconnected")
			}
			return nil
		}})
	}
	return checks
}

// failedReadinessChecks runs every check at once so one slow dependency
// cannot use up the time budget of the others.
func failedReadinessChecks(ctx context.Context, checks []readinessCheck) []string {
	failures := make([]bool, len(checks))
	var group sync.WaitGroup
	for index, check := range checks {
		group.Go(func() {
			failures[index] = check.check(ctx) != nil
		})
	}
	group.Wait()
	var failed []string
	for index, failure := range failures {
		if failure {
			failed = append(failed, checks[index].name)
		}
	}
	return failed
}

func writeReadinessResponse(writer http.ResponseWriter, status int, state readinessState) {
	readiness := "not_ready"
	if state == _readinessReady {
		readiness = "ready"
	}
	response.JSON(writer, status, map[string]string{
		"status":  readiness,
		"service": _serviceName,
	})
}
