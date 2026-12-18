// Planchette's test client only. The title screen, and the mods the client loaded.
// client_mods: the Hex Casting stack and KubeJS are loaded on the client.
// planchette_loaded_client: Planchette itself is loaded; skipped while there is no build in build/libs.
hcScene('title', 'title', [
  hc.shot('screen', 'the title screen'),
  hc.check('client_mods', mc => {
    let want = ['hexcasting', 'hexal', 'moreiotas', 'kubejs']
    let missing = want.filter(id => !Platform.isLoaded(id))
    return { ok: missing.length == 0, detail: missing.length ? 'missing: ' + missing.join(' ') : 'loaded: ' + want.join(' ') }
  }),
  hc.run('planchette_loaded_client', mc => {
    if (PL_JAR == null) hcSkip('planchette_loaded_client', 'no Planchette build in build/libs yet')
    else hcReport('planchette_loaded_client', Platform.isLoaded('planchette'), PL_JAR)
  })
])
