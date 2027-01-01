local initial=SetUnitCursorTexture
local setterCalls,textureReads,pathReads,idReads,atlasReads=0,0,0,0,0
local savedProbe
local function countSetter(t,u,...)
 setterCalls=setterCalls+1;savedProbe=t;return initial(t,u,...)
end
local function ordinarySetter(t,u,...)
 local ok=countSetter(t,u,...)
 t.GetTexture=function(self)textureReads=textureReads+1;return self.textureValue end
 t.GetTextureFilePath=function(self)pathReads=pathReads+1;return self.cursorPath end
 t.GetTextureFileID=function(self)idReads=idReads+1;return self.cursorFileID or self.textureValue end
 t.GetAtlas=function()atlasReads=atlasReads+1;return nil end
 return ok
end
local function recover(w)
 SetUnitCursorTexture=ordinarySetter;wait(w,4);seen()
end
if scenario=="cursor-native-setter-replaced-after-success" then
 SetUnitCursorTexture=function(t,u,...)
  local ok=ordinarySetter(t,u,...)
  SetUnitCursorTexture=function()return false end;return ok
 end
 local w=init();blank();assert(textureReads==0);recover(w)
elseif scenario=="cursor-primary-texture-getter-replaced" then
 SetUnitCursorTexture=function(t,u,...)
  local ok=ordinarySetter(t,u,...)
  t.GetTexture=function(self)self.GetTexture=function()return nil end;return self.textureValue end
  return ok
 end
 local w=init();blank();recover(w)
elseif scenario=="cursor-path-getter-replaced" then
 SetUnitCursorTexture=function(t,u,...)
  local ok=ordinarySetter(t,u,...)
  t.textureValue=nil;t.cursorFileID=nil;t.cursorPath="Interface/Cursor/GatherHerbs.blp"
  t.GetTextureFilePath=function(self)self.GetTextureFilePath=function()return nil end;return self.cursorPath end
  return ok
 end
 local w=init();blank();recover(w)
elseif scenario=="cursor-file-id-getter-replaced" then
 SetUnitCursorTexture=function(t,u,...)
  local ok=ordinarySetter(t,u,...)
  t.textureValue=nil;t.cursorPath=nil;t.cursorFileID=10001
  t.GetTextureFileID=function(self)self.GetTextureFileID=function()return nil end;return self.cursorFileID end
  return ok
 end
 local w=init();blank();recover(w)
elseif scenario=="cursor-later-atlas-changes-prior-getter" then
 SetUnitCursorTexture=function(t,u,...)
  local ok=ordinarySetter(t,u,...)
  t.GetAtlas=function(self)self.GetTexture=function()return nil end;return nil end
  return ok
 end
 local w=init();blank();recover(w)
elseif scenario=="cursor-later-id-appears-previously-absent-path" then
 SetUnitCursorTexture=function(t,u,...)
  local ok=ordinarySetter(t,u,...)
  t.GetTextureFilePath=nil
  t.GetTextureFileID=function(self)self.GetTextureFilePath=function()return "Interface/Cursor/Mine.blp" end;return nil end
  return ok
 end
 local w=init();blank();recover(w)
elseif scenario=="cursor-optional-refusal-positive-texture" then
 SetUnitCursorTexture=function(t,u,...)
  local ok=ordinarySetter(t,u,...)
  t.GetTextureFilePath=function()error("ordinary native file path unavailable")end
  return ok
 end
 local w=init();seen();wait(w,4);seen()
elseif scenario=="cursor-opaque-result-no-classification" then
 SetUnitCursorTexture=function(t,u,...)
  local ok=ordinarySetter(t,u,...)
  t.GetTexture=function()return opaque end
  return ok
 end
 local w=init();blank();recover(w)
elseif scenario=="cursor-ordinary-stationary-read-parity" then
 SetUnitCursorTexture=ordinarySetter;local w=init();local root=exact("arrow",112,-48)
 local s,g,p,i,a=setterCalls,textureReads,pathReads,idReads,atlasReads
 for n=1,100 do tick(w,1);assert(marker()==root);seen() end
 assert(setterCalls-s==100 and textureReads-g==100 and pathReads-p==100 and idReads-i==100 and atlasReads-a==100)
 print("CURSOR STATIONARY",setterCalls-s,textureReads-g,pathReads-p,idReads-i,atlasReads-a,texCount)
else error("unknown independent selection V5 case") end
assert(nativeWrites==0 and restrictedReads==0)
print("PASS SELECTION V5",scenario,setterCalls,textureReads,pathReads,idReads,atlasReads)
