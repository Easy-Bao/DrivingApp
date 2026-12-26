<script setup lang="ts">
import { MotionConfig } from 'motion-v'
import { RouterView } from 'vue-router'
</script>

<template>
  <MotionConfig reduced-motion="user">
    <RouterView v-slot="{ Component, route }">
      <component :is="Component" :key="route.path" />
    </RouterView>
  </MotionConfig>
</template>
