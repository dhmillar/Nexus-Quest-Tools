for _,n in ipairs({"LevelGuideGivers","Options","Transit","WorldRoute"}) do assert(loadfile("NQT/"..n..".lua")) end
print("PASS installed variants compile")
