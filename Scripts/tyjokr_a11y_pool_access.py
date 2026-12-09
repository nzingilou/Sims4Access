"""Experimental pool ladders using native edges and the ordinary purchase transaction.

Simulation thread only. No pool geometry, objects or funds are changed here.
Candidate origins are samples, not asserted anchors: native placement must
explicitly accept one, then accept the real object again before payment.
"""
import math

MAX_EDGES = 128


def _deps():
    import tyjokr_a11y_water_tools as water
    build, core, helpers = water._modules()
    return water, build, core, helpers


def _log(kind, **data):
    water, _, _, _ = _deps()
    water._log('pool-access-' + kind, **data)


def _state():
    water, build, core, helpers = _deps()
    if not water._enabled():
        raise RuntimeError('Enable experimental pool construction in accessibility settings first.')
    if build._busy[0]:
        raise RuntimeError('Another build helper is working.')
    state = water._context()
    return state


def _ladder(item):
    if not isinstance(item, dict):
        return False
    import services
    from tag import Tag
    definition = services.definition_manager().get(item['id'], get_fallback_definition_id=False)
    wanted = getattr(Tag, 'Func_PoolLadder', None)
    return definition is not None and wanted is not None and wanted in definition.get_tags()


def _xyz(point):
    result = tuple(float(v) for v in (point.x, point.y, point.z))
    if not all(math.isfinite(v) for v in result):
        raise ValueError('Non-finite native pool edge.')
    return result


def _edge_rows():
    import build_buy
    edges = build_buy.get_pool_edges()
    _log('native-edge-map', returned_type=type(edges).__name__,
         groups=len(edges) if isinstance(edges,dict) else None)
    if not isinstance(edges, dict):
        raise RuntimeError('The game did not provide its pool-edge map.')
    rows, seen = [], 0
    for key, segments in edges.items():
        if not isinstance(key, tuple) or len(key) != 2 or key[1] != 0:
            continue  # This pool assistant supports ground-floor pools only.
        for start, stop in segments:
            seen += 1
            if seen > MAX_EDGES:
                raise RuntimeError('Too many pool edges to inspect safely in one step.')
            a, b = _xyz(start), _xyz(stop)
            length = math.hypot(b[0] - a[0], b[2] - a[2])
            if 1 <= length <= 256 and abs(a[1] - b[1]) <= .05:
                rows.append({'key': key, 'a': a, 'b': b, 'length': length})
            if len(rows) > MAX_EDGES:
                raise RuntimeError('Too many pool edges to inspect safely in one step.')
    return sorted(rows, key=lambda row: (str(row['key']), row['a'], row['b']))


def _point(x, z, level=0):
    import build_buy
    import terrain
    import sims4.math
    import tyjokr_a11y_tiles as tiles
    y = terrain.get_terrain_height(x, z, routing_surface=tiles.surface(level))
    if y is None or not math.isfinite(float(y)):
        raise RuntimeError('The game did not provide an edge height.')
    pool = build_buy.is_location_pool(sims4.math.Vector3(x,float(y),z),level)
    if pool is None:
        raise RuntimeError('The game did not identify this pool location.')
    if pool:
        depth = terrain.get_water_depth(x,z,int(level))
        if depth is None or not math.isfinite(float(depth)) or float(depth)<0:
            raise RuntimeError('The game did not provide a water-surface height.')
        y = float(y)+float(depth)
    return sims4.math.Vector3(x, float(y), z)


def _site(edge, distance):
    import services
    import build_buy
    a, b, length = edge['a'], edge['b'], edge['length']
    if not math.isfinite(distance) or not .5 <= distance <= length - .5:
        raise ValueError('Keep the access point at least half a metre from either corner.')
    dx, dz = (b[0]-a[0])/length, (b[2]-a[2])/length
    x, z = a[0]+dx*distance, a[2]+dz*distance
    normal = (-dz, dx)
    probes = [_point(x + sign*.5*normal[0], z + sign*.5*normal[1]) for sign in (1, -1)]
    if not all(services.active_lot().is_position_on_lot(p) for p in probes):
        raise RuntimeError('This pool edge is too close to the lot boundary.')
    wet = [build_buy.is_location_pool(p, 0) for p in probes]
    if any(v is None for v in wet) or [bool(v) for v in wet] not in ([True, False], [False, True]):
        raise RuntimeError('This point does not have confirmed water on one side and dry land on the other.')
    sign = 1 if wet[0] else -1
    return x, z, (normal[0]*sign, normal[1]*sign), (dx, dz)


def _same_edge(edge):
    return any(row['key'] == edge['key'] and row['a'] == edge['a'] and row['b'] == edge['b']
               for row in _edge_rows())


def valid(request, item, point, level):
    """Strict context/geometry/product check at each purchase boundary."""
    try:
        water, build, _, _ = _deps()
        if (not isinstance(request, dict) or level != 0 or not water._same(request['state'])
                or build._busy[0] or item is not request['item'] or not _ladder(item) or not _same_edge(request['edge'])):
            return False
        _site(request['edge'], request['distance'])
        return _xyz(point) == request['point']
    except Exception as exc:
        _log('refused', reason=str(exc))
        return False


def validate_object(request, obj, item, point, angle, level, positioned=False):
    import tyjokr_a11y_tiles as tiles
    if not valid(request, item, point, level) or angle != request['angle']:
        return False
    if positioned:
        import sims4.math
        actual = _xyz(obj.position)
        if (int(obj.level) != level or any(abs(a-b) > .01 for a,b in zip(actual,request['point']))):
            return False
        actual_angle = sims4.math.yaw_quaternion_to_angle(obj.orientation)
        if abs(math.atan2(math.sin(actual_angle-angle),math.cos(actual_angle-angle))) > .01:
            return False
    ok, reason = tiles.test_fit(obj, item['id'], point, angle, level, ignore=(obj.id,))
    _log('object-validation', accepted=ok, reason=reason, product=item['id'])
    return ok is True  # Unknown is a refusal, never permission to buy.


def _prepare(edge, distance):
    import tyjokr_a11y_place as place
    import tyjokr_a11y_tiles as tiles
    state = _state()
    item = place.product()
    if not _ladder(item):
        raise RuntimeError('Choose a pool ladder from the catalog first. Other pool equipment cannot be used here.')
    if not _same_edge(edge):
        raise RuntimeError('That pool edge changed. Open the ladder assistant again.')
    x, z, normal, tangent = _site(edge, distance)
    angle = math.atan2(normal[0], normal[1])
    tested, unknown, reasons = 0, 0, []
    # Bounded samples around the native segment, never an expanding search.
    # The game decides the origin offset and orientation for this definition.
    for shift in (0, .25, -.25):
        if not .5 <= distance+shift <= edge['length']-.5:
            continue
        for offset in (0, -.5, .5):
            point = _point(x+tangent[0]*shift+normal[0]*offset,
                           z+tangent[1]*shift+normal[1]*offset)
            for turn in (0, 1, 2, 3):
                yaw = angle + turn*math.pi/2
                ok, reason = tiles.test_fit(None, item['id'], point, yaw, 0)
                tested += 1
                unknown += int(ok is None)
                if reason and str(reason) not in reasons and len(reasons)<8:
                    reasons.append(str(reason))
                if ok is True:
                    result = {'state': state, 'edge': edge, 'distance': distance,
                              'item': item, 'point': _xyz(point), 'angle': yaw}
                    frame = tiles.frame()
                    if frame is None:
                        raise RuntimeError('The lot grid is unavailable.')
                    result['facing'] = tiles.direction_name(frame.facing_of(yaw))
                    _log('preview', pool=edge['key'], point=result['point'], angle=yaw,
                         product=item['id'], accepted=True)
                    return result
    _log('preview-no-fit', tested=tested,unknown=unknown,reasons=reasons,product=item['id'])
    raise RuntimeError('The game did not confirm a valid ladder position here. Choose another point or edge; nothing was bought.')


def _commit(request):
    import sims4.math
    import tyjokr_a11y_place as place
    import tyjokr_a11y_tiles as tiles
    _, _, core, _ = _deps()
    point = sims4.math.Vector3(*request['point'])
    if not valid(request, place.product(), point, 0):
        core.speak('The pool, product or Build context changed. Nothing was bought.'); return False
    # Ordinary hand-drop acknowledgement, registration, payment and undo.
    return place.place(point, 0, tiles.surface(0), angle=request['angle'], exact=True,
                       pool_request=request)


def _preview(edge, text):
    _, _, core, _ = _deps()
    try:
        distance = float(str(text).strip())
        request = _prepare(edge, distance)
        core.choose('Confirm pool ladder',
                    '{}. Rotation {} in the Build grid. The game accepted this edge position. Enter requests placement; the real object must pass again before payment.'.format(request['item']['name'],request['facing']),
                    [('Place this ladder', None, True), ('Cancel', None, False)],
                    lambda yes: core.post(_commit, request) if yes else None, tag='build')
    except Exception as exc:
        _log('preview-refused', reason=str(exc)); core.speak(str(exc))


def place_chosen():
    import tyjokr_a11y_place as place
    import tyjokr_a11y_tiles as tiles
    _, build, core, _ = _deps()
    try:
        _state()
        if build._busy[0] or not _ladder(place.product()):
            raise RuntimeError('Wait for other build helpers, then choose a pool ladder first.')
        frame = tiles.frame()
        if frame is None:
            raise RuntimeError('The lot grid is unavailable.')
        rows = []
        for edge in _edge_rows():
            try:
                x, z, normal, _ = _site(edge, edge['length']/2)
                i, j = frame.tile_of(x, z)
                wet = frame.facing_of(math.atan2(normal[0], normal[1]))
                label = 'Pool edge at grid {}, {}; water {}, dry land {}'.format(
                    i, j, tiles.direction_name(wet), tiles.direction_name(wet+2))
                start = frame.tile_of(edge['a'][0],edge['a'][2])
                end = frame.tile_of(edge['b'][0],edge['b'][2])
                rows.append((label, '{:.1f} metres long; start grid {}, {}, end {}, {}. Ground floor.'.format(edge['length'],start[0],start[1],end[0],end[1]), edge))
            except Exception as exc:
                _log('edge-skipped', reason=str(exc))
        if not rows:
            raise RuntimeError('No confirmed ground-floor pool edge with a dry side was found.')
        def picked(edge):
            core.ask_text('Position along pool edge',
                          'Metres from the native segment start. Range 0.5 to {:.1f}; midpoint {:.1f}.'.format(edge['length']-.5,edge['length']/2),
                          str(edge['length']/2), lambda text: core.post(_preview, edge, text))
        core.choose('Choose pool access edge', 'Choose the water/dry-land boundary for your ladder.', rows, picked, tag='build')
    except Exception as exc:
        _log('edges-refused', reason=str(exc)); core.speak(str(exc))


def choose_ladder():
    """Use the real pool-equipment catalog; validate Func_PoolLadder after selection."""
    import tyjokr_a11y_catalog as catalog
    import tyjokr_a11y_place as place
    _, build, core, _ = _deps()
    try:
        state = _state()
        if build._busy[0]:
            raise RuntimeError('Another build helper is working.')
    except Exception as exc:
        core.speak(str(exc)); return
    def arrived(items):
        serial = build._cat['serial']
        snapshot = tuple(items)
        def picked(index):
            water, _, _, _ = _deps()
            if (not water._same(state) or build._cat['serial'] != serial
                    or tuple(catalog._with_descriptions(build._cat)) != snapshot
                    or isinstance(index,bool) or not isinstance(index,int) or not 0 <= index < len(items)):
                core.speak('The catalog changed. Choose the ladder again.'); return
            place.forget()
            build._cat.update(chosen=index, next='pool_access')
            build._NEXT_HINT['pool_access'] = 'Open Alt+B, Water and terrain assistant, Place the chosen pool ladder at an edge.'
            build._send_ui('A11y|plus|select|{}'.format(index))
        if not items:
            core.speak('The game returned no pool equipment.'); return
        core.choose('Choose a pool ladder',
                    'Native pool equipment. Choose a ladder, then return to the water assistant to place it at an edge. Non-ladder objects will be refused.',
                    [(name, catalog._describe(price,colours,description),i) for i,(name,price,colours,description) in enumerate(items)],
                    picked, tag='catalog')
    catalog._request(2,'BUYCAT_FUNCTION_POOL_OBJECTS','', '', arrived)


def after_pool():
    _, _, core, _ = _deps()
    core.choose('Pool access', 'The pool geometry is confirmed. Choose its access equipment next; no ladder has been bought yet.',
                [('Choose a pool ladder', None, choose_ladder),
                 ('Place the chosen pool ladder at an edge', None, place_chosen),
                 ('Finish later', None, None)],
                lambda fn: core.post(fn) if fn else None, tag='build')


def log_result(obj):
    """Optional read-only portal evidence; never a swimming-success claim."""
    import tyjokr_a11y_speech as speech
    if not speech.log_enabled:
        return
    try:
        import itertools
        component = getattr(obj,'portal_component',None)
        pairs = (list(itertools.islice(component.get_portal_pairs(),129)) if component is not None else None)
        _log('routing-evidence', object_id=int(obj.id), level=int(obj.level),
             position=_xyz(obj.position), portal_component=component is not None,
             portal_pair_count=len(pairs) if pairs is not None else None,
             bounded=pairs is not None and len(pairs)==129)
    except Exception as exc:
        _log('routing-evidence-unavailable', reason=str(exc))


def inspect():
    import tyjokr_a11y_speech as speech
    import tyjokr_a11y_place as place
    _, _, core, _ = _deps()
    if not speech.log_enabled:
        core.speak('Turn diagnostic logging on first with a11y.log on.'); return
    try:
        rows = _edge_rows()
        _log('edge-inspection', edges=rows)
        obj = place._last_object()
        if obj is not None and _ladder({'id':obj.definition.id}):
            log_result(obj)
        core.speak('Logged native pool edges and available routing evidence for the last placed ladder. This did not move, buy or test a Sim.')
    except Exception as exc:
        _log('inspection-failed', reason=str(exc));core.speak('Pool access inspection failed: '+str(exc))
