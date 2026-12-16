import { createRouter, createWebHistory } from 'vue-router'
import { installRouterSecurityGuards } from '@/app/router/guards'
import { moduleRedirects, moduleRoutes } from '@/app/router/modules'

const router = createRouter({
  history: createWebHistory(import.meta.env.BASE_URL),
  routes: [...moduleRedirects, ...moduleRoutes],
  scrollBehavior() {
    return { top: 0 }
  },
})

installRouterSecurityGuards(router)

export default router
