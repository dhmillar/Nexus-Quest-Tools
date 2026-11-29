for _,name in ipairs({"Core","Options","WorldRoute","NQTDB","Transit"}) do assert(loadfile("overnight-travel-local-stage/"..name..".lua")) end
print("PASS installed-source variant compilation")
