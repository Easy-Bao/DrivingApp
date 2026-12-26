<script setup lang="ts">
import SupportContact from '@/shared/components/SupportContact.vue'
import { LEGAL_EFFECTIVE_DATE, type LegalSection } from '@/features/legal/data/legalContent'
import LandingLayout from '@/shared/layouts/LandingLayout.vue'

defineProps<{
  heading: string
  sections: LegalSection[]
}>()
</script>

<template>
  <LandingLayout>
    <article class="mx-auto max-w-2xl px-5 py-12 sm:px-6 sm:py-16">
      <h1
        class="text-3xl leading-tight font-bold tracking-[-0.035em] text-balance text-neutral-950 sm:text-4xl"
      >
        {{ heading }}
      </h1>
      <p class="mt-3 text-sm text-neutral-500">Effective {{ LEGAL_EFFECTIVE_DATE }}</p>

      <ol class="mt-10 space-y-8">
        <li v-for="(section, index) in sections" :key="section.title">
          <h2 class="text-lg font-bold tracking-[-0.02em] text-neutral-950">
            {{ index + 1 }}. {{ section.title }}
          </h2>
          <p class="mt-2 text-base leading-relaxed text-pretty text-neutral-600">
            {{ section.body }}
          </p>
        </li>
      </ol>

      <SupportContact class="mt-10 border-t border-neutral-200/75 pt-8" />
    </article>
  </LandingLayout>
</template>
