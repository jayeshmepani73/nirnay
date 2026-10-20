"""Dense DE440 vs DE440s comparison: run once per kernel, then diff the JSON.

    ASTROLOGY_DIR=../astrology python tool/astrology_parity/compare_kernels.py out_de440.json
    JME_KERNEL_PATH=/path/de440s.bsp ASTROLOGY_DIR=<checkout copy with the 100 MB check lowered> \
        python tool/astrology_parity/compare_kernels.py out_de440s.json
"""
import os, sys, json, random
ASTRO=os.environ["ASTROLOGY_DIR"]; sys.path.insert(0,ASTRO); os.chdir(ASTRO)
from astronomy import jme_compat as jme
from astronomy import ephemeris
rng=random.Random(7)
out={"engine":jme.RESOLVED_ENGINE,"calc":[],"rise":[],"planets":[],"ayan":[]}
lo,hi=2396758.5,2506331.5   # 1850-01-01 .. 2149-12-31
jds=[rng.uniform(lo,hi) for _ in range(4000)]
B=["SUN","MOON","MERCURY","VENUS","MARS","JUPITER","SATURN","MEAN_NODE","TRUE_NODE"]
F={"TROP_SPEED":jme.FLG_JME|jme.FLG_SPEED,"SID_SPEED":jme.FLG_JME|jme.FLG_SIDEREAL|jme.FLG_SPEED,
   "EQU":jme.FLG_JME|jme.FLG_EQUATORIAL|jme.FLG_SPEED,"HELIO":jme.FLG_JME|jme.FLG_HELCTR,"TRUEPOS":jme.FLG_JME|jme.FLG_TRUE_POSITION}
with jme.sidereal_mode(jme.SIDM_TRUE_CITRA):
    for j in jds:
        for b in B:
            for fk,f in F.items():
                r=jme.calc_ut(j,getattr(jme,b),f); out["calc"].append([j,b,fk,[repr(x) for x in r[0]],r[1]])
        out["ayan"].append([j,repr(jme.get_ayanamsa_ut(j,jme.SIDM_TRUE_CITRA))])
import datetime
for j in jds[:600]:
    for ev in (jme.CALC_RISE,jme.CALC_SET):
        for b in ("SUN","MOON"):
            try: r=jme.rise_trans(j,getattr(jme,b),ev,(69.666667,23.25,0.0))
            except Exception as e: r=type(e).__name__
            out["rise"].append([j,b,ev,repr(r)])
for j in jds[:1500]:
    d=datetime.datetime(1850,1,1,tzinfo=datetime.timezone.utc)+datetime.timedelta(days=j-lo)
    out["planets"].append([d.isoformat(),{k:repr(v) for k,v in ephemeris.calculate_planets(d,23.25,69.666667).items()}])
json.dump(out,open(sys.argv[1],"w"))
print("ok",len(out["calc"]))
