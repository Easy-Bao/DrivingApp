<script setup lang="ts">
import { computed, reactive, ref } from 'vue'
import {
  ConfirmDialog,
  DataTable,
  EmptyTableRow,
  LoadErrorBanner,
  PageHeader,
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
const touched = reactive({ title: false, body: false })
const formError = ref('')
const confirming = ref(false)
const sending = ref(false)
const titleInput = ref<HTMLInputElement | null>(null)
const bodyInput = ref<HTMLTextAreaElement | null>(null)

const titleLength = computed(() => characterCount(normalizeAnnouncementTitle(draft.value.title)))
const bodyLength = computed(() => characterCount(normalizeAnnouncementBody(draft.value.body)))

const titleError = computed(() => {
  if (!touched.title) return ''
  const title = normalizeAnnouncementTitle(draft.value.title)
  if (!title) return 'Write a title.'
  if (characterCount(title) > MAX_ANNOUNCEMENT_TITLE_LENGTH) {
    return `Keep the title to ${MAX_ANNOUNCEMENT_TITLE_LENGTH} characters or fewer.`
  }
  return ''
})

const bodyError = computed(() => {
  if (!touched.body) return ''
  const body = normalizeAnnouncementBody(draft.value.body)
  if (!body) return 'Write a message.'
  if (characterCount(body) > MAX_ANNOUNCEMENT_BODY_LENGTH) {
    return `Keep the message to ${MAX_ANNOUNCEMENT_BODY_LENGTH} characters or fewer.`
  }
  return ''
})

const confirmDescription = computed(
  () =>
    `“${normalizeAnnouncementTitle(draft.value.title)}” goes to the app inbox of ${audienceRecipients(draft.value.audience)}. It can't be taken back.`,
)

function reviewBeforeSending() {
  formError.value = ''
  touched.title = true
  touched.body = true
  if (titleError.value) {
    titleInput.value?.focus()
    return
  }
  if (bodyError.value) {
    bodyInput.value?.focus()
    return
  }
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
    touched.title = false
    touched.body = false
    showToast(result.message, 'success')
  } finally {
    sending.value = false
  }
}
</script>

<template>
  <div class="space-y-5">
    <PageHeader title="Announcements" />

    <ToastBanner :message="toastMessage" :tone="toastTone" @dismiss="dismissToast" />
    <LoadErrorBanner :message="error" :retrying="loading" @retry="refresh()" />

    <form
      id="announcement-form"
      novalidate
      class="surface-card p-5 space-y-4 text-xs"
      @submit.prevent="reviewBeforeSending"
    >
      <fieldset>
        <legend class="font-medium text-neutral-700 mb-2">Send to</legend>
        <div class="flex flex-wrap gap-2">
          <label
            v-for="option in ANNOUNCEMENT_AUDIENCES"
            :key="option.value"
            class="h-8 inline-flex items-center px-3 border rounded-lg font-medium cursor-pointer has-[:focus-visible]:ring-1 has-[:focus-visible]:ring-neutral-900"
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
          <label for="announcement-title" class="font-medium text-neutral-700">Title</label>
          <span
            class="text-[11px] tabular-nums"
            :class="
              titleLength > MAX_ANNOUNCEMENT_TITLE_LENGTH ? 'text-rose-600' : 'text-neutral-500'
            "
          >
            {{ titleLength }} / {{ MAX_ANNOUNCEMENT_TITLE_LENGTH }}
          </span>
        </div>
        <input
          id="announcement-title"
          ref="titleInput"
          v-model="draft.title"
          type="text"
          :disabled="sending"
          placeholder="Pilot starts Monday"
          :aria-invalid="Boolean(titleError) || undefined"
          :aria-describedby="titleError ? 'announcement-title-error' : undefined"
          class="w-full h-9 px-3 border rounded-lg focus:outline-none focus:ring-1 disabled:bg-neutral-50 disabled:cursor-not-allowed transition-colors"
          :class="
            titleError
              ? 'border-rose-500 focus:border-rose-600 focus:ring-rose-600'
              : 'border-neutral-300 focus:border-neutral-900 focus:ring-neutral-900'
          "
          @input="formError = ''"
          @blur="touched.title = true"
        />
        <p
          v-if="titleError"
          id="announcement-title-error"
          role="alert"
          class="mt-1 text-[11px] font-medium text-rose-700"
        >
          {{ titleError }}
        </p>
      </div>

      <div>
        <div class="flex items-center justify-between mb-1">
          <label for="announcement-body" class="font-medium text-neutral-700">Message</label>
          <span
            class="text-[11px] tabular-nums"
            :class="
              bodyLength > MAX_ANNOUNCEMENT_BODY_LENGTH ? 'text-rose-600' : 'text-neutral-500'
            "
          >
            {{ bodyLength }} / {{ MAX_ANNOUNCEMENT_BODY_LENGTH }}
          </span>
        </div>
        <textarea
          id="announcement-body"
          ref="bodyInput"
          v-model="draft.body"
          rows="4"
          :disabled="sending"
          :aria-invalid="Boolean(bodyError) || undefined"
          :aria-describedby="bodyError ? 'announcement-body-error' : undefined"
          class="w-full px-3 py-2 border rounded-lg resize-y focus:outline-none focus:ring-1 disabled:bg-neutral-50 disabled:cursor-not-allowed transition-colors"
          :class="
            bodyError
              ? 'border-rose-500 focus:border-rose-600 focus:ring-rose-600'
              : 'border-neutral-300 focus:border-neutral-900 focus:ring-neutral-900'
          "
          @input="formError = ''"
          @blur="touched.body = true"
        />
        <p
          v-if="bodyError"
          id="announcement-body-error"
          role="alert"
          class="mt-1 text-[11px] font-medium text-rose-700"
        >
          {{ bodyError }}
        </p>
      </div>

      <div class="flex flex-col-reverse sm:flex-row sm:items-center sm:justify-between gap-3">
        <p v-if="formError" role="alert" class="text-rose-700 font-medium">{{ formError }}</p>
        <span v-else />
        <button
          type="submit"
          :disabled="sending"
          class="self-end sm:self-auto h-8 px-4 bg-neutral-900 text-white text-xs font-semibold hover:bg-neutral-800 rounded-lg cursor-pointer press disabled:opacity-50 disabled:cursor-not-allowed"
        >
          Review and Send
        </button>
      </div>
    </form>

    <div class="surface-card overflow-hidden">
      <div class="px-4 py-3 border-b border-neutral-100">
        <h2 class="text-sm font-semibold text-neutral-900">Sent Announcements</h2>
      </div>
      <DataTable fold="compact" :aria-busy="loading && !loaded">
        <thead class="bg-neutral-50/70 text-neutral-500 border-b border-neutral-100 font-medium">
          <tr>
            <th class="py-2.5 px-4">Sent</th>
            <th class="py-2.5 px-4">To</th>
            <th class="py-2.5 px-4">Announcement</th>
            <th class="py-2.5 px-4 text-end">Recipients</th>
          </tr>
        </thead>
        <tbody class="divide-y divide-neutral-100 text-neutral-700">
          <tr v-for="announcement in announcements" :key="announcement.id" class="align-top">
            <td class="py-3 px-4 whitespace-nowrap">
              <div>{{ formatTimestamp(announcement.createdAt) }}</div>
              <div class="text-neutral-500">{{ announcement.sentByName }}</div>
            </td>
            <td data-label="To" class="py-3 px-4 text-neutral-700 whitespace-nowrap">
              {{ announcement.audienceLabel }}
            </td>
            <td data-wide data-label="Announcement" class="py-3 px-4">
              <div class="font-semibold text-neutral-900">{{ announcement.title }}</div>
              <div class="text-neutral-600 whitespace-pre-line break-words">
                {{ announcement.body }}
              </div>
            </td>
            <td
              data-label="Recipients"
              class="py-3 px-4 text-end tabular-nums whitespace-nowrap text-neutral-900"
            >
              {{ announcement.recipientCount }}
            </td>
          </tr>
          <EmptyTableRow
            v-if="announcements.length === 0 && (loaded || !error)"
            :colspan="4"
            :loading="loading && !loaded"
            :title="loaded ? 'No announcements yet' : 'Loading announcements…'"
            :description="loaded ? 'Sent announcements appear here.' : undefined"
          />
        </tbody>
      </DataTable>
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
