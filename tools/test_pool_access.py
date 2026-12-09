"""Native pool edges, ladder-only classification and purchase-boundary refusals."""
import copy
import math
import sys
import types
import unittest
from unittest.mock import Mock, patch

import test_placement as env
import tyjokr_a11y_pool_access as access
import tyjokr_a11y_tiles as tiles
REAL_POINT = access._point


class PoolAccessTests(unittest.TestCase):
    def setUp(self):
        self.base = env.PlacementTests()
        self.base.setUp()
        self.addCleanup(self.base.doCleanups)
        env.place._pending['pool_request'] = None
        self.state = {'zone':7,'household':41}
        self.edges = {(99,0):[(env.Vec(4,0,0),env.Vec(4,0,4))]}
        self.water = types.SimpleNamespace(_enabled=lambda:True,_context=lambda:dict(self.state),
             _same=lambda s:s==self.state and env.world.zone_id==7 and env.world.household==41 and env.world.build)
        self.core = types.SimpleNamespace(speak=Mock(),post=lambda fn,*a:fn(*a),choose=Mock(),ask_text=Mock())
        self.build = types.SimpleNamespace(_busy=[False],_cat={'serial':1,'items':[]},_NEXT_HINT={},_send_ui=Mock())
        self.frame = types.SimpleNamespace(facing_of=lambda yaw:int(round(yaw/(math.pi/2)))%4,
                                         tile_of=lambda x,z:(int(x),int(z)))
        self.fit = Mock(return_value=(True,None))
        patches = [patch.object(access,'_deps',return_value=(self.water,self.build,self.core,None)),
                   patch.object(sys.modules['sims4'],'math',env.math_stub,create=True),
                   patch.object(env.math_stub,'Vector3',env.Vec,create=True),
                   patch.object(access,'_log'),
                   patch.object(env.build_buy,'get_pool_edges',lambda:self.edges,create=True),
                   patch.object(env.build_buy,'is_location_pool',lambda p,l:4<p.x<8 and 0<p.z<4),
                   patch.object(tiles,'test_fit',self.fit),patch.object(tiles,'frame',return_value=self.frame),
                   patch.object(tiles,'surface',return_value='surface'),
                   patch.object(tiles,'direction_name',side_effect=lambda n:('north','east','south','west')[n%4]),
                   patch.object(access,'_point',side_effect=lambda x,z,level=0:env.Vec(x,0,z)),
                   patch.dict(sys.modules,{'tag':types.SimpleNamespace(Tag=types.SimpleNamespace(Func_PoolLadder=77))})]
        for p in patches:
            p.start();self.addCleanup(p.stop)
        env.world.definitions[501].get_tags=lambda:{77}
        env.world.definitions[504].get_tags=lambda:set()
        self.base.choose(501,'Native ladder')
        self.edge=access._edge_rows()[0]

    def request(self):
        return access._prepare(self.edge,2.0)

    def test_native_edges_keep_pool_identity_and_floor(self):
        self.edges[(100,1)]=[(env.Vec(8,0,0),env.Vec(8,0,4))]
        self.assertEqual(len(access._edge_rows()),1)
        self.assertEqual(self.edge['key'],(99,0))
        self.assertEqual(access._site(self.edge,2.0)[2],(1.0,0.0))

    def test_native_water_depth_raises_bottom_to_surface_and_unknown_refuses(self):
        terrain=types.SimpleNamespace(get_terrain_height=lambda *a,**k:-2.5,
                                      get_water_depth=Mock(return_value=2.5))
        with patch.dict(sys.modules,{'terrain':terrain}):
            self.assertEqual(REAL_POINT(5,2).y,0)
            terrain.get_water_depth.return_value=None
            with self.assertRaises(RuntimeError):REAL_POINT(5,2)
            terrain.get_water_depth.return_value=float('nan')
            with self.assertRaises(RuntimeError):REAL_POINT(5,2)

    def test_missing_unknown_nonfinite_and_excess_edges_refuse(self):
        self.edges=None
        with self.assertRaises(RuntimeError):access._edge_rows()
        self.edges={(99,0):[(env.Vec(float('nan'),0,0),env.Vec(4,0,4))]}
        with self.assertRaises(ValueError):access._edge_rows()
        self.edges={(99,0):[(env.Vec(4,0,0),env.Vec(4,0,4))]*129}
        with self.assertRaises(RuntimeError):access._edge_rows()

    def test_both_wet_both_dry_unknown_and_bad_distance_refuse(self):
        for answer in (True,False,None):
            with patch.object(env.build_buy,'is_location_pool',return_value=answer):
                with self.assertRaises(RuntimeError):access._site(self.edge,2.0)
        for distance in (float('nan'),0,4,-1):
            with self.assertRaises(ValueError):access._site(self.edge,distance)

    def test_preview_requires_explicit_true_not_unknown(self):
        self.fit.return_value=(None,'unknown')
        with self.assertRaises(RuntimeError):self.request()
        self.assertLessEqual(self.fit.call_count,36)
        self.assertEqual(env.world.funds.money,1000)
        self.assertFalse(env.world.objects)

    def test_native_ladder_tag_required(self):
        self.base.choose(504,'Not a ladder')
        with self.assertRaises(RuntimeError):self.request()
        self.fit.assert_not_called()

    def test_changed_edge_product_and_context_refuse(self):
        request=self.request();point=env.Vec(*request['point'])
        self.assertTrue(access.valid(request,env.place.product(),point,0))
        self.assertFalse(access.valid(request,dict(env.place.product()),point,0))
        self.assertFalse(access.valid(request,env.place.product(),point,1))
        self.edges={}
        self.assertFalse(access.valid(request,env.place.product(),point,0))
        self.assertFalse(access._commit(request))
        self.assertFalse(env.world.objects)

    def test_other_build_job_and_disabled_experiment_refuse(self):
        request=self.request();point=env.Vec(*request['point'])
        self.build._busy[0]=True
        self.assertFalse(access.valid(request,env.place.product(),point,0))
        with self.assertRaises(RuntimeError):self.request()
        self.build._busy[0]=False
        with patch.object(self.water,'_enabled',return_value=False):
            with self.assertRaises(RuntimeError):self.request()

    def test_native_ack_payment_history_and_undo(self):
        request=self.request()
        self.assertTrue(access._commit(request))
        self.assertEqual(env.world.funds.money,1000)
        self.assertFalse(env.world.objects)
        self.assertTrue(env.place.acknowledged(env.place._pending['serial'],True))
        self.assertEqual(env.world.funds.money,700)
        self.assertEqual(len(env.world.objects),1)
        env.place.undo()
        self.assertEqual(env.world.funds.money,1000)
        self.assertFalse(env.world.objects)

    def test_real_object_unknown_never_buys(self):
        request=self.request();self.fit.return_value=(None,'unknown')
        self.assertTrue(access._commit(request))
        self.assertFalse(env.place.acknowledged(env.place._pending['serial'],True))
        self.assertEqual(env.world.funds.money,1000)
        self.assertFalse(env.world.objects)

    def test_late_zone_and_declined_hand_refuse(self):
        request=self.request();access._commit(request)
        self.assertFalse(env.place.acknowledged(env.place._pending['serial'],False))
        access._commit(request);env.world.zone_id=8
        self.assertFalse(env.place.acknowledged(env.place._pending['serial'],True))
        self.assertEqual(env.world.funds.money,1000)
        self.assertFalse(env.world.objects)

    def test_registration_transform_change_never_buys(self):
        request=self.request();access._commit(request)
        def moved(obj):
            obj.position=env.Vec(20,0,20)
            return True
        with patch.object(env.place,'_register',side_effect=moved):
            self.assertFalse(env.place.acknowledged(env.place._pending['serial'],True))
        self.assertEqual(env.world.funds.money,1000)
        self.assertFalse(env.world.objects)

    def test_failed_registration_or_payment_never_keeps_ladder(self):
        for which in ('registration','payment'):
            env.place._pending['args']=None;env.place._repeat[0]=()
            env.world.register_ok=which!='registration'
            env.world.funds.fail_remove='refuse' if which=='payment' else None
            request=self.request();access._commit(request)
            self.assertFalse(env.place.acknowledged(env.place._pending['serial'],True))
            self.assertEqual(env.world.funds.money,1000)
            self.assertFalse(env.world.objects)

    def test_preview_confirm_does_not_buy_until_explicit_acceptance(self):
        access._preview(self.edge,'2')
        self.assertEqual(env.world.funds.money,1000)
        self.assertFalse(env.world.objects)
        callback=self.core.choose.call_args[0][3]
        callback(False)
        self.assertIsNone(env.place._pending['args'])

    def test_catalog_uses_native_filter_and_refuses_stale_reply(self):
        callbacks=[]
        items=[('Native ladder',300,1,'Native description')]
        catalog=types.SimpleNamespace(_request=lambda *a:callbacks.append(a),
                    _describe=lambda *a:'native price',_with_descriptions=lambda cat:list(items))
        with patch.dict(sys.modules,{'tyjokr_a11y_catalog':catalog}):
            access.choose_ladder()
            self.assertEqual(callbacks[0][:2],(2,'BUYCAT_FUNCTION_POOL_OBJECTS'))
            callbacks[0][-1](items)
            pick=self.core.choose.call_args[0][3]
            self.build._cat['serial']+=1
            pick(0)
            self.build._send_ui.assert_not_called()

    def test_catalog_requires_explicit_selection_and_bounds(self):
        callbacks=[];items=[('Native ladder',300,1,'Native description')]
        catalog=types.SimpleNamespace(_request=lambda *a:callbacks.append(a),
                    _describe=lambda *a:'native price',_with_descriptions=lambda cat:list(items))
        with patch.dict(sys.modules,{'tyjokr_a11y_catalog':catalog}):
            access.choose_ladder();callbacks[0][-1](items)
            pick=self.core.choose.call_args[0][3]
            for bad in (True,-1,1,'0'):pick(bad)
            self.build._send_ui.assert_not_called()
            pick(0)
            self.build._send_ui.assert_called_once_with('A11y|plus|select|0')
            self.assertEqual(self.build._cat['next'],'pool_access')
            self.assertIsNone(env.place.product())
            self.assertEqual(env.world.funds.money,1000)


if __name__=='__main__':unittest.main()
