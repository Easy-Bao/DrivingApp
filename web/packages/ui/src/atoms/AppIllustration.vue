<script setup lang="ts">
import caughtUp from '../assets/illustrations/caught-up.svg'
import mapRoute from '../assets/illustrations/map-route.svg'
import notifications from '../assets/illustrations/notifications.svg'
import ratings from '../assets/illustrations/ratings.svg'
import roadClosed from '../assets/illustrations/road-closed.svg'
import search from '../assets/illustrations/search.svg'
import secureSignIn from '../assets/illustrations/secure-sign-in.svg'
import wallet from '../assets/illustrations/wallet.svg'
import baoBao from '../assets/vehicles/bao-bao.svg'
import tricycle from '../assets/vehicles/tricycle.svg'

export type IllustrationName =
  | 'caughtUp'
  | 'mapRoute'
  | 'notifications'
  | 'ratings'
  | 'roadClosed'
  | 'search'
  | 'secureSignIn'
  | 'wallet'
  | 'baoBao'
  | 'tricycle'

defineProps<{
  name: IllustrationName
}>()

const SOURCES: Record<IllustrationName, string> = {
  caughtUp,
  mapRoute,
  notifications,
  ratings,
  roadClosed,
  search,
  secureSignIn,
  wallet,
  baoBao,
  tricycle,
}
</script>

<template>
  <img
    :src="SOURCES[name]"
    :data-illustration="name"
    alt=""
    draggable="false"
    decoding="async"
    class="pointer-events-none object-contain select-none"
  />
</template>
