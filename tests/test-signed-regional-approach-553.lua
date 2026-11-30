-- Real Quests -> Walking -> NQTDB with and without native quest POIs. Game APIs
-- are simulated, not a live-client certification. Chart projection uses exact
-- build CSV rectangles accepted by the independent observations checker.
local AT={db={enabled=true,showQuestRoute=true},char={}}
local charts={}
local function tsv(line)local r={};for v in line:gmatch("[^\t\r\n]+")do r[#r+1]=v end return r end
local chartData=[=[
map	world	type	parent	x0	y0	x1	y1	samples	p95ErrorYards
1411	1	3	1414	-1716.6666259766	-7249.9995117188	1808.3332519531	-1962.4998779297	1327	0.2913891253529127
1412	1	3	1414	-3835.416015625	-3675.0	266.666015625	2479.1669921875	335	0.33438524299951017
1413	1	3	1414	-5143.75	-7510.4165039062	1612.4998779297	2622.9165039062	1581	0.5353616146818656
1414	1	2	947	-11733.299804688	-19733.2109375	12799.900390625	17066.599609375	90	1.78723436589847
1415	0	2	947	-16000.0	-19199.900390625	7466.6000976562	16000.0	8	2.0247255967477105
1416	0	3	1415	-366.66665649414	-2016.6666259766	1500.0	783.33331298828	168	0.17652968798705584
1417	0	3	1415	-2533.3332519531	-4466.6665039062	-133.33332824707	-866.66662597656	335	0.2119546116206056
1418	0	3	1415	-7547.9165039062	-4566.6665039062	-5889.5830078125	-2079.1665039062	297	0.16448216186875983
1420	0	3	1415	824.99993896484	-1485.4166259766	3837.4997558594	3033.3332519531	1873	0.25105948813717593
1421	0	3	1415	-1133.3332519531	-750.0	1666.6666259766	3449.9997558594	455	0.22998310068372144
1423	0	3	1415	825.0	-6558.333984375	3691.6669921875	-2256.25	6	0.20715152140780776
1424	0	3	1415	-1733.3332519531	-2133.3332519531	400.0	1066.6666259766	426	0.18489067385550018
1425	0	3	1415	-1100.0	-5425.0	1466.6666259766	-1575.0	375	0.22074236485112578
1428	0	3	1415	-8983.3330078125	-3195.8332519531	-7031.2495117188	-266.66665649414	18	0.15427185074911867
1429	0	3	1415	-10254.166015625	-1935.4166259766	-7939.5830078125	1535.4166259766	643	0.20434456753780417
1431	0	3	1415	-11516.666015625	-1866.6666259766	-9716.666015625	833.33331298828	279	0.16685779649063953
1432	0	3	1415	-6327.0830078125	-4752.0830078125	-4487.5	-1993.7498779297	48	0.15653054577563538
1433	0	3	1415	-10022.916015625	-3852.083984375	-8575.0	-1681.25	306	0.14128026856433432
1434	0	3	1415	-15422.916015625	-4160.4165039062	-11168.75	2220.8332519531	1400	0.34287784537858884
1435	0	3	1415	-11150.0	-4516.6665039062	-9620.8330078125	-2222.9165039062	126	0.14893330690748888
1436	0	3	1415	-11733.333007812	-483.33331298828	-9400.0	3016.6665039062	423	0.19417757832288224
1437	0	3	1415	-4904.1665039062	-4525.0	-2147.9165039062	-389.58331298828	76	0.22010244089722777
1438	1	3	1414	8437.5	-1277.0832519531	11831.25	3814.5832519531	176	0.2733867665550593
1439	1	3	1414	3966.6665039062	-3608.3332519531	8333.3330078125	2941.6665039062	156	0.35416268533744527
1440	1	3	1414	829.16662597656	-4066.6665039062	4672.9165039062	1699.9998779297	345	0.30596655519129173
1441	1	3	1414	-6899.9995117188	-4833.3330078125	-3966.6665039062	-433.33331298828	531	0.2385676514318545
1442	1	3	1414	-339.58331298828	-1637.4998779297	2916.6665039062	3245.8332519531	431	0.27375455018482003
1443	1	3	1414	-2545.8332519531	-262.5	452.08331298828	4233.3330078125	200	0.26034029688012134
1444	1	3	1414	-6999.9995117188	-1508.3332519531	-2366.6665039062	5441.6665039062	393	0.37860265468578935
1445	1	3	1414	-5533.3330078125	-6225.0	-2033.3332519531	-974.99993896484	84	0.2901188815715695
1446	1	3	1414	-10475.0	-7118.7495117188	-5875.0	-218.74998474121	674	0.361054470641162
1447	1	3	1414	1960.4166259766	-8347.916015625	5341.6665039062	-3277.0832519531	34	0.28782764971134767
1448	1	3	1414	3299.9997558594	-4108.3330078125	7133.3330078125	1641.6666259766	120	0.300194073196987
1449	1	3	1414	-8433.3330078125	-3166.6665039062	-5966.6665039062	533.33331298828	145	0.21211433876185687
1450	1	3	1414	6952.0830078125	-3689.5832519531	8491.666015625	-1381.25	32	0.15892354024889171
1452	1	3	1414	3799.9997558594	-7416.6665039062	8533.3330078125	-316.66665649414	96	0.3909413097670051
1453	0	3	1415	-9154.169921875	-14.58399963379	-7995.830078125	1722.9200439453	234	0.1197681501832081
1454	1	3	1414	1338.4605712891	-5083.2055664062	2273.8771972656	-3680.6010742188	387	0.1030884443006215
1455	0	3	1415	-5096.845703125	-1504.2164306641	-4569.2412109375	-713.59136962891	30	0.07712644641237665
1456	1	3	1414	-1545.8332519531	-527.08331298828	-849.99993896484	516.66662597656	284	0.08557352742108208
1457	1	3	1414	9532.5869140625	1880.0295410156	10238.31640625	2938.3627929688	61	0.08359638611219965
1458	0	3	1415	1237.8411865234	-86.18240356445	1877.9453125	873.19262695313	444	0.08571197524999961
2482	1	3	1414	3989.5830078125	-4395.833984375	6304.166015625	-922.916015625	451	0.20871066284691303
2521	2991	3	947	1247.9169921875	-1331.25	4956.25	4231.25	916	0.29733380247250335
2548	0	3	1415	-9700.0	-6741.666015625	-6466.666015625	-1891.666015625	1741	0.27122920213375074
2652	1	3	1414	-3266.666015625	-25.0	-1900.0	2025.0	90	0.13112832861732213
]=]
for line in chartData:gmatch("[^\r\n]+") do
 local a=tsv(line);local m=tonumber(a[1]);if m then for i=1,#a do a[i]=tonumber(a[i])end; charts[m]=a end
end
local qid,here,goalMap,w,sx,sy,tx,ty,turn,native,live,faction,now,side=0,0,0,0,0,0,0,0,false,false,{},"Alliance",0,0
local function v(x,y)return {GetXY=function()return x,y end}end
local function norm(m,x,y)local c=charts[m];if c then return (c[8]-y)/(c[8]-c[6]),(c[7]-x)/(c[7]-c[5])end end
local function point(m,x,y)local u,v=norm(m,x,y);return {map=m,x=u,y=v}end
local function inChart(m,x,y)local u,v=norm(m,x,y);return u and u>=0 and u<=1 and v>=0 and v<=1 end
CreateVector2D=v
C_Map={
 GetBestMapForUnit=function()return here end,
 GetPlayerMapPosition=function(m)if inChart(m,sx,sy)then return v(norm(m,sx,sy))end end,
 GetWorldPosFromMapPos=function(m,p)local c=charts[m];if c then local u,f=p:GetXY();return c[2],v(c[7]-(c[7]-c[5])*f,c[8]-(c[8]-c[6])*u)end end,
 GetMapPosFromWorldPos=function(world,p,hint)
  local x,y=p:GetXY()
  if hint then local c=charts[hint];if c and c[2]==world and inChart(hint,x,y) then return hint,v(norm(hint,x,y))end;return end
  local best;for m,c in pairs(charts)do if c[3]==3 and c[2]==world and inChart(m,x,y) and (not best or m<best)then best=m end end
  if best then return best,v(norm(best,x,y))end
 end,
 GetMapInfo=function(m)local c=charts[m];if c then return {mapType=c[3],parentMapID=c[4]} end end,
 GetMapWorldSize=function(m)local c=charts[m];if c then return c[8]-c[6],c[7]-c[5]end end,
}
C_QuestLog={
 IsOnQuest=function(id)return qid==id end,ReadyForTurnIn=function(id)return qid==id and turn end,
 GetQuestObjectives=function(id)return id==qid and live or nil end,
 GetQuestsOnMap=function(m)
  if native and m==goalMap then local x,y=norm(m,tx,ty);return {{questID=qid,x=x,y=y,isQuestStart=false,inProgress=not turn}} end
  return {}
 end,
 GetNextWaypoint=function(id)if id==qid and native then return goalMap,norm(goalMap,tx,ty)end end,
 GetNextWaypointForMap=function(id,m)if id==qid and native and m==goalMap then return norm(m,tx,ty)end end,
}
C_SuperTrack={GetSuperTrackedQuestID=function()return qid end}
local height
function UnitPosition() return sx,sy,height,w end
function UnitFactionGroup()return faction end
function GetLocale()return "enUS"end
function IsInInstance()return false,"none"end
function GetBuildInfo()return "1.60.1","71139"end
function GetTime()return now end
function CreateFrame()return {RegisterEvent=function()end,SetScript=function()end}end
local queue={}; C_Timer={After=function(_,f)queue[#queue+1]=f end}
local addon=os.getenv("NQT_ADDON_ROOT") or "NQT"
local function module(s)assert(loadfile(addon.."/"..s..".lua"))("NQT",AT)end
for _,s in ipairs({"Quests","Walking","ForeverQuestFacts","ForeverTownPins","ForeverVerifiedEndpoints","LevelGuideData","LevelGuideGivers","NQTDB"})do module(s)end
for _,s in ipairs({"NQTDBRouteTiles","NQTDBRouteWorld0","NQTDBRouteWorld1","NQTDBDryComponents","NQTDBDryLandmarks","NQTDBWalking"})do module(s)end
local function getLive(id)
 local a=AT.ForeverLevelGuideQuests[id];local l={}
 local objs=a and a[10] or {}
 for i,o in ipairs(objs)do
  local n=o[1];local kind=n==1 and "monster" or n==2 and "item" or n==3 and "object" or "event"
  local row={type=kind,numRequired=o[3],finished=false}
  if n==1 then row.npcID=o[2]elseif n==2 then row.itemID=o[2] elseif n==3 then row.objectID=o[2] end
  l[#l+1]=row
 end
 return l
end
local inputs=[=[
quest	leg	expected	world	startMap	startWorldX	startWorldY	endMap	endWorldX	endWorldY	faction	z	nativeX	nativeY
2882	return	connected	1	1449	-6275.98648349605	-1557.9065835204801	1446	-10119.880000000001	-4056.529721646146	Horde	-230.812	0.5562	0.9228
2882	return	connected	1	1449	-6275.98648349605	-1557.9065835204801	1446	-10119.880000000001	-4056.529721646146	Alliance	-230.812	0.5562	0.9228
97530	return	connected	1	1449	-6275.98648349605	-1557.9065835204801	1446	-6976.24	-4845.199667579684	Horde	-230.812	0.6705	0.2394
97530	return	connected	1	1449	-6275.98648349605	-1557.9065835204801	1446	-6976.24	-4845.199667579684	Alliance	-230.812	0.6705	0.2394
4146	return	connected	1	1446	-8755.98	-2266.6698443481587	1449	-6179.046489892532	-1152.386603588845	Horde	9.442	0.4556	0.0861
4290	return	connected	1	1446	-8755.98	-2266.6698443481587	1449	-7843.553046728503	-2114.38655598141	Horde	9.442	0.7156	0.7609
4290	return	connected	1	1446	-8755.98	-2266.6698443481587	1449	-7843.553046728503	-2114.38655598141	Alliance	9.442	0.7156	0.7609
87494	return	connected	1	1446	-8755.98	-2266.6698443481587	1449	-7843.553046728503	-2114.38655598141	Horde	9.442	0.7156	0.7609
87494	return	connected	1	1446	-8755.98	-2266.6698443481587	1449	-7843.553046728503	-2114.38655598141	Alliance	9.442	0.7156	0.7609
10	return	connected	1	1449	-6275.98648349605	-1557.9065835204801	1446	-7138.62	-3681.8597473312625	Horde	-230.812	0.5019	0.2747
10	return	connected	1	1449	-6275.98648349605	-1557.9065835204801	1446	-7138.62	-3681.8597473312625	Alliance	-230.812	0.5019	0.2747
974	return	connected	1	1446	-8755.98	-2266.6698443481587	1449	-7214.799754882788	-609.2266304687354	Horde	9.442	0.3088	0.506
974	return	connected	1	1446	-8755.98	-2266.6698443481587	1449	-7214.799754882788	-609.2266304687354	Alliance	9.442	0.3088	0.506
8366	return	connected	1	1449	-6275.98648349605	-1557.9065835204801	1446	-6975.32	-4843.819667674288	Horde	-230.812	0.6703	0.2392
8366	return	connected	1	1449	-6275.98648349605	-1557.9065835204801	1446	-6975.32	-4843.819667674288	Alliance	-230.812	0.6703	0.2392
3882	return	connected	1	1446	-8755.98	-2266.6698443481587	1449	-6151.419825048782	-1079.1266072143344	Horde	9.442	0.4358	0.0749
3882	return	connected	1	1446	-8755.98	-2266.6698443481587	1449	-6151.419825048782	-1079.1266072143344	Alliance	9.442	0.4358	0.0749
3914	return	connected	1	1446	-8755.98	-2266.6698443481587	1449	-6171.1531570800325	-1119.4566052184841	Horde	9.442	0.4467	0.0829
3914	return	connected	1	1446	-8755.98	-2266.6698443481587	1449	-6171.1531570800325	-1119.4566052184841	Alliance	9.442	0.4467	0.0829
4382	return	connected	1	1446	-8755.98	-2266.6698443481587	1449	-7199.506422558568	-2321.5865457275004	Horde	9.442	0.7716	0.4998
4382	return	connected	1	1446	-8755.98	-2266.6698443481587	1449	-7199.506422558568	-2321.5865457275004	Alliance	9.442	0.7716	0.4998
5150	return	connected	1	1446	-8755.98	-2266.6698443481587	1449	-6143.526492236282	-1080.9766071227818	Horde	9.442	0.4363	0.0717
5150	return	connected	1	1446	-8755.98	-2266.6698443481587	1449	-6143.526492236282	-1080.9766071227818	Alliance	9.442	0.4363	0.0717
3962	return	connected	1	1446	-8755.98	-2266.6698443481587	1449	-6166.466490722611	-1119.0866052367946	Horde	9.442	0.4466	0.081
3962	return	connected	1	1446	-8755.98	-2266.6698443481587	1449	-6166.466490722611	-1119.0866052367946	Alliance	9.442	0.4466	0.081
4386	return	connected	1	1446	-8755.98	-2266.6698443481587	1449	-7199.506422558568	-2321.5865457275004	Horde	9.442	0.7716	0.4998
4386	return	connected	1	1446	-8755.98	-2266.6698443481587	1449	-7199.506422558568	-2321.5865457275004	Alliance	9.442	0.7716	0.4998
]=]
local expected=[=[
2882	return	native	1	1449	1446	Horde	1	0	unreachable	-	-	-	1	-	-
2882	return	standalone	1	1449	1446	Horde	0	0	objective_missing	-	-	-	0	unreachable	offmesh
2882	return	native	1	1449	1446	Alliance	1	0	unreachable	-	-	-	1	-	-
2882	return	standalone	1	1449	1446	Alliance	0	0	objective_missing	-	-	-	0	unreachable	offmesh
97530	return	native	1	1449	1446	Horde	1	0	offmesh	-	-	-	1	-	-
97530	return	standalone	1	1449	1446	Horde	1	0	offmesh	-	-	-	1	offmesh	offmesh
97530	return	native	1	1449	1446	Alliance	1	0	offmesh	-	-	-	1	-	-
97530	return	standalone	1	1449	1446	Alliance	1	0	offmesh	-	-	-	1	offmesh	offmesh
4146	return	native	1	1446	1449	Horde	1	0	routed	0.00	4008.21	approach	188	-	-
4146	return	standalone	1	1446	1449	Horde	1	0	routed	0.00	4008.21	approach	188	offmesh	routed
4290	return	native	1	1446	1449	Horde	1	0	routed	0.00	1101.25	exact	13	-	-
4290	return	standalone	1	1446	1449	Horde	1	0	routed	0.00	1101.25	exact	13	routed	-
4290	return	native	1	1446	1449	Alliance	1	0	routed	0.00	1101.25	exact	13	-	-
4290	return	standalone	1	1446	1449	Alliance	1	0	routed	0.00	1101.25	exact	13	routed	-
87494	return	native	1	1446	1449	Horde	1	0	routed	0.00	1101.25	exact	13	-	-
87494	return	standalone	1	1446	1449	Horde	1	0	routed	0.00	1101.25	exact	13	routed	-
87494	return	native	1	1446	1449	Alliance	1	0	routed	0.00	1101.25	exact	13	-	-
87494	return	standalone	1	1446	1449	Alliance	1	0	routed	0.00	1101.25	exact	13	routed	-
10	return	native	1	1449	1446	Horde	1	0	routed	0.00	6398.12	approach	278	-	-
10	return	standalone	1	1449	1446	Horde	1	0	routed	0.00	6398.12	approach	278	offmesh	routed
10	return	native	1	1449	1446	Alliance	1	0	routed	0.00	6398.12	approach	278	-	-
10	return	standalone	1	1449	1446	Alliance	1	0	routed	0.00	6398.12	approach	278	offmesh	routed
974	return	native	1	1446	1449	Horde	1	0	routed	0.00	2969.79	exact	88	-	-
974	return	standalone	1	1446	1449	Horde	1	0	routed	0.00	2969.79	exact	88	routed	-
974	return	native	1	1446	1449	Alliance	1	0	routed	0.00	2969.79	exact	88	-	-
974	return	standalone	1	1446	1449	Alliance	1	0	routed	0.00	2969.79	exact	88	routed	-
8366	return	native	1	1449	1446	Horde	1	0	offmesh	-	-	-	1	-	-
8366	return	standalone	1	1449	1446	Horde	1	0	offmesh	-	-	-	1	offmesh	offmesh
8366	return	native	1	1449	1446	Alliance	1	0	offmesh	-	-	-	1	-	-
8366	return	standalone	1	1449	1446	Alliance	1	0	offmesh	-	-	-	1	offmesh	offmesh
3882	return	native	1	1446	1449	Horde	1	0	routed	0.00	4009.57	exact	185	-	-
3882	return	standalone	1	1446	1449	Horde	1	0	routed	0.00	4009.57	exact	185	routed	-
3882	return	native	1	1446	1449	Alliance	1	0	routed	0.00	4009.57	exact	185	-	-
3882	return	standalone	1	1446	1449	Alliance	1	0	routed	0.00	4009.57	exact	185	routed	-
3914	return	native	1	1446	1449	Horde	1	0	routed	0.00	3982.40	exact	183	-	-
3914	return	standalone	1	1446	1449	Horde	1	0	routed	0.00	3982.40	exact	183	routed	-
3914	return	native	1	1446	1449	Alliance	1	0	routed	0.00	3982.40	exact	183	-	-
3914	return	standalone	1	1446	1449	Alliance	1	0	routed	0.00	3982.40	exact	183	routed	-
4382	return	native	1	1446	1449	Horde	1	0	offmesh	-	-	-	1	-	-
4382	return	standalone	1	1446	1449	Horde	0	0	objective_missing	-	-	-	0	offmesh	offmesh
4382	return	native	1	1446	1449	Alliance	1	0	offmesh	-	-	-	1	-	-
4382	return	standalone	1	1446	1449	Alliance	0	0	objective_missing	-	-	-	0	offmesh	offmesh
5150	return	native	1	1446	1449	Horde	1	0	routed	0.00	4006.28	approach	186	-	-
5150	return	standalone	1	1446	1449	Horde	1	0	routed	0.00	4006.28	approach	186	offmesh	routed
5150	return	native	1	1446	1449	Alliance	1	0	routed	0.00	4006.28	approach	186	-	-
5150	return	standalone	1	1446	1449	Alliance	1	0	routed	0.00	4006.28	approach	186	offmesh	routed
3962	return	native	1	1446	1449	Horde	1	0	routed	0.00	3982.40	approach	185	-	-
3962	return	standalone	1	1446	1449	Horde	1	0	routed	0.00	3982.40	approach	185	offmesh	routed
3962	return	native	1	1446	1449	Alliance	1	0	routed	0.00	3982.40	approach	185	-	-
3962	return	standalone	1	1446	1449	Alliance	1	0	routed	0.00	3982.40	approach	185	offmesh	routed
4386	return	native	1	1446	1449	Horde	1	0	offmesh	-	-	-	1	-	-
4386	return	standalone	1	1446	1449	Horde	0	0	objective_missing	-	-	-	0	offmesh	offmesh
4386	return	native	1	1446	1449	Alliance	1	0	offmesh	-	-	-	1	-	-
4386	return	standalone	1	1446	1449	Alliance	0	0	objective_missing	-	-	-	0	offmesh	offmesh
]=]
local answers={}
for line in expected:gmatch("[^\r\n]+") do answers[#answers+1]=tsv(line) end
local row=0
for ln in inputs:gmatch("[^\r\n]+") do
 local a=tsv(ln)
 if tonumber(a[1]) and a[3]=="connected" then
  qid,turn,w,here,sx,sy,goalMap,tx,ty=tonumber(a[1]),a[2]=="return",tonumber(a[4]),tonumber(a[5]),tonumber(a[6]),tonumber(a[7]),tonumber(a[8]),tonumber(a[9]),tonumber(a[10])
  local ok=charts[here]and charts[goalMap]and charts[here][2]==w and charts[goalMap][2]==w and inChart(here,sx,sy) and inChart(goalMap,tx,ty)
  live=getLive(qid)
  faction=a[11];height=tonumber(a[12])
  for mode=1,2 do
   native=mode==1
   local status,match,pathLen,gn,bn,approx,n="chart-unverified","","",0,0,"",0
   local exact,approach="",""
   if ok then
    AT.CancelQuestWalking();now=now+40
    local id,g,b=AT.GetFocusedQuestRouteTargets(here);gn,bn=#(g or {}),#(b or {})
    assert(AT.GetQuestNavigationID()==qid and AT.IsQuestTurnInNavigation(qid)==turn,"stage mismatch")
    local from=point(here,sx,sy);local width,h=C_Map.GetMapWorldSize(here)
    local function drive()return AT.GetFocusedQuestWalkingPath(qid,from,width,h)end
    drive()
    while #queue>0 do n=n+1;assert(n<20000,"callback safety");table.remove(queue,1)()end
    local path,pin,s=drive();status=s or "unknown"
    if path then
     assert(path.cumulativeYards and #path.waypoints>=1)
     local world,p=C_Map.GetWorldPosFromMapPos(pin.map,v(pin.x,pin.y));assert(world==w)
     local x,y=p:GetXY();match=("%.2f"):format(((x-tx)^2+(y-ty)^2)^.5)
     pathLen=("%.2f"):format(path.yards)
     approx=path.nearbyApproach and "approach"or "exact"
    end
    -- A route to a different valid objective does not certify this exact site.
    if not native then
     local api=AT.GetBundledWalkingAPI(from)
     if not api then exact="provider_missing" end
     local endpoint=point(goalMap,tx,ty)
     local function one(method,m)
      local result,why
      local cancel,msg=api[method](api,from,m,function(path,failed) result,why=path and "routed",failed end)
      local probes=0
      while #queue>0 do probes=probes+1;assert(probes<20000,"probe callback safety");table.remove(queue,1)()end
      return result or why or msg or "unknown"
     end
     if api then exact=one("WalkPath",endpoint)
     if exact~="routed" then approach=one("WalkApproachPath",{endpoint}) end end
    end
   end
   local actual={qid,a[2],native and "native"or "standalone",w,here,goalMap,faction,gn,bn,status,match,pathLen,approx,n,exact,approach}
   row=row+1
   local answer=assert(answers[row],"unexpected fixture")
   for i,x in ipairs(actual) do
    if i==14 then
      assert(tonumber(x)<=tonumber(answer[i]),"excess callbacks for "..qid.." ("..n.." vs "..answer[i]..")")
    else
      assert(tostring(x=="" and "-" or x)==answer[i],"result changed for "..qid.." column "..i)
    end
   end
  end
 end
end
assert(row==54,"both route APIs must replay all 27 actual cases")
print("PASS 54 signed regional approach replays: exact paths, statuses and bounded callbacks")
