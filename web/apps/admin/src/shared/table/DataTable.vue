<script setup lang="ts">
defineOptions({ inheritAttrs: false })

withDefaults(
  defineProps<{
    fold?: 'wide' | 'compact'
  }>(),
  { fold: 'wide' },
)
</script>

<template>
  <div class="data-table" :data-fold="fold">
    <table v-bind="$attrs" class="w-full text-start text-xs">
      <slot />
    </table>
  </div>
</template>
