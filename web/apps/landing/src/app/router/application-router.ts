import { createRouter, createWebHistory } from 'vue-router'
import { handleHotUpdate, routes } from 'vue-router/auto-routes'

const DEFAULT_TITLE = 'RideCo'
const NOT_FOUND_TITLE = 'RideCo — Page not found'

const ROUTE_TITLES: Record<string, string> = {
  '/': 'RideCo — Pagadian Rides',
  '/drive': 'RideCo — Drivers',
  '/download': 'RideCo — Download',
  '/architecture': 'RideCo — Architecture',
  '/help': 'RideCo — Help',
  '/terms': 'RideCo — Terms of Service',
  '/privacy': 'RideCo — Privacy Policy',
}

const applicationRouter = createRouter({
  history: createWebHistory(import.meta.env.BASE_URL),
  routes,
  scrollBehavior(to, _from, savedPosition) {
    if (savedPosition) {
      return savedPosition
    }
    if (to.hash) {
      return {
        el: to.hash,
        top: 76,
        behavior: 'smooth',
      }
    }
    return { top: 0 }
  },
})

if (import.meta.hot?.data) {
  handleHotUpdate(applicationRouter)
}

applicationRouter.afterEach((to) => {
  if (typeof document === 'undefined') {
    return
  }
  const mappedTitle = to.name === '/[...path]' ? NOT_FOUND_TITLE : ROUTE_TITLES[to.path]
  const routeTitle = to.meta?.title
  document.title =
    mappedTitle ??
    (typeof routeTitle === 'string' && routeTitle.length > 0 ? routeTitle : DEFAULT_TITLE)
})

export default applicationRouter
