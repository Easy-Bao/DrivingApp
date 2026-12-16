import type { RouteRecordRaw } from 'vue-router'

export type NavGroupId =
  | 'users'
  | 'documents'
  | 'trips'
  | 'payments'
  | 'support'
  | 'reports'
  | 'pricing-config'
  | 'governance'

export type NavPlacement = NavGroupId | 'pinned'

export interface RouteNav {
  placement: NavPlacement
  label: string
  icon: string
  keywords?: readonly string[]
}

export interface RouteBreadcrumb {
  section: string
  sectionTo: string
  item: string
}

declare module 'vue-router' {
  interface RouteMeta {
    public?: boolean
    hideChrome?: boolean
    isDetail?: boolean
    nav?: RouteNav
    breadcrumb?: RouteBreadcrumb
  }
}

export interface RouteModule {
  id: string
  routes: readonly RouteRecordRaw[]
  redirects?: Readonly<Record<string, string>>
}

export function defineRouteModule(module: RouteModule): RouteModule {
  return module
}
