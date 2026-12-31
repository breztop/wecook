extends SceneTree
## The engine's normal translation registry serves both modes immediately,
## without starting the restaurant or running a second translation script.
func _initialize():
	var en:=load("res://assets/ui/en.po") as Translation
	var keys:=en.get_message_list()
	var failures:=0
	for locale in ["en","zh_CN"]:
		TranslationServer.set_locale(locale)
		for key in keys:
			var expected:String=String(en.get_message(key)) if locale=="en" else String(key)
			if TranslationServer.translate(key)!=expected:
				failures+=1
				push_error("Translation %s: %s"%[locale,key])
	# Keep the established English-source common UI dictionary in use too.
	if TranslationServer.translate("Play")!="开始游戏":failures+=1
	print("Shared translation registry: ",keys.size()*2+1," checks, ",failures," failures")
	quit(int(failures>0))
