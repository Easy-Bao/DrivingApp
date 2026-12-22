import { defineRouteModule } from '@/shared/routing'

export const supportRoutes = defineRouteModule({
  id: 'support',
  redirects: {
    '/support': '/support/ratings-reviews',
    '/support/tickets': '/support/ratings-reviews',
  },
  routes: [
    {
      path: '/support/ratings-reviews',
      name: 'ratings-reviews',
      component: () => import('@/features/support/pages/RatingsReviewsPage.vue'),
      meta: {
        nav: {
          placement: 'support',
          label: 'Reviews',
          icon: 'lucide:star',
          keywords: ['ratings', 'feedback', 'moderation', 'comments'],
        },
      },
    },
    {
      path: '/support/lost-found',
      name: 'lost-found',
      component: () => import('@/features/support/pages/LostFoundPage.vue'),
      meta: {
        nav: {
          placement: 'support',
          label: 'Lost & Found',
          icon: 'lucide:package-search',
          keywords: ['lost items', 'left behind', 'forgotten', 'belongings'],
        },
      },
    },
  ],
})
