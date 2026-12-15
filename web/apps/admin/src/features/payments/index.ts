import { resetPaymentsLedgerForTesting } from '@/features/payments/composables/use-payments-ledger'

export type {
  CashOutcome,
  ChannelKind,
  CommissionTier,
  CompanyCollectionAccount,
  CreateCommissionTierInput,
  CreateCompanyAccountInput,
  CreateFareTierRuleInput,
  DriverEarningsRecord,
  FareTierRule,
  PaymentActionResult,
  PaymentMutationResult,
  SaveCommissionTierInput,
  SettlementRecord,
  SettlementResolution,
  SettlementState,
  UpdateCompanyAccountInput,
  WalletLedgerEntry,
} from '@/features/payments/types'

export type {
  DriverEarningsPayload,
  SettlementPayload,
  WalletLedgerPayload,
} from '@/features/payments/data/payments-api'

export { buildQrSvg } from '@/features/payments/domain/svg-receipt'

export {
  CASH_OUTCOME_LABELS,
  SETTLEMENT_STATE_LABELS,
  toDriverEarningsRecord,
  toSettlementRecord,
  toWalletLedgerEntry,
} from '@/features/payments/domain/payment-records'

export {
  MAX_QR_FILE_BYTES,
  validateCommissionTierInput,
  validateCompanyAccountInput,
  validateFareRuleInput,
  validateQrUploadFile,
} from '@/features/payments/domain/validation'

export {
  cashOutcomeTone,
  PAYMENTS_REFRESH_MS,
  settlementStateTone,
  useSettlement,
  useSettlements,
} from '@/features/payments/composables/use-settlements'
export { useDriverEarnings, useWalletLedger } from '@/features/payments/composables/use-wallets'
export {
  useCollectionAccounts,
  useCommissionTiers,
  useFarePricing,
} from '@/features/payments/composables/use-payments-ledger'

export function resetPaymentsForTesting() {
  resetPaymentsLedgerForTesting()
}
