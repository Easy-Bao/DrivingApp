import { defineRouteModule } from '@/shared/routing'

export const documentsRoutes = defineRouteModule({
  id: 'documents',
  redirects: {
    '/documents': '/documents/verification',
  },
  routes: [
    {
      path: '/documents/verification',
      name: 'document-verification',
      component: () => import('@/features/documents/pages/DocumentVerificationPage.vue'),
      meta: {
        nav: {
          placement: 'documents',
          label: 'Verification',
          icon: 'lucide:file-badge',
          keywords: ['kyc', 'lto', 'license', 'orcr', 'mtop', 'pending'],
        },
      },
    },
    {
      path: '/documents/expiring',
      name: 'expiring-documents',
      component: () => import('@/features/documents/pages/ExpiringDocumentsPage.vue'),
      meta: {
        nav: {
          placement: 'documents',
          label: 'Expiring',
          icon: 'lucide:file-clock',
          keywords: ['renewal', 'expiry', 'documents'],
        },
      },
    },
    {
      path: '/documents/rejected',
      name: 'rejected-documents',
      component: () => import('@/features/documents/pages/RejectedDocumentsPage.vue'),
      meta: {
        nav: {
          placement: 'documents',
          label: 'Rejected',
          icon: 'lucide:file-x',
          keywords: ['declined', 'documents', 'compliance'],
        },
      },
    },
  ],
})
