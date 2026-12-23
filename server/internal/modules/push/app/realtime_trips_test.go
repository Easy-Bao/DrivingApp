package app

import (
	"errors"
	"strings"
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
	if len(got) != 1 || got[3] != "Driver offered ₱140.00|Tap to accept or decline." {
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

func TestDeclinedRequestTellsThePassenger(t *testing.T) {
	notifications, notifier, _ := newRealtimeTest()
	for _, status := range []string{"expired", "accepted", "declined"} {
		notifications.Handle(mustEnvelope(t, event.RideOfferUpdated, event.Scope{PassengerID: "3"}, map[string]any{
			"session": map[string]any{"id": 41, "status": status},
		}))
	}
	if len(notifier.sent) != 1 || notifier.sent[0].userIDs[0] != 3 ||
		notifier.sent[0].message.Title != "Driver unavailable" || notifier.sent[0].message.Data["type"] != "no_driver" {
		t.Fatalf("sent = %+v", notifier.sent)
	}
}

func TestEndedDriverSearchTellsThePassenger(t *testing.T) {
	notifications, notifier, _ := newRealtimeTest()
	notifications.NoDriversNearby(3)
	notifications.NoDriversNearby(0)
	got := notifiedTo(notifier)
	if len(got) != 1 || got[3] != "No drivers nearby|Try again in a moment." ||
		notifier.sent[0].message.Data["type"] != "no_driver" {
		t.Fatalf("sent = %+v", notifier.sent)
	}
}

func TestDriverSearchWithADriverNearbyTellsThePassenger(t *testing.T) {
	notifications, notifier, _ := newRealtimeTest()
	notifications.DriverNearby(3)
	notifications.DriverNearby(0)
	got := notifiedTo(notifier)
	if len(got) != 1 || got[3] != "Driver found|Tap to book your ride." ||
		notifier.sent[0].message.Data["type"] != "driver_found" {
		t.Fatalf("sent = %+v", notifier.sent)
	}
}

func TestAcceptedOfferNotifiesBothSides(t *testing.T) {
	notifications, notifier, _ := newRealtimeTest()
	notifications.Handle(mustEnvelope(t, event.RideMatched, rideScope(), map[string]any{
		"ride": baseRide("accepted"), "offer": map[string]any{"id": 1},
	}))
	got := notifiedTo(notifier)
	if got[3] != "Your driver is on the way|Vios · ABC 123" || got[12] != "Passenger confirmed|Pick up at Plaza" {
		t.Fatalf("notified = %v", got)
	}
}

func TestAcceptedRideWithoutVehicleDetailsStillTellsThePassenger(t *testing.T) {
	notifications, notifier, _ := newRealtimeTest()
	ride := baseRide("accepted")
	ride["vehicle_type"], ride["plate_number"] = " ", ""
	notifications.Handle(mustEnvelope(t, event.RideMatched, rideScope(), map[string]any{"ride": ride}))
	if got := notifiedTo(notifier); got[3] != "Your driver is on the way|Tap to follow your trip." {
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
		"arrived":   "Driver arrived|Your driver is waiting at the pickup.",
		"completed": "Trip completed|Fare ₱150.00. Thanks for riding.",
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

func TestNotificationsNeverShowNames(t *testing.T) {
	const driverName, passengerName = "Juan", "Ana"
	notifications, notifier, _ := newRealtimeTest()
	ride := func(status string, cancelledBy int) map[string]any {
		payload := baseRide(status)
		payload["driver_name"], payload["passenger_name"], payload["cancelled_by"] = driverName, passengerName, cancelledBy
		return payload
	}
	session := map[string]any{
		"id": 41, "passenger_id": 3, "target_driver_id": 12, "offered_fare": 13000,
		"passenger_name": passengerName, "driver_name": driverName,
	}
	offer := map[string]any{"id": 1, "session_id": 41, "driver_name": driverName, "proposed_fare": 14000, "status": "pending"}
	for _, item := range []struct {
		eventType event.Type
		scope     event.Scope
		payload   map[string]any
	}{
		{event.RideOfferCreated, rideScope(), map[string]any{"session": session}},
		{event.RideOfferUpdated, rideScope(), map[string]any{"offer": offer}},
		{event.RideMatched, rideScope(), map[string]any{"ride": ride("accepted", 0), "offer": offer}},
		{event.RideStatusChanged, rideScope(), map[string]any{"ride": ride("arrived", 0), "previous_status": "accepted"}},
		{event.RideStatusChanged, rideScope(), map[string]any{"ride": ride("completed", 0), "previous_status": "in_transit"}},
		{event.RideStatusChanged, rideScope(), map[string]any{"ride": ride("cancelled", 3), "previous_status": "accepted"}},
		{event.RideStatusChanged, rideScope(), map[string]any{"ride": ride("cancelled", 12), "previous_status": "accepted"}},
		{event.ChatMessageCreated, chatScope(), map[string]any{
			"room_id": "room-70", "sender_id": "12", "sender_name": driverName, "text": "I am outside",
		}},
	} {
		before := len(notifier.sent)
		notifications.Handle(mustEnvelope(t, item.eventType, item.scope, item.payload))
		if len(notifier.sent) == before {
			t.Fatalf("%s sent nothing for %v", item.eventType, item.payload)
		}
	}
	for _, sent := range notifier.sent {
		text := sent.message.Title + " " + sent.message.Body
		if strings.Contains(text, driverName) || strings.Contains(text, passengerName) {
			t.Errorf("notification shows a name: %q", text)
		}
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
		reason      string
		want        map[int]string
	}{
		"passenger no-show": {cancelledBy: 12, reason: "passenger_no_show", want: map[int]string{3: "Trip cancelled|You were not at the pickup."}},
		"by passenger":      {cancelledBy: 3, want: map[int]string{12: "Trip cancelled|The passenger cancelled."}},
		"by driver":         {cancelledBy: 12, want: map[int]string{3: "Trip cancelled|Your driver cancelled. Book another ride."}},
		"by system": {cancelledBy: nil, want: map[int]string{
			3:  "Trip cancelled|Your trip was cancelled.",
			12: "Trip cancelled|This trip was cancelled.",
		}},
	}
	for name, input := range cases {
		t.Run(name, func(t *testing.T) {
			notifications, notifier, _ := newRealtimeTest()
			ride := baseRide("cancelled")
			ride["cancelled_by"] = input.cancelledBy
			ride["cancellation_reason"] = input.reason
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

func TestPassengerTripUpdatesAreKeptInTheInbox(t *testing.T) {
	notifications, notifier, _ := newRealtimeTest()
	inbox := &inboxStub{err: errors.New("database is down")}
	notifications.inbox = inbox
	status := func(next, previous string, cancelledBy int) {
		t.Helper()
		ride := baseRide(next)
		if cancelledBy > 0 {
			ride["cancelled_by"] = cancelledBy
		}
		notifications.Handle(mustEnvelope(t, event.RideStatusChanged, rideScope(), map[string]any{
			"ride": ride, "previous_status": previous,
		}))
	}
	notifications.Handle(mustEnvelope(t, event.RideOfferUpdated, event.Scope{PassengerID: "3"}, map[string]any{
		"session": map[string]any{"id": 41, "status": "declined"},
	}))
	notifications.NoDriversNearby(3)
	notifications.Handle(mustEnvelope(t, event.RideMatched, rideScope(), map[string]any{
		"ride": baseRide("accepted"), "offer": map[string]any{"id": 1},
	}))
	status("arrived", "accepted", 0)
	status("completed", "in_transit", 0)
	status("cancelled", "accepted", 12)

	want := []string{
		"Driver unavailable", "No drivers nearby", "Your driver is on the way",
		"Driver arrived", "Trip completed", "Trip cancelled",
	}
	if len(inbox.saved) != len(want) {
		t.Fatalf("saved = %+v", inbox.saved)
	}
	pushed := 0
	for _, item := range notifier.sent {
		if item.userIDs[0] == 3 {
			pushed++
		}
	}
	if pushed != len(want) {
		t.Fatalf("pushed %d updates to the passenger although saving fails, want %d", pushed, len(want))
	}
	for index, saved := range inbox.saved {
		if saved.UserID != 3 || saved.Type != "ride" || saved.Title != want[index] || saved.Body == "" {
			t.Fatalf("saved[%d] = %+v, want %q for passenger 3", index, saved, want[index])
		}
	}
}

func TestShortLivedAndDriverNoticesStayOutOfTheInbox(t *testing.T) {
	notifications, notifier, _ := newRealtimeTest()
	inbox := &inboxStub{}
	notifications.inbox = inbox
	notifications.DriverNearby(3)
	notifications.Handle(mustEnvelope(t, event.RideOfferUpdated, event.Scope{PassengerID: "3"}, map[string]any{
		"offer": map[string]any{"id": 1, "session_id": 41, "proposed_fare": 14000, "status": "pending"},
	}))
	ride := baseRide("cancelled")
	ride["cancelled_by"] = 3
	notifications.Handle(mustEnvelope(t, event.RideStatusChanged, rideScope(), map[string]any{
		"ride": ride, "previous_status": "accepted",
	}))
	if len(notifier.sent) != 3 || len(inbox.saved) != 0 {
		t.Fatalf("sent = %d, saved = %+v", len(notifier.sent), inbox.saved)
	}
}
