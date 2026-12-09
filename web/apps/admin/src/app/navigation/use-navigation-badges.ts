import { computed } from 'vue'
import { useAttentionQueue } from '@/app/navigation/use-attention-queue'

function formatPositiveCount(count: number): string | undefined {
  return count > 0 ? String(count) : undefined
}

export function useNavigationBadges() {
  const { queue } = useAttentionQueue()

  const dynamicBadges = computed<Record<string, string | undefined>>(() =>
    Object.fromEntries(queue.value.map((item) => [item.navId, formatPositiveCount(item.count)])),
  )

  return { dynamicBadges }
}
