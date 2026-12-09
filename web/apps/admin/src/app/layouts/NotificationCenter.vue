<script setup lang="ts">
import { computed, onBeforeUnmount, ref, useId, watch } from 'vue'
import { useRoute } from 'vue-router'
import { Icon } from '@iconify/vue'
import { useAttentionQueue, type AttentionTone } from '@/app/navigation/use-attention-queue'
import { canRoleAccessPath, useAuthSession } from '@/core'

const route = useRoute()
const authSession = useAuthSession()
const { queue } = useAttentionQueue()

const panelId = useId()
const headingId = useId()
const isOpen = ref(false)
const rootRef = ref<HTMLDivElement | null>(null)
const triggerRef = ref<HTMLButtonElement | null>(null)

const pendingItems = computed(() => {
  const role = authSession.value.role
  if (!role) return []
  return queue.value.filter((item) => item.count > 0 && canRoleAccessPath(role, item.path))
})

const totalPending = computed(() => pendingItems.value.reduce((sum, item) => sum + item.count, 0))
const hasUrgent = computed(() => pendingItems.value.some((item) => item.tone === 'danger'))
const badgeLabel = computed(() => (totalPending.value > 99 ? '99+' : String(totalPending.value)))

const triggerLabel = computed(() =>
  totalPending.value > 0
    ? `Notifications, ${totalPending.value} items need attention`
    : 'Notifications, all caught up',
)

const toneClasses: Record<AttentionTone, string> = {
  danger: 'bg-rose-50 text-rose-600 ring-rose-600/15',
  warning: 'bg-amber-50 text-amber-600 ring-amber-600/15',
  neutral: 'bg-neutral-100 text-neutral-500 ring-neutral-500/10',
}

function closePanel(restoreFocus = false): void {
  if (!isOpen.value) return
  isOpen.value = false
  if (restoreFocus) triggerRef.value?.focus()
}

function togglePanel(): void {
  isOpen.value = !isOpen.value
}

function onDocumentPointerDown(event: PointerEvent): void {
  const target = event.target as Node | null
  if (target && rootRef.value?.contains(target)) return
  closePanel()
}

function onDocumentKeydown(event: KeyboardEvent): void {
  if (event.key === 'Escape') closePanel(true)
}

watch(isOpen, (open) => {
  if (typeof document === 'undefined') return
  if (open) {
    document.addEventListener('pointerdown', onDocumentPointerDown, true)
    document.addEventListener('keydown', onDocumentKeydown)
  } else {
    document.removeEventListener('pointerdown', onDocumentPointerDown, true)
    document.removeEventListener('keydown', onDocumentKeydown)
  }
})

watch(
  () => route.path,
  () => closePanel(),
)

onBeforeUnmount(() => {
  if (typeof document === 'undefined') return
  document.removeEventListener('pointerdown', onDocumentPointerDown, true)
  document.removeEventListener('keydown', onDocumentKeydown)
})
</script>

<template>
  <div ref="rootRef" class="relative">
    <button
      ref="triggerRef"
      type="button"
      data-test="notification-trigger"
      class="relative size-9 flex items-center justify-center rounded-lg transition-colors cursor-pointer"
      :class="
        isOpen
          ? 'bg-neutral-100 text-neutral-900'
          : 'text-neutral-600 hover:bg-neutral-100 hover:text-neutral-900'
      "
      :aria-label="triggerLabel"
      :aria-expanded="isOpen"
      :aria-controls="isOpen ? panelId : undefined"
      aria-haspopup="dialog"
      @click="togglePanel"
    >
      <Icon icon="lucide:bell" class="text-[17px]" aria-hidden="true" />
      <span
        v-if="totalPending > 0"
        data-test="notification-count"
        class="absolute top-1 right-1 min-w-4 h-4 px-1 flex items-center justify-center rounded-full text-[9px] font-semibold leading-none tabular-nums text-white ring-2 ring-white"
        :class="hasUrgent ? 'bg-rose-600' : 'bg-neutral-900'"
      >
        {{ badgeLabel }}
      </span>
    </button>

    <Transition name="popover">
      <div
        v-if="isOpen"
        :id="panelId"
        role="dialog"
        :aria-labelledby="headingId"
        class="absolute right-0 top-full mt-2 z-50 w-[min(22rem,calc(100vw-1.5rem))] origin-top-right rounded-xl bg-white shadow-raised ring-1 ring-neutral-950/8 overflow-hidden"
      >
        <div class="px-4 pt-3.5 pb-2.5">
          <h2 :id="headingId" class="text-[13px] font-semibold text-neutral-900">
            Needs attention
          </h2>
        </div>

        <ul v-if="pendingItems.length > 0" class="px-1.5 pb-1.5 space-y-0.5">
          <li v-for="item in pendingItems" :key="item.navId">
            <RouterLink
              :to="item.path"
              class="flex items-center gap-3 rounded-lg px-2.5 py-2 hover:bg-neutral-50 transition-colors"
              @click="closePanel()"
            >
              <span
                class="size-8 shrink-0 flex items-center justify-center rounded-lg ring-1 ring-inset"
                :class="toneClasses[item.tone]"
              >
                <Icon :icon="item.icon" class="text-[15px]" aria-hidden="true" />
              </span>
              <span class="flex-1 min-w-0 text-[13px] text-neutral-700 truncate">
                {{ item.label }}
              </span>
              <span
                class="min-w-6 h-6 px-1.5 flex items-center justify-center rounded-full text-[11px] font-semibold tabular-nums"
                :class="
                  item.tone === 'danger'
                    ? 'bg-rose-600 text-white'
                    : 'bg-neutral-100 text-neutral-700'
                "
              >
                {{ item.count }}
              </span>
            </RouterLink>
          </li>
        </ul>

        <div v-else class="px-4 pb-6 pt-3 flex flex-col items-center text-center gap-2">
          <span
            class="size-10 flex items-center justify-center rounded-full bg-emerald-50 text-emerald-600 ring-4 ring-emerald-50/50"
          >
            <Icon icon="lucide:check" class="text-base" aria-hidden="true" />
          </span>
          <p class="text-[13px] font-medium text-neutral-800">All caught up</p>
          <p class="text-xs text-neutral-500">No queues need attention right now.</p>
        </div>
      </div>
    </Transition>
  </div>
</template>
