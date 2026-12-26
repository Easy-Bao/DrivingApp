<script setup lang="ts">
import HelpAudienceTabs from '@/features/help/components/HelpAudienceTabs.vue'
import HelpContact from '@/features/help/components/HelpContact.vue'
import HelpSearch from '@/features/help/components/HelpSearch.vue'
import HelpTopicGroup from '@/features/help/components/HelpTopicGroup.vue'
import { useHelpCenter } from '@/features/help/composables/useHelpCenter'
import LandingLayout from '@/shared/layouts/LandingLayout.vue'

const { query, audienceId, isSearching, groups, resultCount, selectAudience } = useHelpCenter()
</script>

<template>
  <LandingLayout>
    <section class="border-b border-neutral-200 bg-neutral-50/70 pt-12 sm:pt-20">
      <div class="mx-auto max-w-6xl px-5 sm:px-6">
        <h1
          class="text-4xl leading-tight font-bold tracking-[-0.035em] text-balance text-neutral-950 sm:text-5xl"
        >
          How can we help?
        </h1>
        <HelpSearch v-model="query" class="mt-7" />
        <p class="mt-4 text-base text-neutral-600">
          In an emergency, call
          <a
            href="tel:911"
            class="font-semibold text-neutral-950 underline underline-offset-4 hover:text-neutral-600"
            >911</a
          >
          first.
        </p>

        <div class="mt-8 min-h-14 sm:mt-12">
          <HelpAudienceTabs v-show="!isSearching" :selected="audienceId" @select="selectAudience" />
          <p
            role="status"
            :class="
              isSearching
                ? 'flex h-14 items-center text-base font-semibold text-neutral-950'
                : 'sr-only'
            "
          >
            <template v-if="isSearching">
              {{
                resultCount === 0
                  ? 'No answers found'
                  : `${resultCount} ${resultCount === 1 ? 'answer' : 'answers'}`
              }}
            </template>
          </p>
        </div>
      </div>
    </section>

    <div class="mx-auto max-w-6xl px-5 py-12 sm:px-6 sm:py-16">
      <div
        id="help-answers"
        :role="isSearching ? undefined : 'tabpanel'"
        :aria-labelledby="isSearching ? undefined : audienceId"
        class="space-y-10"
      >
        <HelpTopicGroup
          v-for="(group, index) in groups"
          :id="`help-group-${index}`"
          :key="`${isSearching ? 'search' : audienceId}-${group.title}`"
          :group="group"
          :starts-open="isSearching && resultCount === 1"
        />
        <p v-if="resultCount === 0" class="text-base text-neutral-600">Try another word.</p>
      </div>
      <HelpContact class="mt-14 sm:mt-20" />
    </div>
  </LandingLayout>
</template>
