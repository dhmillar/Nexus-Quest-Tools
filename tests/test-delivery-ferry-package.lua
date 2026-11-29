for _,n in ipairs({"LevelGuideGivers","Options","Transit","WorldRoute"}) do assert(loadfile("delivery-ferry-local-stage/"..n..".lua")) end
print("PASS installed variants compile")
