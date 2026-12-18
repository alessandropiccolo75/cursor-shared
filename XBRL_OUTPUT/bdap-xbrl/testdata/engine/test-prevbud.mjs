import assert from 'node:assert/strict'
import fs from 'node:fs'
import path from 'node:path'
import { fileURLToPath } from 'node:url'
import {
  buildFileName,
  computeTotals,
  formatAmount,
  loadJson,
  runPrevbudFromExpected,
} from './prevbudEngine.mjs'

const __dirname = path.dirname(fileURLToPath(import.meta.url))
const artifacts = path.resolve(__dirname, '../../artifacts')

function almostEqual(a, b) {
  return Math.abs(Number(a) - Number(b)) < 0.005
}

let failed = 0
function check(name, cond, detail = '') {
  if (cond) {
    console.log(`OK  ${name}`)
  } else {
    failed += 1
    console.error(`FAIL ${name}${detail ? ` — ${detail}` : ''}`)
  }
}

// --- 2025 from accounts ---
{
  const { expected, totals, fileName, xml } = runPrevbudFromExpected('expected-prevbud-2025.json')
  check('2025 A1', almostEqual(totals.A1, expected.voci.A1), `${totals.A1} vs ${expected.voci.A1}`)
  check('2025 A5', almostEqual(totals.A5, expected.voci.A5), `${totals.A5} vs ${expected.voci.A5}`)
  check(
    '2025 totale VP',
    almostEqual(totals.totaleValoreProduzione, expected.totaleValoreProduzione),
    `${totals.totaleValoreProduzione} vs ${expected.totaleValoreProduzione}`,
  )
  check(
    '2025 totale costi',
    almostEqual(totals.totaleCostiProduzione, expected.totaleCostiProduzione),
    `${totals.totaleCostiProduzione} vs ${expected.totaleCostiProduzione}`,
  )
  check('2025 pareggio', almostEqual(totals.DIFF, 0), String(totals.DIFF))
  check('2025 fileName', fileName === expected.fileName, fileName)
  check('2025 xml schemaRef', xml.includes('itcc-ci-ese-2018-11-04.xsd'))
  check('2025 xml codice BDAP', xml.includes(expected.codiceBdap))
  fs.mkdirSync(artifacts, { recursive: true })
  fs.writeFileSync(path.join(artifacts, fileName), xml, 'utf8')
}

// --- 2026 from voci ---
{
  const { expected, totals, fileName, xml } = runPrevbudFromExpected('expected-prevbud-2026.json')
  for (const [k, v] of Object.entries(expected.voci)) {
    check(`2026 ${k}`, almostEqual(totals[k], v), `${totals[k]} vs ${v}`)
  }
  check(
    '2026 totale VP',
    almostEqual(totals.totaleValoreProduzione, expected.totaleValoreProduzione),
  )
  check(
    '2026 totale costi',
    almostEqual(totals.totaleCostiProduzione, expected.totaleCostiProduzione),
  )
  check('2026 pareggio', almostEqual(totals.DIFF, 0))
  check('2026 fileName', fileName === expected.fileName)
  fs.writeFileSync(path.join(artifacts, fileName), xml, 'utf8')
}

// --- naming helper ---
check(
  'naming helper',
  buildFileName(2027, '227543112942993401') === '2027227543112942993401PREVBUD.xbrl',
)

check('formatAmount', formatAmount(54775965.5) === '54775965.50')

const mapping = loadJson('mapping-laimburg-prevbud.json')
check('exception E240000200 → B10d', mapping.accountToVoce.E240000200 === 'B10d')

if (failed > 0) {
  console.error(`\n${failed} test falliti`)
  process.exit(1)
}
console.log('\nTutti i test PREVBUD offline superati.')
