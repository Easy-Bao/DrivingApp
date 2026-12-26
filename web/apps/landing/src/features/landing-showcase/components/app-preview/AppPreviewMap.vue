<script setup lang="ts">
import { computed } from 'vue'
import baoBaoMarker from '@web/ui/assets/vehicles/bao-bao-marker.svg'
import tricycleMarker from '@web/ui/assets/vehicles/tricycle-marker.svg'
import AppPreviewPin from '@/features/landing-showcase/components/app-preview/AppPreviewPin.vue'
import { PREVIEW_TRIP } from '@/features/landing-showcase/data/appPreview'

const props = defineProps<{
  beat: string
  isDriverView?: boolean
}>()

const APPROACH = 'M80 262 L75.6 140 Q75 124.6 90 123.6 L104 122.5'
const ROUTE =
  'M104 122.5 L167 118.7 Q183 117.7 183.6 134 L188.1 269 Q188.7 285 204 284.3 L318 276.4'

const leg = computed(() => {
  if (props.beat === 'approach') return 'approach'
  if (props.beat === 'arrived') return 'arrived'
  if (props.beat === 'leaving' || props.beat === 'nearing') return 'trip'
  return 'waiting'
})
const showsOtherDrivers = computed(() => leg.value === 'waiting' && !props.isDriverView)
</script>

<template>
  <div class="absolute inset-0 overflow-hidden bg-[#e9eef3]">
    <svg viewBox="0 0 390 760" class="absolute inset-0 size-full" fill="none">
      <path d="M-10 560 C80 540 150 590 240 574 S380 520 400 530 V770 H-10Z" fill="#d3dee8" />
      <path d="M206 206 L300 200 L303 262 L209 270Z" fill="#dde9e1" />
      <path d="M-10 316 L64 311 L68 392 L-10 398Z" fill="#dde9e1" />
      <g stroke="#fff" stroke-width="6">
        <path d="M-20 172 L410 143M-20 256 L410 226M-20 352 L410 320M-20 452 L410 414" />
        <path d="M22 -20 L48 540M126 -20 L150 560M242 -20 L268 560M356 -20 L380 520" />
      </g>
      <g stroke="#fff" stroke-width="15">
        <path d="M-20 130 L410 104M-20 210 L410 182M-20 300 L410 270M-20 402 L410 366" />
        <path d="M70 -20 L92 560M178 -20 L200 560M300 -20 L322 545" />
      </g>
      <path
        :d="ROUTE"
        stroke="#fff"
        stroke-width="11"
        stroke-linecap="round"
        class="route-draw"
        pathLength="1"
      />
      <path
        :d="ROUTE"
        stroke="#090d16"
        stroke-width="5.5"
        stroke-linecap="round"
        class="route-draw"
        pathLength="1"
      />
      <path
        v-if="leg === 'trip'"
        :d="ROUTE"
        stroke="#a8b6c6"
        stroke-width="5.5"
        class="route-travelled"
        pathLength="1"
      />
    </svg>

    <AppPreviewPin tone="pickup" class="map-pin left-[104px] top-[122px]" />
    <AppPreviewPin tone="dropoff" class="map-pin drop-pin left-[318px] top-[276px]" />
    <span class="map-label left-[62px] top-[56px] bg-white text-neutral-950">
      {{ PREVIEW_TRIP.pickup }}
    </span>
    <span class="map-label drop-pin right-[18px] top-[208px] bg-neutral-950 text-white">
      {{ PREVIEW_TRIP.dropoff }}
    </span>

    <img
      :src="baoBaoMarker"
      alt=""
      class="other-driver top-[37px] left-[274px] rotate-180"
      :class="{ 'opacity-0': !showsOtherDrivers }"
    />
    <img
      :src="tricycleMarker"
      alt=""
      class="other-driver top-[84px] left-[214px] -rotate-94"
      :class="{ 'opacity-0': !showsOtherDrivers }"
    />
    <img
      :key="leg === 'trip' ? 'trip' : 'pickup'"
      :src="tricycleMarker"
      alt=""
      class="vehicle"
      :class="`is-${leg}`"
      :style="{ offsetPath: `path('${leg === 'trip' ? ROUTE : APPROACH}')` }"
    />
  </div>
</template>

<style scoped>
.route-draw {
  stroke-dasharray: 1;
  animation: route-draw 1100ms cubic-bezier(0.22, 1, 0.36, 1) 350ms backwards;
}

.route-travelled {
  stroke-dasharray: 1;
  animation: route-draw 3400ms cubic-bezier(0.45, 0, 0.4, 1) both;
}

.map-pin {
  position: absolute;
  width: 34px;
  translate: -50% -92%;
  filter: drop-shadow(0 2px 3px rgb(9 13 22 / 0.22));
}

.map-label {
  position: absolute;
  border-radius: 999px;
  padding: 5px 12px;
  font-size: 13px;
  font-weight: 700;
  line-height: 18px;
  box-shadow: 0 4px 12px rgb(9 13 22 / 0.12);
}

.drop-pin {
  animation: pin-land 380ms cubic-bezier(0.22, 1, 0.36, 1) 1150ms backwards;
}

.other-driver {
  position: absolute;
  width: 58px;
  transition: opacity 250ms ease-out;
}

.vehicle {
  position: absolute;
  top: 0;
  left: 0;
  width: 62px;
  offset-anchor: center;
  offset-rotate: auto 90deg;
}

.vehicle.is-approach {
  animation: drive 2500ms cubic-bezier(0.45, 0, 0.3, 1) both;
}

.vehicle.is-arrived {
  offset-distance: 100%;
}

.vehicle.is-trip {
  animation: drive 3400ms cubic-bezier(0.45, 0, 0.4, 1) both;
}

@keyframes route-draw {
  from {
    stroke-dashoffset: 1;
  }
  to {
    stroke-dashoffset: 0;
  }
}

@keyframes pin-land {
  from {
    opacity: 0;
    transform: translateY(-10px);
  }
}

@keyframes drive {
  from {
    offset-distance: 0%;
  }
  to {
    offset-distance: 100%;
  }
}

@media (prefers-reduced-motion: reduce) {
  .route-draw,
  .drop-pin,
  .vehicle.is-approach,
  .vehicle.is-trip {
    animation: none;
  }

  .route-travelled {
    animation: none;
    stroke-dashoffset: 0.5;
  }

  .vehicle.is-approach,
  .vehicle.is-trip {
    offset-distance: 50%;
  }

  .other-driver {
    transition: none;
  }
}
</style>
