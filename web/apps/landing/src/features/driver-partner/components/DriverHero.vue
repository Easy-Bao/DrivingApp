<script setup lang="ts">
import DriverAppLink from '@/features/driver-partner/components/DriverAppLink.vue'
import { DriverAppPreview } from '@/features/landing-showcase'
</script>

<template>
  <section class="bg-white">
    <div
      class="mx-auto grid max-w-6xl items-center gap-14 px-5 py-14 sm:px-6 sm:py-20 lg:grid-cols-12 lg:gap-12 lg:py-10"
    >
      <div class="lg:col-span-7">
        <h1
          class="max-w-xl text-4xl leading-[1.06] font-bold tracking-[-0.035em] text-balance text-neutral-950 sm:text-5xl lg:text-[3.5rem]"
        >
          Be a RideCo driver.
        </h1>
        <p class="mt-5 max-w-md text-base leading-relaxed text-pretty text-neutral-600 sm:text-lg">
          Earn with your Bao Bao or tricycle in Pagadian. Passengers pay you in cash, and you keep
          all of it.
        </p>
        <div class="mt-8 flex flex-wrap items-center gap-x-6 gap-y-3">
          <DriverAppLink />
          <a
            href="#requirements"
            class="inline-flex min-h-12 items-center text-sm font-semibold text-neutral-950 underline underline-offset-4 hover:text-neutral-600"
          >
            What you need
          </a>
        </div>
      </div>
      <div class="flex justify-center lg:col-span-5 lg:justify-end">
        <DriverAppPreview />
      </div>
    </div>
  </section>
</template>
