import { escapeXml } from '@/shared'

export function buildQrSvg(merchantCode: string, accentHex: string): string {
  const safeAccent = /^#[0-9a-fA-F]{3,8}$/.test(accentHex) ? accentHex : '#171717'
  const svg = `<svg xmlns="http://www.w3.org/2000/svg" width="180" height="180" viewBox="0 0 180 180">
  <rect width="180" height="180" fill="#ffffff"/>
  <rect x="8" y="8" width="164" height="164" fill="#ffffff" stroke="#e5e5e5" stroke-width="2"/>
  <rect x="20" y="20" width="38" height="38" fill="none" stroke="${safeAccent}" stroke-width="6"/>
  <rect x="31" y="31" width="16" height="16" fill="#171717"/>
  <rect x="122" y="20" width="38" height="38" fill="none" stroke="${safeAccent}" stroke-width="6"/>
  <rect x="133" y="31" width="16" height="16" fill="#171717"/>
  <rect x="20" y="122" width="38" height="38" fill="none" stroke="${safeAccent}" stroke-width="6"/>
  <rect x="31" y="133" width="16" height="16" fill="#171717"/>
  <rect x="74" y="24" width="10" height="10" fill="#171717"/>
  <rect x="92" y="24" width="14" height="10" fill="${safeAccent}"/>
  <rect x="74" y="42" width="30" height="10" fill="#171717"/>
  <rect x="24" y="74" width="14" height="12" fill="#171717"/>
  <rect x="46" y="74" width="18" height="12" fill="${safeAccent}"/>
  <rect x="74" y="74" width="32" height="32" fill="#171717"/>
  <rect x="82" y="82" width="16" height="16" fill="#ffffff"/>
  <rect x="116" y="74" width="16" height="12" fill="#171717"/>
  <rect x="140" y="74" width="16" height="12" fill="${safeAccent}"/>
  <rect x="74" y="120" width="22" height="12" fill="${safeAccent}"/>
  <rect x="106" y="120" width="20" height="12" fill="#171717"/>
  <rect x="136" y="120" width="18" height="26" fill="#171717"/>
  <rect x="74" y="140" width="44" height="12" fill="#171717"/>
  <text x="90" y="168" font-family="monospace" font-size="9" font-weight="bold" fill="#171717" text-anchor="middle">${escapeXml(merchantCode)}</text>
</svg>`
  return `data:image/svg+xml;utf8,${encodeURIComponent(svg)}`
}
