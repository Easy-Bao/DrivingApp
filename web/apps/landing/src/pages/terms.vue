<script setup lang="ts">
import LegalDocument from '@/features/legal/components/LegalDocument.vue'
import { TERMS_SECTIONS } from '@/features/legal/data/legalContent'
</script>

<template>
  <LegalDocument heading="RideCo Terms of Service" :sections="TERMS_SECTIONS" />
</template>
