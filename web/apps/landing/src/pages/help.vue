<script setup lang="ts">
import HelpTopicList from '@/features/help/components/HelpTopicList.vue'
import SupportContact from '@/shared/components/SupportContact.vue'
import { DRIVER_HELP_TOPICS, PASSENGER_HELP_TOPICS } from '@/features/help/data/helpTopics'
import LandingLayout from '@/shared/layouts/LandingLayout.vue'
</script>

<template>
  <LandingLayout>
    <div class="mx-auto max-w-2xl px-5 py-12 sm:px-6 sm:py-16">
      <h1 class="text-3xl leading-tight font-bold tracking-[-0.035em] text-neutral-950 sm:text-4xl">
        Help
      </h1>
      <p class="mt-3 text-base text-neutral-600">
        In an emergency, call your local emergency number first.
      </p>

      <HelpTopicList
        id="passengers"
        class="mt-10"
        heading="For passengers"
        :topics="PASSENGER_HELP_TOPICS"
      />
      <HelpTopicList
        id="drivers"
        class="mt-14"
        heading="For drivers"
        :topics="DRIVER_HELP_TOPICS"
      />
      <SupportContact class="mt-12 border-t border-neutral-200/75 pt-8" />
    </div>
  </LandingLayout>
</template>
