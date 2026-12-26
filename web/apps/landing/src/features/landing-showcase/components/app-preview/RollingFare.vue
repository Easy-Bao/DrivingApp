<script setup lang="ts">
import { computed } from 'vue'
import { formatPreviewFare } from '@/features/landing-showcase/data/appPreview'

const props = defineProps<{
  amount: number
}>()

const DIGITS = [0, 1, 2, 3, 4, 5, 6, 7, 8, 9] as const

const wheels = computed(() => {
  const characters = [...formatPreviewFare(props.amount)]
  return characters.map((character, index) => ({
    key: index === 0 ? 'sign' : characters.length - index,
    character,
    digit: /\d/.test(character) ? Number(character) : null,
  }))
})
</script>

<template>
  <TransitionGroup
    tag="span"
    name="wheel"
    class="fare flex text-[2rem] font-bold tracking-[-0.025em] text-neutral-950 tabular-nums"
    :data-fare="formatPreviewFare(amount)"
  >
    <span v-for="wheel in wheels" :key="wheel.key" class="wheel">
      <template v-if="wheel.digit === null">{{ wheel.character }}</template>
      <template v-else>
        <span class="invisible">{{ wheel.character }}</span>
        <span class="reel" :style="{ transform: `translate(-50%, ${wheel.digit * -10}%)` }">
          <span v-for="digit in DIGITS" :key="digit">{{ digit }}</span>
        </span>
      </template>
    </span>
  </TransitionGroup>
</template>

<style scoped>
.fare {
  height: 1.15em;
  line-height: 1.15;
  overflow: hidden;
}

.wheel {
  position: relative;
  display: block;
  height: 1.15em;
}

.reel {
  position: absolute;
  top: 0;
  left: 50%;
  display: flex;
  flex-direction: column;
  align-items: center;
  transition: transform 700ms cubic-bezier(0.22, 1, 0.36, 1);
}

.wheel-enter-active {
  transition: opacity 300ms ease-out;
}

.wheel-enter-from {
  opacity: 0;
}

.wheel-leave-active {
  display: none;
}

@media (prefers-reduced-motion: reduce) {
  .reel,
  .wheel-enter-active {
    transition: none;
  }
}
</style>
