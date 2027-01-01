-- SPDX-License-Identifier: GPL-3.0-or-later
-- Exact supported 71619 public lift dry VICINITIES, not car landings.
-- See RouteData.Notice.md; no transfer geometry, timing or automated action.
local _,AT=...
AT.NQTPublicLiftApproaches={build=71619,world=1,side="Horde",pairs={
 {id="thunder-bluff-west",name="Thunder Bluff West Lift",
  lower={map=1412,wx=-1325.373134328358,wy=179.104477611941,z=66,layer=0,i=1441,j=1161,component=471,name="Thunder Bluff West Lift (lower dry approach)"},
  upper={map=1456,wx=-1309.452736318408,wy=163.184079601990,z=130,layer=0,i=1443,j=1159,component=7649,name="Thunder Bluff West Lift (upper dry approach)"},
 },
 {id="thunder-bluff-north",name="Thunder Bluff North Lift",
  lower={map=1412,wx=-1030.845771144279,wy=-11.940298507462,z=70,layer=0,i=1478,j=1137,component=471,name="Thunder Bluff North Lift (lower dry approach)"},
  upper={map=1456,wx=-1054.726368159205,wy=-27.860696517412,z=142,layer=0,i=1475,j=1135,component=7649,name="Thunder Bluff North Lift (upper dry approach)"},
 },
 {id="freewind-post-west",name="Freewind Post West Lift",sameChart=true,
  lower={map=1441,wx=-5408.955223880598,wy=-2511.442786069652,z=-40,layer=0,i=928,j=823,component=471,name="Freewind Post West Lift (lower dry approach)"},
  upper={map=1441,wx=-5408.955223880598,wy=-2487.562189054726,z=90,layer=0,i=928,j=826,component=4154,name="Freewind Post West Lift (upper dry approach)"},
 },
 {id="freewind-post-east",name="Freewind Post East Lift",sameChart=true,
  lower={map=1441,wx=-5369.154228855721,wy=-2479.601990049752,z=-40,layer=0,i=933,j=827,component=471,name="Freewind Post East Lift (lower dry approach)"},
  upper={map=1441,wx=-5393.034825870647,wy=-2471.641791044777,z=90,layer=0,i=930,j=828,component=4154,name="Freewind Post East Lift (upper dry approach)"},
 },
}}
