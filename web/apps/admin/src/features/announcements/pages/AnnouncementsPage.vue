<script setup lang="ts">
import { computed, ref } from 'vue'
import {
  ConfirmDialog,
  EmptyTableRow,
  LoadErrorBanner,
  PageHeader,
  StatusBadge,
  ToastBanner,
  formatTimestamp,
  useToast,
} from '@/shared'
import { useAnnouncements, type AnnouncementDraft } from '@/features/announcements'
import {
  ANNOUNCEMENT_AUDIENCES,
  MAX_ANNOUNCEMENT_BODY_LENGTH,
  MAX_ANNOUNCEMENT_TITLE_LENGTH,
  audienceRecipients,
  characterCount,
  normalizeAnnouncementBody,
  normalizeAnnouncementTitle,
  validateAnnouncementDraft,
} from '@/features/announcements/domain/announcements'

const { announcements, loaded, loading, error, refresh, send } = useAnnouncements()
const { message: toastMessage, tone: toastTone, showToast, dismissToast } = useToast('info')

const emptyDraft = (): AnnouncementDraft => ({ audience: 'drivers', title: '', body: '' })
const draft = ref<AnnouncementDraft>(emptyDraft())
const formError = ref('')
const confirming = ref(false)
const sending = ref(false)

const titleLength = computed(() => characterCount(normalizeAnnouncementTitle(draft.value.title)))
const bodyLength = computed(() => characterCount(normalizeAnnouncementBody(draft.value.body)))
const confirmDescription = computed(
  () =>
    `“${normalizeAnnouncementTitle(draft.value.title)}” goes to the app inbox of ${audienceRecipients(draft.value.audience)}. It can't be taken back.`,
)

function reviewBeforeSending() {
  formError.value = ''
  const checked = validateAnnouncementDraft(draft.value)
  if (!checked.ok) {
    formError.value = checked.error
    return
  }
  confirming.value = true
}

async function confirmSend() {
  if (sending.value) return
  sending.value = true
  try {
    const result = await send(draft.value)
    confirming.value = false
    if (!result.ok) {
      formError.value = result.error
      return
    }
    draft.value = emptyDraft()
    showToast(result.message, 'success')
  } finally {
    sending.value = false
  }
}
</script>

<template>
  <div class="space-y-6">
    <PageHeader
      title="Announcements"
      description="Send a short notice to the app inboxes of drivers, riders, or everyone."
    />

    <ToastBanner :message="toastMessage" :tone="toastTone" @dismiss="dismissToast" />
    <LoadErrorBanner :message="error" :retrying="loading" @retry="refresh()" />

    <form
      id="announcement-form"
      class="bg-white border border-neutral-200 rounded-xl shadow-card p-4 sm:p-5 space-y-4 text-xs"
      @submit.prevent="reviewBeforeSending"
    >
      <fieldset>
        <legend class="font-semibold text-neutral-700 mb-2">Send to</legend>
        <div class="flex flex-wrap gap-2">
          <label
            v-for="option in ANNOUNCEMENT_AUDIENCES"
            :key="option.value"
            class="inline-flex items-center gap-2 px-3 py-2 border rounded-lg cursor-pointer has-[:focus-visible]:ring-1 has-[:focus-visible]:ring-neutral-900"
            :class="
              draft.audience === option.value
                ? 'border-neutral-900 bg-neutral-900 text-white'
                : 'border-neutral-200 text-neutral-700 hover:bg-neutral-50'
            "
          >
            <input
              v-model="draft.audience"
              type="radio"
              name="announcement-audience"
              :value="option.value"
              :disabled="sending"
              class="sr-only"
              @change="formError = ''"
            />
            {{ option.label }}
          </label>
        </div>
      </fieldset>

      <div>
        <div class="flex items-center justify-between mb-1">
          <label for="announcement-title" class="font-semibold text-neutral-700">Title</label>
          <span
            class="text-[11px] tabular-nums"
            :class="
              titleLength > MAX_ANNOUNCEMENT_TITLE_LENGTH ? 'text-rose-600' : 'text-neutral-500'
            "
            >{{ titleLength }} / {{ MAX_ANNOUNCEMENT_TITLE_LENGTH }}</span
          >
        </div>
        <input
          id="announcement-title"
          v-model="draft.title"
          type="text"
          :disabled="sending"
          placeholder="Pilot starts Monday"
          class="w-full px-3 py-2 border border-neutral-200 rounded-lg focus:outline-none focus:border-neutral-900 focus:ring-1 focus:ring-neutral-900 disabled:bg-neutral-50 disabled:cursor-not-allowed"
          @input="formError = ''"
        />
      </div>

      <div>
        <div class="flex items-center justify-between mb-1">
          <label for="announcement-body" class="font-semibold text-neutral-700">Message</label>
          <span
            class="text-[11px] tabular-nums"
            :class="
              bodyLength > MAX_ANNOUNCEMENT_BODY_LENGTH ? 'text-rose-600' : 'text-neutral-500'
            "
            >{{ bodyLength }} / {{ MAX_ANNOUNCEMENT_BODY_LENGTH }}</span
          >
        </div>
        <textarea
          id="announcement-body"
          v-model="draft.body"
          rows="4"
          :disabled="sending"
          class="w-full px-3 py-2 border border-neutral-200 rounded-lg resize-y focus:outline-none focus:border-neutral-900 focus:ring-1 focus:ring-neutral-900 disabled:bg-neutral-50 disabled:cursor-not-allowed"
          @input="formError = ''"
        />
      </div>

      <div class="flex flex-col-reverse sm:flex-row sm:items-center sm:justify-between gap-3">
        <p v-if="formError" role="alert" class="text-rose-600 font-medium">{{ formError }}</p>
        <p v-else class="text-neutral-500">
          Goes to {{ audienceRecipients(draft.audience) }}. Sent notices can't be taken back.
        </p>
        <button
          type="submit"
          :disabled="sending"
          class="self-end sm:self-auto px-4 py-2 bg-neutral-900 text-white text-xs font-semibold hover:bg-neutral-800 rounded-lg cursor-pointer press disabled:opacity-50 disabled:cursor-not-allowed"
        >
          Review and Send
        </button>
      </div>
    </form>

    <div class="bg-white border border-neutral-200 overflow-hidden rounded-xl shadow-card">
      <div class="px-4 py-3 border-b border-neutral-100">
        <h2 class="text-sm font-semibold text-neutral-900">Sent Announcements</h2>
      </div>
      <div class="overflow-x-auto">
        <table class="w-full min-w-[640px] text-left text-xs" :aria-busy="loading && !loaded">
          <thead class="bg-neutral-50 text-neutral-500 uppercase border-b border-neutral-100">
            <tr>
              <th class="py-3 px-4">Sent</th>
              <th class="py-3 px-4">To</th>
              <th class="py-3 px-4">Announcement</th>
              <th class="py-3 px-4 text-right">Recipients</th>
            </tr>
          </thead>
          <tbody class="divide-y divide-neutral-100 text-neutral-700">
            <tr v-for="announcement in announcements" :key="announcement.id" class="align-top">
              <td class="py-3 px-4 whitespace-nowrap">
                <div>{{ formatTimestamp(announcement.createdAt) }}</div>
                <div class="text-neutral-500">{{ announcement.sentByName }}</div>
              </td>
              <td class="py-3 px-4">
                <StatusBadge :label="announcement.audienceLabel" tone="neutral" />
              </td>
              <td class="py-3 px-4">
                <div class="font-semibold text-neutral-900">{{ announcement.title }}</div>
                <div class="text-neutral-600 whitespace-pre-line break-words">
                  {{ announcement.body }}
                </div>
              </td>
              <td class="py-3 px-4 text-right font-mono tabular-nums whitespace-nowrap">
                {{ announcement.recipientCount }}
              </td>
            </tr>
            <EmptyTableRow
              v-if="announcements.length === 0 && (loaded || !error)"
              :colspan="4"
              :loading="loading && !loaded"
              illustration="emptyList"
              :title="loaded ? 'No announcements yet' : 'Loading announcements…'"
              :description="loaded ? 'Announcements you send appear here.' : undefined"
            />
          </tbody>
        </table>
      </div>
    </div>

    <ConfirmDialog
      :open="confirming"
      :submitting="sending"
      :close-on-confirm="false"
      title="Send Announcement"
      :description="confirmDescription"
      tone="amber"
      confirm-label="Send Now"
      submitting-label="Sending…"
      @update:open="!$event && !sending && (confirming = false)"
      @confirm="confirmSend"
    />
  </div>
</template>
