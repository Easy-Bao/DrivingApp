<script setup lang="ts">
const query = defineModel<string>({ required: true })
</script>

<template>
  <form role="search" class="relative max-w-2xl" @submit.prevent>
    <label for="help-search" class="sr-only">Search help</label>
    <svg
      viewBox="0 0 24 24"
      fill="none"
      stroke="currentColor"
      stroke-width="2"
      stroke-linecap="round"
      class="pointer-events-none absolute top-1/2 left-5 size-5 -translate-y-1/2 text-neutral-500"
      aria-hidden="true"
    >
      <circle cx="11" cy="11" r="7" />
      <path d="m20 20-4-4" />
    </svg>
    <input
      id="help-search"
      v-model="query"
      type="search"
      autocomplete="off"
      enterkeyhint="search"
      placeholder="Search, for example lost item"
      class="h-14 w-full rounded-2xl border border-neutral-300 bg-white pr-5 pl-13 text-base text-neutral-950 transition-colors placeholder:text-neutral-500 hover:border-neutral-400 focus:border-neutral-950 focus:ring-1 focus:ring-neutral-950 focus:outline-none [&::-webkit-search-cancel-button]:cursor-pointer [&::-webkit-search-cancel-button]:grayscale"
    />
  </form>
</template>
