export interface DriverEarningsRecord {
  id: string
  userId: number
  name: string
  phone: string
  plateNumber: string
  suspended: boolean
  completedTrips: number
  faresCentavos: number
  lastTripAt: string
}
