// Planchette's test server only. Checks of the harness itself, which also show how tests are written.
// harness_mods: the Hex Casting stack and KubeJS are loaded.
// harness_cast: a hex cast through Hex's own machinery (a fake player casting from a staff: 2 + 3) leaves 5. Planchette's
//   tests will cast boards' views and updates the same way.
// planchette_loaded: Planchette itself is loaded; skipped while there is no build in build/libs.
const $PlArrayList = Java.loadClass('java.util.ArrayList')
const $PlHand = Java.loadClass('net.minecraft.world.InteractionHand')
const $PlFakePlayers = Java.loadClass('net.neoforged.neoforge.common.util.FakePlayerFactory')
const $PlCastingVM = Java.loadClass('at.petrak.hexcasting.api.casting.eval.vm.CastingVM')
const $PlCastingImage = Java.loadClass('at.petrak.hexcasting.api.casting.eval.vm.CastingImage')
const $PlStaffCastEnv = Java.loadClass('at.petrak.hexcasting.api.casting.eval.env.StaffCastEnv')
const $PlPatternIota = Java.loadClass('at.petrak.hexcasting.api.casting.iota.PatternIota')
const $PlDoubleIota = Java.loadClass('at.petrak.hexcasting.api.casting.iota.DoubleIota')
const $PlHexPattern = Java.loadClass('at.petrak.hexcasting.api.casting.math.HexPattern')
const $PlHexDir = Java.loadClass('at.petrak.hexcasting.api.casting.math.HexDir')
const $PlArithmetic = Java.loadClass('at.petrak.hexcasting.api.casting.arithmetic.Arithmetic')

plCheck('harness_mods', server => {
  let want = ['hexcasting', 'hexal', 'moreiotas', 'kubejs']
  let missing = want.filter(id => !Platform.isLoaded(id))
  return { ok: missing.length == 0, detail: missing.length ? 'missing: ' + missing.join(' ') : 'loaded: ' + want.join(' ') }
})

plCheck('harness_cast', server => {
  let level = server.overworld()
  // Consideration escapes the iota after it onto the stack.
  let escape = new $PlPatternIota($PlHexPattern.fromAngleString('qqqaw', $PlHexDir.WEST))
  let hex = new $PlArrayList()
  hex.add(escape); hex.add(new $PlDoubleIota(2)); hex.add(escape); hex.add(new $PlDoubleIota(3))
  hex.add(new $PlPatternIota($PlArithmetic.ADD))
  let env = new $PlStaffCastEnv($PlFakePlayers.getMinecraft(level), $PlHand.MAIN_HAND)
  let vm = new $PlCastingVM(new $PlCastingImage(), env)
  let view = vm.queueExecuteAndWrapIotas(hex, level)
  let stack = vm.getImage().getStack()
  let top = stack.size() == 1 ? stack.get(0) : null
  let shown = []
  stack.forEach(i => shown.push(i instanceof $PlDoubleIota ? String(i.getDouble()) : String(i)))
  return { ok: top instanceof $PlDoubleIota && top.getDouble() == 5,
    detail: 'resolution ' + view.getResolutionType() + ', stack [' + shown.join(', ') + ']' }
})

plTest('planchette_loaded', server => {
  if (PL_JAR == null) plSkip('planchette_loaded', 'no Planchette build in build/libs yet')
  else plReport('planchette_loaded', Platform.isLoaded('planchette'), PL_JAR + (Platform.isLoaded('planchette') ? ' is loaded' : ' is in mods/ but not loaded'))
})
