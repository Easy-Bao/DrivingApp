<script setup lang="ts">
import { useInView } from 'motion-v'
import { computed, ref } from 'vue'

const props = withDefaults(
  defineProps<{
    value: string
    rollsIn?: boolean
  }>(),
  { rollsIn: false },
)

const DIGITS = [0, 1, 2, 3, 4, 5, 6, 7, 8, 9] as const

const root = ref<HTMLElement | null>(null)
const hasBeenSeen = useInView(root, { once: true, amount: 0.6 })
const isAtZero = computed(() => props.rollsIn && !hasBeenSeen.value)

const wheels = computed(() => {
  const characters = [...props.value]
  return characters.map((character, index) => {
    const isDigit = /\d/.test(character)
    return {
      key: index === 0 && !isDigit ? 'sign' : characters.length - index,
      character,
      isDigit,
      turn: isDigit && !isAtZero.value ? Number(character) * -10 : 0,
      delay: index * 45,
    }
  })
})
</script>

<template>
  <span ref="root" class="relative inline-block tabular-nums" :data-value="value">
    <span class="sr-only">{{ value }}</span>
    <TransitionGroup tag="span" name="wheel" class="wheels" aria-hidden="true">
      <span v-for="wheel in wheels" :key="wheel.key" class="wheel">
        <template v-if="wheel.isDigit">
          <span class="invisible">{{ wheel.character }}</span>
          <span
            class="reel"
            :style="{
              transform: `translate(-50%, ${wheel.turn}%)`,
              transitionDelay: `${wheel.delay}ms`,
            }"
          >
            <span v-for="digit in DIGITS" :key="digit">{{ digit }}</span>
          </span>
        </template>
        <template v-else>{{ wheel.character }}</template>
      </span>
    </TransitionGroup>
  </span>
</template>

<style scoped>
.wheels {
  display: inline-flex;
  height: 1.15em;
  overflow: hidden;
  line-height: 1.15;
  mask-image: linear-gradient(transparent, #000 12%, #000 88%, transparent);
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
  transition: transform 800ms cubic-bezier(0.22, 1, 0.36, 1);
}

.wheel-enter-active {
  transition: opacity 300ms ease-out;
}

.wheel-enter-from {
  opacity: 0;
}

.wheel-enter-from .reel {
  transform: translate(-50%, 0) !important;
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
