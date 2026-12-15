import sys; sys.path.insert(0,'/tmp/sfc')
from rows import *
O='/tmp/sfc/out/patterns/'
J=sys.argv[1:]
def want(k): return not J or k in J
if want('air'): print(rows("Air attacks by direction: Dawid's red (each clip includes its own jump and landing)",[
 ('air1','Up',[(0,'stance','stance'),(6,'rise','rise'),(12,'wind-up hold','hold'),(15,'swing','strike'),(16,'hit','impact'),(18,'follow, held','follow'),(24,'fall','fall'),(28,'land','absorb'),(34,'stance','stance')],
   [(0,3,'stance'),(4,11,'rise'),(12,14,'anticipation'),(15,15,'strike'),(16,16,'impact'),(17,21,'follow'),(22,26,'fall'),(27,31,'absorb'),(32,34,'recovery')]),
 ('air2','Forward',[(0,'stance','stance'),(8,'rise','rise'),(12,'wind-up hold','hold'),(14,'apex, sword up','hold'),(16,'hit','impact'),(18,'follow','follow'),(22,'fall','fall'),(26,'land','absorb'),(32,'stance','stance')],
   [(0,3,'stance'),(4,11,'rise'),(12,15,'anticipation'),(16,16,'impact'),(17,21,'follow'),(22,25,'fall'),(26,29,'absorb'),(30,32,'recovery')]),
 ('air3','Down-forward',[(0,'stance','stance'),(6,'rise','rise'),(12,'wind-up','anticipation'),(16,'lean into dive','hold'),(22,'dive','strike'),(26,'dive','strike'),(30,'hit ground','impact'),(36,'slide','slide'),(44,'get up','recovery'),(52,'stance','stance')],
   [(0,3,'stance'),(4,11,'rise'),(12,19,'anticipation'),(20,29,'strike'),(30,30,'impact'),(31,39,'slide'),(40,52,'recovery')]),
 ('air4','Down',[(0,'stance','stance'),(8,'rise','rise'),(16,'apex','apex'),(24,'blade down','hold'),(30,'plunge','strike'),(34,'plunge','strike'),(36,'contact','impact'),(42,'absorb','absorb'),(50,'rise','recovery'),(61,'stance','stance')],
   [(0,5,'stance'),(6,15,'rise'),(16,27,'anticipation'),(28,35,'strike'),(36,36,'impact'),(37,47,'absorb'),(48,61,'recovery')]),
 ('air0','Up-forward (reference only, slot empty for red)',[(0,'stance','stance'),(12,'rise','rise'),(24,'loop','spin'),(32,'wind-up','anticipation'),(38,'swing','strike'),(40,'hit','impact'),(44,'follow','follow'),(50,'land','absorb'),(55,'stance','stance')],
   [(0,5,'stance'),(6,21,'rise'),(22,35,'anticipation'),(36,39,'strike'),(40,40,'impact'),(41,47,'follow'),(48,52,'absorb'),(53,55,'recovery')]),
 ],["Every direction keeps the same law: a held wind-up in the air, a one- or two-frame strike, a readable follow-through, then a real landing.",
    "Down and down-forward commit the body: the whole body dives with the sword and the landing becomes part of the attack. (Take-offs here are not reviewed; use jump_phases.png for those.)"],
 O+'air_attacks.png'))
if want('landing'): print(rows("Landing, light vs heavy: Dawid's red, same character, different weight of the fall",[
 ('jump','Light: end of the standing jump',[(48,'fall','fall'),(50,'reach','fall'),(51,'contact','contact'),(53,'absorb','absorb'),(56,'lowest','absorb'),(60,'rise','recovery'),(63,'rise','recovery'),(70,'stance','stance')],
   [(38,50,'fall'),(51,51,'contact'),(52,57,'absorb'),(58,70,'recovery')]),
 ('fastDrop','Heavy: fast fall',[(10,'fall','fall'),(11,'fall','fall'),(12,'contact','contact'),(14,'absorb','absorb'),(16,'lowest, held','absorb'),(20,'rise','recovery'),(24,'rise','recovery'),(28,'stance','stance')],
   [(0,6,'hang'),(7,11,'fall'),(12,12,'contact'),(13,16,'absorb'),(17,28,'recovery')]),
 ],["Light: the legs reach for the ground, then 6 short absorb frames (16-22 ms, 122 ms in total) with no hold.",
    "Heavy: the fall is 2-3x faster (hips up to ~2300 vs ~940 px/s), the absorb has a HELD lowest pose (165 ms of 222 ms). The hold is what reads as weight. Never stop the whole figure in one frame."],
 O+'landing.png',S=3,CW=64))
