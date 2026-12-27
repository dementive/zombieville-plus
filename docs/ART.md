# Art: how things must look

Tools: `tools/artkit.py` (shapes, paint, palettes), `tools/creaturekit.py` (animated creatures), `tools/modelkit.py` (gear, buildings),
`tools/fitkit.py` (seating gear, fit check), `tools/skinkit.py` (repainting), `tools/fxart.py` (particle shapes), `tools/groundart.py`.
Read the docstring on top of the ones you use. Examples: `art/creature_src/demo_creatures.py` (spider, slime), `art/map_src/carnival.py`
(15 buildings), `art/map_src/town.py` (a stand in town), `art/model_src/demo_gear.py` (crown and horns fitted to five bodies).

## The style, measured from the game
- Chibi: very big heads, small chunky bodies, thick short limbs, big round eyes. Everything is slightly wonky; nothing is thin or sharp.
- Textures look hand painted: soft light from above, darker below and in the creases, gentle blotches, few details, no photo textures, no
  outlines, no pure white, no pure black, no neon except small glowing parts.
- Colours are muted and a little dirty. In the paint() palettes most channels lie between .10 and .55. Strong colours only on small parts.
  The scene is dark blue night with warm lamps; bright pastel or toy-like plastic objects look out of place at once.
- Zombie eyes: glowing yellow with a dark golden rim (EYE.yellow). Green (SKIN.green), pale and teal skin; torn brown and denim clothes.
- Buildings: wood planks, corrugated iron, brick, painted letters, warm bulbs. Letters big enough to read from the high camera (.5 units and more).
- The camera looks down from about 45 degrees at 20 m. What reads there: silhouette, big colour blocks, eyes. Roofs matter more than walls.

## Rules of thumb
- paint() EVERY object; colour() alone looks like plastic. Materials: skin cloth metal gold silver bone eye leather hair fur silk lens
  chitin gel stone wood lava flat. Options: moles, stains, blood, plaid, stripes, cracks, glow, shift, detail.
- Budgets: enemy about 6000 triangles and under 25 moving parts; boss up to 12000 and 40 parts; gear 1500; building 5000 (landmark 9000).
- Texture: 512 for small things, 1024 for bosses, faces and landmarks.
- Worn things: wear() + settle()/conform()/drape(). Hats need a hollow underside (hat(), top_hat()).
- Animation: anticipation, action, follow-through; ease in and out; overlap (head and tail lag behind the body); feet must not slide
  (STRIDE must match the walk cycle); attack, hurt and death start from idle. Idle and walk loop without a jump. A funny death is worth a lot.
- Look at the preview sheet of EVERY animation before going into the game. Then film it in the game next to a normal zombie.
- The checker's lines STYLE/FIT/NOTE in the kit's output are there to be read. "FIT BAD" is never acceptable.
