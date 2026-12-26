<script setup lang="ts">
import LegalDocument from '@/features/legal/components/LegalDocument.vue'
import { PRIVACY_SECTIONS } from '@/features/legal/data/legalContent'
</script>

<template>
  <LegalDocument heading="RideCo Privacy Policy" :sections="PRIVACY_SECTIONS" />
</template>
