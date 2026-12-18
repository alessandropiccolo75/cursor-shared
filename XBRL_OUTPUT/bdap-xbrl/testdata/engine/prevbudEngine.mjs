/**
 * Motore PREVBUD offline – regole Laimburg verificate nel mandato.
 * Specchio logico di ZCL_BDAP_XBRL + MAPPING + XML (senza accesso SAP).
 */

import fs from 'node:fs'
import path from 'node:path'
import { fileURLToPath } from 'node:url'

const __dirname = path.dirname(fileURLToPath(import.meta.url))
const TESTDATA = path.resolve(__dirname, '..')

export function loadJson(name) {
  return JSON.parse(fs.readFileSync(path.join(TESTDATA, name), 'utf8'))
}

export function round2(n) {
  return Math.round((Number(n) + Number.EPSILON) * 100) / 100
}

export function formatAmount(n) {
  return round2(n).toFixed(2)
}

/** Converte saldo SAP ricavo (negativo) in importo XBRL positivo. */
export function sapRevenueToXbrl(amount) {
  return round2(Math.abs(Number(amount)))
}

export function aggregateFromAccounts(contiSap, accountToVoce, signPolicy) {
  const voci = {}
  for (const [acct, amount] of Object.entries(contiSap)) {
    const voce = accountToVoce[acct]
    if (!voce) continue
    const isRevenue = String(voce).startsWith('A')
    let xbrlAmount = Number(amount)
    if (isRevenue && signPolicy?.revenueAccountsNegateForXbrl) {
      xbrlAmount = sapRevenueToXbrl(amount)
    } else {
      xbrlAmount = round2(Math.abs(Number(amount)))
    }
    voci[voce] = round2((voci[voce] || 0) + xbrlAmount)
  }
  return voci
}

export function computeTotals(voci) {
  const a1 = round2(voci.A1 || 0)
  const a5 = round2(voci.A5 || 0)
  const totaleValoreProduzione = round2(a1 + a5)
  const b6 = round2(voci.B6 || 0)
  const b7 = round2(voci.B7 || 0)
  const b8 = round2(voci.B8 || 0)
  const b9e = round2(voci.B9e || 0)
  const b13 = round2(voci.B13 || 0)
  const b14 = round2(voci.B14 || 0)
  const totaleCostiPersonale = b9e
  const totaleCostiProduzione = round2(b6 + b7 + b8 + b9e + b13 + b14)
  const differenza = round2(totaleValoreProduzione - totaleCostiProduzione)
  return {
    A1: a1,
    A5: a5,
    A5_TOT: a5,
    A_TOT: totaleValoreProduzione,
    B6: b6,
    B7: b7,
    B8: b8,
    B9e: b9e,
    B9_TOT: totaleCostiPersonale,
    B13: b13,
    B14: b14,
    B_TOT: totaleCostiProduzione,
    DIFF: differenza,
    totaleValoreProduzione,
    totaleCostiProduzione,
  }
}

export function buildFileName(anno, codiceBdap) {
  return `${anno}${String(codiceBdap).trim()}PREVBUD.xbrl`
}

export function buildPrevbudXbrl({ codiceBdap, anno, totals, comparative }) {
  const prev = anno - 1
  const code = String(codiceBdap).trim()
  const map = loadJson('mapping-laimburg-prevbud.json').voceToConcept

  const facts = []
  const push = (voceKey, yearTotals, ctxYear) => {
    const concept = map[voceKey]
    if (!concept) return
    const val = yearTotals[voceKey]
    if (val === undefined || val === null) return
    // Laimburg omette zeri: qui emettiamo solo se != 0 o se totale
    if (Number(val) === 0 && !['A_TOT', 'B_TOT', 'DIFF', 'A5_TOT', 'B9_TOT'].includes(voceKey)) {
      return
    }
    facts.push(
      `  <itcc-ci:${concept} decimals="2" unitRef="EUR" contextRef="c${ctxYear}_d">${formatAmount(val)}</itcc-ci:${concept}>`,
    )
  }

  const order = ['A1', 'A5', 'A5_TOT', 'A_TOT', 'B6', 'B7', 'B8', 'B9e', 'B9_TOT', 'B13', 'B14', 'B_TOT', 'DIFF']
  for (const key of order) {
    push(key, totals, anno)
    if (comparative) push(key, comparative, prev)
  }

  return `<?xml version="1.0" encoding="UTF-8"?>
<xbrli:xbrl xmlns:xbrli="http://www.xbrl.org/2003/instance" xmlns:iso4217="http://www.xbrl.org/2003/iso4217" xmlns:itcc-ci="http://www.infocamere.it/itnn/fr/itcc/ci/2018-11-04" xmlns:linkbase="http://www.xbrl.org/2003/linkbase" xmlns:xlink="http://www.w3.org/1999/xlink">
  <linkbase:schemaRef xlink:type="simple" xlink:arcrole="http://www.w3.org/1999/xlink/properties/linkbase" xlink:href="itcc-ci-ese-2018-11-04.xsd" />
  <xbrli:context id="c${anno}_i">
    <xbrli:entity>
      <xbrli:identifier scheme="http://www.rgs.mef.gov.it/xbrl/idente/codicebdap">${code}</xbrli:identifier>
    </xbrli:entity>
    <xbrli:period>
      <xbrli:instant>${anno}-12-31</xbrli:instant>
    </xbrli:period>
  </xbrli:context>
  <xbrli:context id="c${prev}_i">
    <xbrli:entity>
      <xbrli:identifier scheme="http://www.rgs.mef.gov.it/xbrl/idente/codicebdap">${code}</xbrli:identifier>
    </xbrli:entity>
    <xbrli:period>
      <xbrli:instant>${prev}-12-31</xbrli:instant>
    </xbrli:period>
  </xbrli:context>
  <xbrli:context id="c${anno}_d">
    <xbrli:entity>
      <xbrli:identifier scheme="http://www.rgs.mef.gov.it/xbrl/idente/codicebdap">${code}</xbrli:identifier>
    </xbrli:entity>
    <xbrli:period>
      <xbrli:startDate>${anno}-01-01</xbrli:startDate>
      <xbrli:endDate>${anno}-12-31</xbrli:endDate>
    </xbrli:period>
  </xbrli:context>
  <xbrli:context id="c${prev}_d">
    <xbrli:entity>
      <xbrli:identifier scheme="http://www.rgs.mef.gov.it/xbrl/idente/codicebdap">${code}</xbrli:identifier>
    </xbrli:entity>
    <xbrli:period>
      <xbrli:startDate>${prev}-01-01</xbrli:startDate>
      <xbrli:endDate>${prev}-12-31</xbrli:endDate>
    </xbrli:period>
  </xbrli:context>
  <xbrli:unit id="EUR">
    <xbrli:measure>iso4217:EUR</xbrli:measure>
  </xbrli:unit>
${facts.join('\n')}
</xbrli:xbrl>
`
}

export function runPrevbudFromExpected(yearFile) {
  const expected = loadJson(yearFile)
  const mapping = loadJson('mapping-laimburg-prevbud.json')
  let totals
  if (expected.contiSap) {
    const voci = aggregateFromAccounts(
      expected.contiSap,
      mapping.accountToVoce,
      mapping.signPolicy,
    )
    totals = computeTotals(voci)
  } else {
    totals = computeTotals(expected.voci)
  }
  const fileName = buildFileName(expected.anno, expected.codiceBdap)
  const xml = buildPrevbudXbrl({
    codiceBdap: expected.codiceBdap,
    anno: expected.anno,
    totals,
    comparative: null,
  })
  return { expected, totals, fileName, xml }
}
