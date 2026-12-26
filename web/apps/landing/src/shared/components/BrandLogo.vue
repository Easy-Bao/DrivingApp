<script setup lang="ts">
import mark from '@/assets/rideco-mark.svg'

interface BrandLogoProps {
  size?: 'sm' | 'md'
}

withDefaults(defineProps<BrandLogoProps>(), {
  size: 'md',
})
</script>

<template>
  <span
    class="inline-flex items-center font-bold tracking-[-0.03em] text-neutral-950 select-none"
    :class="size === 'sm' ? 'gap-2 text-[15px]' : 'gap-2.5 text-xl'"
  >
    <img :src="mark" alt="" draggable="false" :class="size === 'sm' ? 'w-6' : 'w-9'" />
    RideCo
  </span>
</template>
