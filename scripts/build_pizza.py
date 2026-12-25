"""blender -b -noaudio -t 4 -P scripts/build_pizza.py"""
from math import sin, cos, tau
from pathlib import Path
import sys
import bpy

sys.path.insert(0, str(Path(__file__).parent))
sys.dont_write_bytecode = True
import build_originals as kit

bpy.ops.wm.read_factory_settings(use_empty=True)
kit.OUT = Path(__file__).resolve().parents[1] / "wecook/assets/dishes/pizza"
kit.PALETTE.update(Dough="ffdf9c", Flour="fff6d6", Semolina="e9ac58", Tin="394354",
                   Lip="99adbc", Sauce="da311b", Pulp="ff6333", Mozza="fff0a4",
                   Salami="ae241b", Speck="ffb185", Chicken="ffa875", Roast="aa4823",
                   Burnt="472523", Toast="ec8829", Melt="ffbc27", Herb="52a434")


def disc(color, radius, z, thickness, wave=0):
    kit.lathe(color, [(h, r, r) for h, r in [(z, radius*.94), (z+thickness*.5, radius),
                                             (z+thickness, radius*.97)]], 7, wave, 48)


def drops(color, n, radius, z, size):
    for i in range(n):
        a = i*2.4
        r = radius*((i+.5)/n)**.5
        obj = kit.oval(color, (r*cos(a), r*sin(a), z), size, segments=10)
        obj.rotation_euler.z = a


kit.oval("Dough", (0, 0, .088), (.122, .117, .094))
drops("Flour", 12, .071, .172, (.012, .005, .002))
kit.part("Ball")
disc("Tin", .166, -.008, .009)
kit.lathe("Lip", [(0,.165,.165), (.013,.171,.171), (.017,.166,.166), (.002,.158,.158)], count=48)
kit.part("Tray")
for cooked in (False, True):
    kit.lathe("Toast" if cooked else "Dough", [(z,r,r) for z,r in [
        (0,.14),(.01,.154),(.03,.153),(.041,.144),(.04,.133),(.023,.117),(.022,.09)]], 7,.017,56)
    for i in range(23):
        a = i*tau/23
        kit.oval(("Roast" if cooked else "Semolina") if i%3 else "Flour",
                 (.141*cos(a),.141*sin(a),.041), (.005+i%4*.001,.004,.0018), segments=8)
    kit.part("Golden" if cooked else "Crust")
disc("Sauce", .124, .022, .005, .035)
drops("Pulp", 10,.095,.028,(.017,.011,.002))
kit.part("Tomato")
drops("Mozza", 29,.109,.031,(.022,.010,.004))
kit.part("Cheese")
disc("Melt", .115,.027,.006,.05)
drops("Mozza", 13,.095,.034,(.024,.018,.003))
drops("Herb", 6,.095,.039,(.012,.006,.002))
kit.part("Baked")
for i in range(7):
    a = i*tau/6
    x,y = (.082*cos(a),.082*sin(a)) if i<6 else (0,0)
    kit.oval("Salami",(x,y,.041),(.03,.03,.005),segments=14)
    for j in range(3):
        kit.oval("Speck",(x+.014*cos(a+j*2),y+.014*sin(a+j*2),.046),(.004,.004,.001),segments=8)
kit.part("Sausage")
drops("Chicken", 9,.099,.047,(.028,.019,.011))
drops("Roast", 9,.099,.058,(.012,.004,.001))
kit.part("Chicken")
disc("Burnt",.15,0,.036,.026)
drops("Roast", 12,.126,.038,(.02,.014,.003))
kit.part("Char")
kit.save("WC_PIZZA")
