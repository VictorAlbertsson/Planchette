// Planchette's test client only. Hex's casting grid opens from a staff: a player's use of an item goes to the server,
// and the server opens a screen on the client. A board will open the same way, so this scene is the template for
// board scenes: get the item, use it, wait for the screen, look at it, close it.
// staff_grid_opens: using an oak staff opens Hex's casting grid.
const PL_GRID = 'at.petrak.hexcasting.client.gui.GuiSpellcasting'
hcScene('staff', 'world', [
  hc.command('give @s hexcasting:staff/oak'),
  hc.until('the staff in hand', mc => hcHold(mc, 'hexcasting:staff/oak') >= 0, 100),
  hc.wait(5),
  hc.run('use the staff', mc => hcUse(mc)),
  hc.until('the casting grid', mc => hcScreen(mc) == PL_GRID, 200),
  hc.shot('grid', "Hex's casting grid, opened from a staff"),
  hc.check('staff_grid_opens', mc => ({ ok: hcScreen(mc) == PL_GRID, detail: 'screen ' + hcScreen(mc) })),
  hc.close()
])
