export type ReviewAbout = 'driver' | 'rider'

export interface ReviewRecord {
  id: string
  reviewId: number
  about: ReviewAbout
  tripId: string
  author: string
  subject: string
  rating: number
  comment: string
  createdAt: string
  hidden: boolean
  hiddenReason: string
  hiddenAt: string
  hiddenBy: string
  canModerate: boolean
}

export type LostItemStatus = 'pending' | 'found' | 'not_found'

export interface LostItemRecord {
  id: number
  tripReference: string
  route: string
  description: string
  status: LostItemStatus
  driverNote: string
  reportedAt: string
  respondedAt: string | null
  riderName: string
  riderPhone: string
  driverName: string
  driverPhone: string
}
