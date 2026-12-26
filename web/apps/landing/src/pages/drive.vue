<script setup lang="ts">
import {
  DriverAppBenefits,
  DriverHero,
  DriverQuestions,
  DriverReasons,
  DriverRequirements,
  DriverSignUp,
  DriverSteps,
  DriverVehicles,
} from '@/features/driver-partner'
import { DriverEarningsCalculator } from '@/features/landing-showcase'
import LandingLayout from '@/shared/layouts/LandingLayout.vue'
</script>

<template>
  <LandingLayout>
    <DriverHero />
    <DriverReasons />
    <DriverVehicles />
    <div class="border-y border-neutral-200 bg-neutral-50/70 py-16 sm:py-20">
      <div class="mx-auto max-w-6xl px-5 sm:px-6">
        <DriverEarningsCalculator />
      </div>
    </div>
    <DriverAppBenefits />
    <DriverRequirements />
    <DriverSteps />
    <DriverQuestions />
    <DriverSignUp />
  </LandingLayout>
</template>
