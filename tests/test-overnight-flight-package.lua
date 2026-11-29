for _,name in ipairs({"Core","Options","WorldRoute","NQTDB","Transit"}) do assert(loadfile("NQT/"..name..".lua")) end
print("PASS installed-source variant compilation")
