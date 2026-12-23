<script setup lang="ts">
import caughtUp from '../assets/illustrations/caught-up.svg'
import emptyList from '../assets/illustrations/empty-list.svg'
import mapRoute from '../assets/illustrations/map-route.svg'
import search from '../assets/illustrations/search.svg'
import secureSignIn from '../assets/illustrations/secure-sign-in.svg'
import baoBao from '../assets/vehicles/bao-bao.svg'
import tricycle from '../assets/vehicles/tricycle.svg'

export type IllustrationName =
  'caughtUp' | 'emptyList' | 'mapRoute' | 'search' | 'secureSignIn' | 'baoBao' | 'tricycle'

defineProps<{
  name: IllustrationName
}>()

const SOURCES: Record<IllustrationName, string> = {
  caughtUp,
  emptyList,
  mapRoute,
  search,
  secureSignIn,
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
