import { ref } from 'vue'
import { useAuditLogs } from '@/features/settings'
import { SEED_FAQS } from '@/features/support/data/support.seed'
import type { FaqArticle, SaveFaqInput, SupportActionResult } from '@/features/support/types'

function cloneFaqs(source: readonly FaqArticle[]): FaqArticle[] {
  return source.map((item) => ({ ...item }))
}

const faqsRef = ref<FaqArticle[]>(cloneFaqs(SEED_FAQS))

let nextFaqSequence = SEED_FAQS.length + 1

export function resetFaqArticlesForTesting(): void {
  faqsRef.value = cloneFaqs(SEED_FAQS)
  nextFaqSequence = SEED_FAQS.length + 1
}

export function useFaqArticles() {
  const { appendAuditLog } = useAuditLogs()

  function saveFaq(input: SaveFaqInput): SupportActionResult {
    const question = input.question.trim()
    const answer = input.answer.trim()
    if (!question || !answer) {
      return { ok: false, error: 'Enter both a question heading and helpful answer text.' }
    }

    if (input.id) {
      const target = faqsRef.value.find((faq) => faq.id === input.id)
      if (!target) {
        return { ok: false, error: `FAQ article ${input.id} not found.` }
      }
      target.category = input.category
      target.audience = input.audience
      target.question = question
      target.answer = answer

      appendAuditLog({
        action: 'FAQ_UPDATED',
        targetEntity: target.id,
        severity: 'Info',
        payload: { category: input.category, audience: input.audience, question },
      })
      return { ok: true }
    }

    const nextId = `FAQ-${String(nextFaqSequence).padStart(2, '0')}`
    nextFaqSequence += 1

    faqsRef.value.unshift({
      id: nextId,
      category: input.category,
      audience: input.audience,
      question,
      answer,
      views: 0,
      isPublished: true,
    })

    appendAuditLog({
      action: 'FAQ_CREATED',
      targetEntity: nextId,
      severity: 'Info',
      payload: { category: input.category, audience: input.audience, question },
    })

    return { ok: true }
  }

  function togglePublished(faqId: string): SupportActionResult {
    const target = faqsRef.value.find((faq) => faq.id === faqId)
    if (!target) {
      return { ok: false, error: `FAQ article ${faqId} not found.` }
    }

    target.isPublished = !target.isPublished
    appendAuditLog({
      action: 'FAQ_VISIBILITY_TOGGLED',
      targetEntity: target.id,
      severity: 'Info',
      payload: { isPublished: target.isPublished },
    })
    return { ok: true }
  }

  return {
    faqs: faqsRef,
    saveFaq,
    togglePublished,
  }
}
