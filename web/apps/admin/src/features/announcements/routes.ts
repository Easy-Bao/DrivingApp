import { defineRouteModule } from '@/shared/routing'

export const announcementsRoutes = defineRouteModule({
  id: 'announcements',
  routes: [
    {
      path: '/support/announcements',
      name: 'announcements',
      component: () => import('@/features/announcements/pages/AnnouncementsPage.vue'),
      meta: {
        nav: {
          placement: 'support',
          label: 'Announcements',
          icon: 'lucide:megaphone',
          keywords: ['broadcast', 'notify', 'message', 'push', 'news'],
        },
      },
    },
  ],
})
