package app

import (
	"testing"

	event "github.com/Easy-Bao/DrivingApp/server/internal/platform/events"
)

func rideScope() event.Scope {
	return event.Scope{RideID: "70", PassengerID: "3", DriverID: "12"}
}

func baseRide(status string) map[string]any {
	return map[string]any{
		"id": 70, "passenger_id": 3, "driver_id": 12, "status": status, "fare_amount": 15000,
		"pickup_name": "Plaza", "driver_name": "Juan", "vehicle_type": "Vios", "plate_number": "ABC 123",
		"passenger_name": "Ana",
	}
}

func notifiedTo(stub *resolvingNotifierStub) map[int]string {
	result := map[int]string{}
	for _, item := range stub.sent {
		for _, userID := range item.userIDs {
			result[userID] = item.message.Title + "|" + item.message.Body
		}
	}
	return result
}

func TestDriverOfferNotifiesPassenger(t *testing.T) {
	notifications, notifier, _ := newRealtimeTest()
	notifications.Handle(mustEnvelope(t, event.RideOfferUpdated, event.Scope{PassengerID: "3", DriverID: "12"}, map[string]any{
		"offer": map[string]any{"id": 1, "session_id": 41, "driver_id": 12, "driver_name": "Juan", "proposed_fare": 14000, "status": "pending"},
	}))
	got := notifiedTo(notifier)
	if len(got) != 1 || got[3] != "New fare offer|Juan offered ₱140.00" {
		t.Fatalf("notified = %v", got)
	}
}

func TestWithdrawnOrDriverOnlyOfferUpdatesAreQuiet(t *testing.T) {
	notifications, notifier, _ := newRealtimeTest()
	notifications.Handle(mustEnvelope(t, event.RideOfferUpdated, event.Scope{PassengerID: "3", DriverID: "12"}, map[string]any{
		"offer": map[string]any{"session_id": 41, "status": "pending"}, "reason": "driver_unavailable",
	}))
	notifications.Handle(mustEnvelope(t, event.RideOfferUpdated, event.Scope{DriverID: "12"}, map[string]any{
		"session": map[string]any{"id": 41, "status": "expired"},
	}))
	if len(notifier.sent) != 0 {
		t.Fatalf("sent = %+v", notifier.sent)
	}
}

func TestExpiredAndDeclinedRequestsTellThePassenger(t *testing.T) {
	for status, title := range map[string]string{"expired": "No drivers found", "declined": "Request declined"} {
		notifications, notifier, _ := newRealtimeTest()
		notifications.Handle(mustEnvelope(t, event.RideOfferUpdated, event.Scope{PassengerID: "3"}, map[string]any{
			"session": map[string]any{"id": 41, "status": status},
		}))
		if len(notifier.sent) != 1 || notifier.sent[0].userIDs[0] != 3 || notifier.sent[0].message.Title != title ||
			notifier.sent[0].message.Data["type"] != "no_driver" {
			t.Fatalf("%s sent = %+v", status, notifier.sent)
		}
	}
}

func TestAcceptedOfferNotifiesBothSides(t *testing.T) {
	notifications, notifier, _ := newRealtimeTest()
	notifications.Handle(mustEnvelope(t, event.RideMatched, rideScope(), map[string]any{
		"ride": baseRide("accepted"), "offer": map[string]any{"id": 1},
	}))
	got := notifiedTo(notifier)
	if got[3] != "Driver found|Juan is on the way · Vios ABC 123" || got[12] != "Offer accepted|Pick up Ana at Plaza" {
		t.Fatalf("notified = %v", got)
	}
}

func TestDirectAcceptNotifiesOnlyPassenger(t *testing.T) {
	notifications, notifier, _ := newRealtimeTest()
	notifications.Handle(mustEnvelope(t, event.RideMatched, rideScope(), map[string]any{"ride": baseRide("accepted")}))
	got := notifiedTo(notifier)
	if len(got) != 1 || got[3] == "" {
		t.Fatalf("notified = %v", got)
	}
}

func TestStatusChangesNotifyPassenger(t *testing.T) {
	cases := map[string]string{
		"arrived":   "Your driver has arrived|Juan is waiting at the pickup point.",
		"completed": "Trip completed|Thanks for riding. Fare ₱150.00.",
	}
	for status, want := range cases {
		notifications, notifier, _ := newRealtimeTest()
		notifications.Handle(mustEnvelope(t, event.RideStatusChanged, rideScope(), map[string]any{
			"ride": baseRide(status), "previous_status": "accepted",
		}))
		got := notifiedTo(notifier)
		if len(got) != 1 || got[3] != want {
			t.Fatalf("%s notified = %v", status, got)
		}
		if notifier.sent[0].message.Tag != "ride-70" || notifier.sent[0].message.Data["ride_id"] != "70" {
			t.Fatalf("%s message = %+v", status, notifier.sent[0].message)
		}
	}
}

func TestArrivalWithoutDriverNameStaysGeneric(t *testing.T) {
	notifications, notifier, _ := newRealtimeTest()
	ride := baseRide("arrived")
	ride["driver_name"] = " "
	notifications.Handle(mustEnvelope(t, event.RideStatusChanged, rideScope(), map[string]any{
		"ride": ride, "previous_status": "accepted",
	}))
	if got := notifiedTo(notifier); got[3] != "Your driver has arrived|Your driver is waiting at the pickup point." {
		t.Fatalf("notified = %v", got)
	}
}

func TestStatusEventsWithoutTransitionAreQuiet(t *testing.T) {
	notifications, notifier, _ := newRealtimeTest()
	notifications.Handle(mustEnvelope(t, event.RideStatusChanged, rideScope(), map[string]any{
		"ride": baseRide("completed"), "payment_status": "paid",
	}))
	notifications.Handle(mustEnvelope(t, event.RideStatusChanged, rideScope(), map[string]any{
		"ride": baseRide("in_transit"), "previous_status": "arrived",
	}))
	if len(notifier.sent) != 0 {
		t.Fatalf("sent = %+v", notifier.sent)
	}
}

func TestCancellationNotifiesTheOtherSide(t *testing.T) {
	cases := map[string]struct {
		cancelledBy any
		want        map[int]string
	}{
		"by passenger": {cancelledBy: 3, want: map[int]string{12: "Trip cancelled|The passenger cancelled the trip."}},
		"by driver":    {cancelledBy: 12, want: map[int]string{3: "Trip cancelled|Your driver cancelled the trip. You can book another ride."}},
		"by system": {cancelledBy: nil, want: map[int]string{
			3:  "Trip cancelled|Your trip was cancelled. You can book another ride.",
			12: "Trip cancelled|This trip was cancelled.",
		}},
	}
	for name, input := range cases {
		t.Run(name, func(t *testing.T) {
			notifications, notifier, _ := newRealtimeTest()
			ride := baseRide("cancelled")
			ride["cancelled_by"] = input.cancelledBy
			notifications.Handle(mustEnvelope(t, event.RideStatusChanged, rideScope(), map[string]any{
				"ride": ride, "previous_status": "accepted",
			}))
			got := notifiedTo(notifier)
			if len(got) != len(input.want) {
				t.Fatalf("notified = %v", got)
			}
			for userID, want := range input.want {
				if got[userID] != want {
					t.Fatalf("notified = %v", got)
				}
			}
		})
	}
}
