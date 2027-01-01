elseif scenario=="independent-role-combat-party-change" then
 boot(true,false);advance(8);expect("DAMAGER");local n=requests
 combat=true;choose("Healer")
 instance=true;event("GROUP_JOINED",2,"Party-Instance-A");event("GROUP_ROSTER_UPDATE");advance(8)
 assert(requests==n and AT.char.preferredRole=="HEALER" and assigned=="DAMAGER")
 combat=false;event("PLAYER_REGEN_ENABLED");advance(8);expect("HEALER");assert(requests==n+1)
elseif scenario=="independent-dbm-late-group-leave" then
 boot(false,true);advance(8);expect("DAMAGER")
 DBM:RoleCheck();advance(.5);expect("DAMAGER");advance(2);DBM:RoleCheck();assert(assigned=="TANK")
 home=false;event("GROUP_LEFT",1,"Party-Home-A");event("GROUP_ROSTER_UPDATE");local n=requests
 advance(12);assert(requests==n and AT.char.preferredRole=="DAMAGER")
 home=true;event("GROUP_JOINED",1,"Party-Home-B");event("GROUP_ROSTER_UPDATE");advance(8);expect("DAMAGER");assert(requests==n+1)
elseif scenario=="independent-dbm-late-addon-disable" then
 boot(false,true);advance(8);expect("DAMAGER")
 DBM:RoleCheck();advance(.5);expect("DAMAGER");advance(2);DBM:RoleCheck();assert(assigned=="TANK")
 AT.db.enabled=false;local n=requests
 advance(12);assert(requests==n and AT.char.preferredRole=="DAMAGER" and assigned=="TANK")
 AT.db.enabled=true;choose("DPS");expect("DAMAGER")
elseif scenario=="independent-dbm-late-native-restriction" then
 boot(false,true);advance(8);expect("DAMAGER")
 DBM:RoleCheck();advance(.5);expect("DAMAGER");advance(2);DBM:RoleCheck();assert(assigned=="TANK")
 restricted=true;local n=requests;advance(12)
 assert(requests==n and blocked==0 and AT.char.preferredRole=="DAMAGER" and assigned=="TANK")
 restricted=false;choose("DPS");expect("DAMAGER")
elseif scenario=="independent-native-preference-after-refusal" then
 boot(true,false);advance(8);expect("DAMAGER")
 refuse=true;choose("Healer");local n=requests
 assert(AT.char.preferredRole=="HEALER" and assigned=="DAMAGER")
 DBM:RoleCheck();advance(10);assert(requests==n)
 refuse=false;choose("Healer");expect("HEALER");assert(requests==n+1)
elseif scenario=="independent-other-player-native-event" then
 boot(true,false);advance(8);expect("DAMAGER");local n=requests
 event("ROLE_CHANGED_INFORM","Other","Other","TANK","HEALER");event("PLAYER_ROLES_ASSIGNED");advance(8)
 assert(requests==n and AT.char.preferredRole=="DAMAGER")
 event("ROLE_CHANGED_INFORM",secret,secret,secret,secret);advance(8)
 assert(requests==n and blocked==0 and AT.char.preferredRole=="DAMAGER")
elseif scenario=="independent-dual-party-solo-then-rejoin" then
 boot(true,false);advance(8);expect("DAMAGER")
 event("GROUP_JOINED",1,"Party-Home-A");instance=true;event("GROUP_JOINED",2,"Party-Instance-A");advance(8)
 home=false;event("GROUP_LEFT",1,"Party-Home-A");advance(8);expect("DAMAGER")
 instance=false;event("GROUP_LEFT",2,"Party-Instance-A");advance(8);local n=requests
 choose("Healer");assert(requests==n and AT.char.preferredRole=="HEALER" and saved.healer)
 home=true;external("TANK");event("GROUP_JOINED",1,"Party-Home-B");advance(8);expect("HEALER");assert(requests==n+1)
elseif scenario=="independent-dbm-late-manual-stock" then
 boot(false,true);advance(8);expect("DAMAGER")
 DBM:RoleCheck();advance(.5);expect("DAMAGER");advance(2);DBM:RoleCheck();assert(assigned=="TANK")
 UnitPopupSetRoleHealerButton:OnClick({unit="player"});expect("HEALER");local n=requests
 advance(12);expect("HEALER");assert(requests==n)
