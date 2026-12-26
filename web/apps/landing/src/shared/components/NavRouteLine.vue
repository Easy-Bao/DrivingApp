<script setup lang="ts">
import { motion } from 'motion-v'

const ROUTE_SPRING = { type: 'spring', stiffness: 420, damping: 38 } as const
</script>

<template>
  <span class="absolute inset-x-0 bottom-1 flex h-[7px] items-center" aria-hidden="true">
    <motion.span
      layout-id="nav-route-line"
      :transition="ROUTE_SPRING"
      class="absolute inset-x-[3px] h-[2.5px] bg-neutral-950"
    />
    <motion.span
      layout-id="nav-route-start"
      :transition="ROUTE_SPRING"
      class="absolute left-0 size-[7px] rounded-full border-2 border-neutral-950 bg-white"
    />
    <motion.span
      layout-id="nav-route-end"
      :transition="ROUTE_SPRING"
      class="absolute right-0 size-[7px] rounded-full bg-emerald-600"
    />
  </span>
</template>
