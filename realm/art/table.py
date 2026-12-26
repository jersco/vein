"""Writes sheet.blood: where each picture is in the sheet, as functions, so that nothing is named by a word at run
time."""
import flat
import roster

# A picture that has nothing to show: a clear pixel of the sheet.
NOTHING = (0, 0, 1, 1, 0, 0)
BUILDINGS = ('house', 'hall', 'camp', 'quarry', 'store', 'barracks', 'stable', 'mine', 'mill', 'market', 'archery',
             'temple', 'tower')


def cut(places, name):
    x, y, w, h, ox, oy = places.get(name, NOTHING)
    return 'ui.Cut { x: %du16, y: %du16, w: %du16, h: %du16, foot_x: %di16, foot_y: %di16 }' % (x, y, w, h, ox, oy)


class Table:
    def __init__(self, places):
        self.places, self.lines = places, []

    def add(self, *lines):
        self.lines += ['', *lines]

    def one(self, fn, name, doc=None):
        if doc:
            self.add('/// ' + doc, 'pub fn %s() -> ui.Cut { %s }' % (fn, cut(self.places, name)))
        else:
            self.add('pub fn %s() -> ui.Cut { %s }' % (fn, cut(self.places, name)))

    def run(self, fn, names, doc=None, arg='n'):
        """A function of a number: picture `n` of `names`, round again past the last."""
        const = fn.upper() + 'S'
        self.add('priv const %s: [ui.Cut; %d] = [' % (const, len(names)),
                 *['    %s,' % cut(self.places, n) for n in names], ']')
        if doc:
            self.add('/// ' + doc)
            self.lines += ['pub fn %s(%s: u64) -> ui.Cut { %s[%s %% %du64] }' % (fn, arg, const, arg, len(names))]
        else:
            self.add('pub fn %s(%s: u64) -> ui.Cut { %s[%s %% %du64] }' % (fn, arg, const, arg, len(names)))


def building(t, b):
    cells = roster.CELLS[b]
    variants = roster.HOUSES if b == 'house' else 1
    name = lambda age, n: '%s.%d.%d' % (b, age, n) if b == 'house' else '%s.%d' % (b, age)
    t.add('/// %s: cells wide and deep. Its foot is the middle of them.' % b,
          'pub fn %s_cells() -> (u64, u64) { (%du64, %du64) }' % (b, cells, cells))
    index = '(age - 1) * %d + variant' % variants if b == 'house' else 'age - 1'
    for suffix, part, run, what in (('', '', '_look', ''), ('_own', '.own', '_own', ', the part in the owner\'s colour'),
                                    ('_lit', '.night', '_lit', ', its lit windows'), ('_shadow', '.shadow', '_shadow', ', its shadow')):
        names = [name(age, n) + part for age in roster.AGES for n in range(variants)]
        t.run('%s_aged%s' % (b, run), names, 'The %s by age%s: `%s`.' % (b, what, index))
        t.one('%s%s_cut' % (b, suffix), name(1, 0) + part)


def poses(t):
    t.add('/// Where a pose\'s pictures begin in a layer, from how many sides it is seen, and its steps.',
          '@derive(Copy, Eq)', 'pub struct Pose { pub at: u64, pub sides: u64, pub steps: u64 }')
    block = roster.SIDES * roster.STEPS
    t.add(*['pub const %s: Pose = Pose { at: %du64, sides: %du64, steps: %du64 }'
            % (p.upper(), i * block, roster.SIDES, roster.STEPS) for i, p in enumerate(roster.POSES)])
    t.add('/// Pictures in one layer: body, coat, then hair.',
          'pub const LAYER: u64 = %du64' % (len(roster.POSES) * block))
    t.add('pub fn people_cuts(mut cuts: Vec<ui.Cut>) {')
    for layer, suffix in (('man', ''), ('man', '.own'), ('hair', '')):
        for pose in roster.POSES:
            for d in range(roster.SIDES):
                for f in range(roster.STEPS):
                    t.lines.append('    cuts.push(%s)' % cut(t.places, '%s.%s.%d.%d%s' % (layer, pose, d, f, suffix)))
    t.lines.append('}')


def table(places, wide, high):
    t = Table(places)
    t.lines = ['/// Written by art/pack.py: where each picture is in assets/sheet.webp.', 'namespace realm', '',
               'pub const SHEET_WIDE: u32 = %du32' % wide, 'pub const SHEET_HIGH: u32 = %du32' % high, '',
               '/// Points of the world to a pixel of the sheet.', 'pub const SHEET_PX: f32 = %.8ff32' % (48.0 / flat.TILE)]
    for kind, many, what in (('grass', 64, 'Grass: piece `tx % 8 + ty % 8 * 8` lies on tile tx, ty without a seam.'),
                             ('water', 16, 'Water: piece `tx % 4 + ty % 4 * 4`.'), ('sand', 16, 'Sand, as water.'),
                             ('wood', 16, 'The floor of a wood, as water.'), ('hills', 16, 'Stony ground, as water.')):
        t.run('%s_cut' % kind, ['%s.%d' % (kind, i) for i in range(many)], what)
    for kind, what in (('shore', 'The sand of the next tile reaching into water'), ('meadow', 'The grass of the next tile reaching in'),
                       ('litter', 'The wood\'s floor of the next tile reaching in'), ('scree', 'The stony ground of the next tile reaching in'),
                       ('foam', 'What lies under the sand along a shore'), ('fog', 'The mist of an unseen neighbour reaching in')):
        t.run('%s_cut' % kind, ['%s.%d' % (kind, i) for i in range(8)],
              '%s: sides 0 to 3 toward +tx, +ty, -tx, -ty, then the corners between.' % what, 'side')
    t.run('tree_cut', ['tree.%d' % i for i in range(10)])
    for kind, many in (('gold', 4), ('stone', 4), ('mist', 2), ('crag', 3), ('bush', 3), ('sheep', 2), ('cow', 2),
                       ('smoke', 4), ('arrow', 4)):
        t.run('%s_cut' % kind, ['%s.%d' % (kind, i) for i in range(many)])
    for kind, many, what in (('peak', len(roster.PEAKS), 'A mountain for a square of the land: 0 and 1 for 2 tiles a side, 2 and 3 for 3,\n'
                              '/// 4 and 5 for 4, 6 a long crest and 7 a bare shoulder, both for 4 and laid across the screen; they overlap\n'
                              '/// into ranges.'),
                             ('foothill', len(roster.FOOTHILLS), 'A crag for a single tile of rock.')):
        t.run('%s_cut' % kind, ['%s.%d' % (kind, i) for i in range(many)], what)
        t.run('%s_snow_cut' % kind, ['%s_snow.%d' % (kind, i) for i in range(many)],
              'Winter\'s snow on `%s_cut(n)`, drawn after it at the same place.' % kind)
    for kind, many in (('tree', 10), ('peak', len(roster.PEAKS)), ('foothill', len(roster.FOOTHILLS))):
        t.run('%s_shadow_cut' % kind, ['%s.%d.shadow' % (kind, i) for i in range(many)])
    t.run('tufts_cut', ['meadow.%d' % i for i in range(3)], 'Tufts, pebbles and flowers on the grass.')
    t.one('reeds_cut', 'reeds.0')
    t.run('fire_cut', ['fire.%d' % i for i in range(roster.FIRE_STEPS)], 'A flame, round in eight steps; it glows.', 'step')
    t.one('dust_cut', 'dust')
    t.one('pool_cut', 'pool')
    t.one('veil_cut', 'veil')
    t.run('yard_cut', ['yard.%d' % c for c in (4, 1, 2, 3)], 'The trodden earth round a building of `cells` a side; flat.',
          'cells')
    t.run('path_cut', ['path.%d' % m for m in range(16)],
          'A piece of road: bit 1 for a neighbour toward +tx, 2 +ty, 4 -tx, 8 -ty; flat.', 'mask')
    t.run('fallen_cut', ['fallen.%d' % i for i in range(4)])
    t.run('fallen_own_cut', ['fallen.%d.own' % i for i in range(4)])
    t.run('wall_cut', ['wall.%d' % i for i in range(10)],
          'A tile of wall: along +tx, along +ty, a corner, the gates on each; then the same in stone.')
    t.add('/// The owner\'s colour on a corner or a gate, numbered as `wall_cut`.',
          'pub fn wall_own_cut(n: u64) -> Option<ui.Cut> {',
          *['    if n == %du64 { return .Some(%s) }' % (i, cut(places, 'wall.%d.own' % i))
            for i in (2, 3, 4, 7, 8, 9) if 'wall.%d.own' % i in places],
          '    .None', '}')
    t.run('wall_shadow_cut', ['wall.%d.shadow' % i for i in range(10)])
    t.one('shrine_shadow_cut', 'shrine.shadow')
    t.one('shrine_cut', 'shrine')
    t.one('shrine_own_cut', 'shrine.own')
    t.one('shrine_lit_cut', 'shrine.night')
    for b in ('shrine', 'farm', 'wall', 'gate'):
        t.add('pub fn %s_cells() -> (u64, u64) { (%du64, %du64) }' % (b, roster.CELLS[b], roster.CELLS[b]))
    t.run('farm_stage_cut', ['farm.%d' % s for s in range(4)], 'A field: ploughed, sprouting, green, ripe; flat.', 'stage')
    t.one('farm_cut', 'farm.3')
    for b in BUILDINGS:
        if b not in roster.LATER:
            building(t, b)
    t.run('site_look_cut', ['site.%d.%d' % (c, s) for c in (1, 2, 3, 4) for s in range(3)],
          'A building site: `(cells - 1) * 3 + stage`, stages 0 to 2.')
    t.one('house_site_cut', 'site.2.1')
    t.one('hall_site_cut', 'site.4.1')
    t.run('rubble_cut', ['rubble.%d' % c for c in (4, 1, 2, 3)], 'What lies round a struck building of `cells` a side.',
          'cells')
    poses(t)
    return '\n'.join(t.lines) + '\n'
