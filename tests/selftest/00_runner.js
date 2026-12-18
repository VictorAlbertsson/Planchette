// priority: 100
// Planchette's test server only (run.sh copies tests/selftest/*.js into kubejs/server_scripts). The test runner: the
// other files register their checks, and this script runs them once the server has started, prints one line per
// check to the KubeJS server log, and stops the server.
//   plCheck(name, server => ({ ok: ..., detail: '...' }))   one check
//   plTest(name, server => { ... })    any number of checks, reported with plReport(name, ok, detail) or
//                                      plSkip(name, why)
//   plLater(ticks, server => { ... })  from inside a test: runs later, for checks that need the world to move on
// Output: "[SELFTEST] PASS|FAIL|SKIP name: detail", then "[SELFTEST] DONE p passed, f failed, s skipped".
// A test that throws, Java errors included, fails under its name, with the cause and where it was thrown.
// PL_JAR (00_build.js, written by run.sh) names the Planchette jar under test, or is null when none is built.
// Names carry a pl prefix: KubeJS server scripts share one scope. In Rhino, declare variables inside blocks with let:
// a const there can fail with "redeclaration of var".
const $PlFutureTask = Java.loadClass('java.util.concurrent.FutureTask')

const PL = { tick: 0, start: 20, timeout: 2400, tests: [], later: [], pass: 0, fail: 0, skip: 0, done: false }

function plLog(m) { console.info('[SELFTEST] ' + m) }
function plReport(name, ok, detail) {
  if (ok) PL.pass++; else PL.fail++
  plLog((ok ? 'PASS ' : 'FAIL ') + name + (detail ? ': ' + detail : ''))
}
function plSkip(name, why) { PL.skip++; plLog('SKIP ' + name + (why ? ': ' + why : '')) }
function plTest(name, fn) { PL.tests.push({ name: name, fn: fn }) }
function plCheck(name, fn) { plTest(name, server => { let r = fn(server); plReport(name, r.ok, r.detail) }) }
function plLater(ticks, fn, name) { PL.later.push({ at: PL.tick + ticks, fn: fn, name: name || 'a later check' }) }

// Runs fn, catching Java errors too (Rhino lets those through a JS catch): FutureTask stores whatever fn throws, and
// get() rethrows it wrapped in a catchable ExecutionException.
function plGuarded(name, fn) {
  let task = new $PlFutureTask(() => { fn(); return true })
  task.run()
  try { task.get() } catch (e) {
    let javaError = e.javaException ? e.javaException : e
    let cause = javaError.getCause ? javaError.getCause() : null
    while (cause != null && cause.getCause && cause.getCause() != null && cause.getCause() != cause) cause = cause.getCause()
    plReport(name, false, 'threw ' + (cause != null ? String(cause) : String(e)))
    if (cause != null && cause.getStackTrace) {
      let frames = cause.getStackTrace()
      for (let i = 0; i < frames.length && i < 16; i++) plLog('    at ' + frames[i])
    }
  }
}

ServerEvents.tick(event => {
  let server = event.server
  PL.tick++
  if (PL.done) return
  if (PL.tick == PL.start) {
    plLog('start: ' + PL.tests.length + ' tests; Planchette: ' + (PL_JAR || 'none built yet'))
    PL.tests.forEach(t => plGuarded(t.name, () => t.fn(server)))
  } else if (PL.tick > PL.start) {
    let due = PL.later.filter(l => l.at <= PL.tick)
    PL.later = PL.later.filter(l => l.at > PL.tick)
    due.forEach(l => plGuarded(l.name, () => l.fn(server)))
  }
  let timedOut = PL.tick >= PL.timeout
  if ((PL.tick > PL.start && PL.later.length == 0) || timedOut) {
    if (timedOut) plReport('runner', false, 'timed out after ' + PL.tick + ' ticks, ' + PL.later.length + ' checks still waiting')
    plLog('DONE ' + PL.pass + ' passed, ' + PL.fail + ' failed, ' + PL.skip + ' skipped')
    PL.done = true
    server.halt(false)
  }
})
