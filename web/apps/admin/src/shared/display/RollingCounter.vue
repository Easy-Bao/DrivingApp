<script setup lang="ts">
import { computed } from 'vue'
import { motion } from 'motion-v'

const props = withDefaults(
  defineProps<{
    value: string | number
    stagger?: number
  }>(),
  {
    stagger: 0.032,
  },
)

interface DigitToken {
  kind: 'digit'
  key: string
  digit: number
  order: number
}

interface StaticToken {
  kind: 'static'
  key: string
  char: string
}

type CounterToken = DigitToken | StaticToken

const DIGITS = [0, 1, 2, 3, 4, 5, 6, 7, 8, 9] as const

const displayText = computed(() => String(props.value))

const tokens = computed<CounterToken[]>(() => {
  const chars = [...displayText.value]
  let digitCount = 0
  for (const ch of chars) {
    if (ch >= '0' && ch <= '9') digitCount += 1
  }

  let seenDigits = 0
  let seenStatic = 0
  const result: CounterToken[] = []

  for (const ch of chars) {
    if (ch >= '0' && ch <= '9') {
      const placeFromRight = digitCount - 1 - seenDigits
      result.push({
        kind: 'digit',
        key: `digit-${placeFromRight}`,
        digit: Number(ch),
        order: seenDigits,
      })
      seenDigits += 1
    } else {
      result.push({
        kind: 'static',
        key: `static-${seenStatic}-${ch}`,
        char: ch,
      })
      seenStatic += 1
    }
  }

  return result
})

function initialOffset(digit: number): string {
  return digit === 0 ? '10%' : '0%'
}

function targetOffset(digit: number): string {
  return `${-digit * 10}%`
}

function transitionFor(order: number) {
  return {
    type: 'spring' as const,
    stiffness: 260,
    damping: 26,
    mass: 0.85,
    delay: Math.min(order * props.stagger, 0.2),
  }
}
</script>

<template>
  <span class="inline-flex items-baseline tabular-nums" data-test="rolling-counter">
    <span class="sr-only">{{ displayText }}</span>
    <span aria-hidden="true" class="inline-flex items-baseline">
      <template v-for="token in tokens" :key="token.key">
        <span
          v-if="token.kind === 'digit'"
          class="relative inline-flex h-[1em] overflow-hidden align-baseline leading-none"
        >
          <span class="invisible select-none">0</span>
          <motion.span
            data-test="rolling-digit"
            :data-digit="token.digit"
            :initial="{ y: initialOffset(token.digit) }"
            :animate="{ y: targetOffset(token.digit) }"
            :transition="transitionFor(token.order)"
            class="absolute inset-x-0 top-0 flex flex-col will-change-transform"
          >
            <span
              v-for="n in DIGITS"
              :key="n"
              class="h-[1em] leading-none flex items-center justify-center"
            >
              {{ n }}
            </span>
          </motion.span>
        </span>
        <span v-else class="leading-none">{{ token.char }}</span>
      </template>
    </span>
  </span>
</template>
