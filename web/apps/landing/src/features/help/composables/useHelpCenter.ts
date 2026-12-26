import { computed, ref, watch } from 'vue'
import { useRoute } from 'vue-router'
import {
  HELP_AUDIENCES,
  type HelpAudienceId,
  type HelpGroup,
  type HelpTopic,
} from '@/features/help/data/helpTopics'

function audienceFromHash(hash: string): HelpAudienceId {
  return hash === '#drivers' ? 'drivers' : 'passengers'
}

function matches(topic: HelpTopic, words: string[]) {
  const text = [topic.question, ...(topic.steps ?? []), topic.answer, topic.keywords]
    .join(' ')
    .toLowerCase()
  return words.every((word) => text.includes(word))
}

export function useHelpCenter() {
  const route = useRoute()
  const query = ref('')
  const audienceId = ref<HelpAudienceId>(audienceFromHash(route.hash))

  watch(
    () => route.hash,
    (hash) => {
      audienceId.value = audienceFromHash(hash)
    },
  )

  const words = computed(() => query.value.toLowerCase().split(/\s+/).filter(Boolean))
  const isSearching = computed(() => words.value.length > 0)

  const groups = computed<HelpGroup[]>(() => {
    if (!isSearching.value) {
      return HELP_AUDIENCES.find((audience) => audience.id === audienceId.value)?.groups ?? []
    }
    return HELP_AUDIENCES.map((audience) => ({
      title: `For ${audience.label.toLowerCase()}`,
      topics: audience.groups
        .flatMap((group) => group.topics)
        .filter((topic) => matches(topic, words.value)),
    })).filter((group) => group.topics.length > 0)
  })

  const resultCount = computed(() =>
    groups.value.reduce((total, group) => total + group.topics.length, 0),
  )

  function selectAudience(id: HelpAudienceId) {
    audienceId.value = id
    window.history.replaceState(window.history.state, '', `#${id}`)
  }

  return { query, audienceId, isSearching, groups, resultCount, selectAudience }
}
