extends SceneTree
const Veins=preload("res://components/veins/component.gd")
const Content=preload("res://content/veins.gd")
const Payment=preload("res://contracts/stock_payment.gd")
const Refinery=preload("res://domains/industry/refinery.gd")
const Drops=preload("res://content/balance/drops.gd")
var failures: Array[String]=[]
func check(ok: bool, message: String) -> void:
	if not ok: failures.append(message)
func _initialize() -> void:
	var owner=Veins.new()
	check(not owner.unlocked() and owner.unlocked(true),"existing access fact without ladder object")
	check(owner.actions()==(["survey_vein","carve_vein"] as Array[String]),"existing player actions")
	var initial:=owner.encode()
	owner.collect(77,0)
	check(owner.advance(1200) and owner.advance(1200,true) and not owner.advance(-1) and owner.encode()==initial,"missing surveys and independent clocks invent no income")
	check(not owner.survey(0,null,30) and not owner.survey(0,Payment.new(),30) and owner.encode()==initial,"missing payment neighbor safely disables tie")
	var allowed:=func(_costs):return true
	var refused:=func(_costs):return false
	check(owner.can_survey(0,Payment.new(allowed,refused),30) and not owner.survey(0,Payment.new(allowed,refused),30) and owner.encode()==initial,"refusing pay callback leaves owner unchanged")
	var stock=preload("res://simulation/world.gd").create_forge()
	var price: Dictionary=Content.survey_cost(0)
	stock.add(0,price.bars[0][1])
	var port=Payment.new(stock.can_take_stock,stock.take_stock)
	check(owner.survey(0,port,30) and stock.stock()[0]==0 and owner.value("surveyed",0),"same existing Forge bars pay first survey")
	var saved:=owner.encode()
	saved.held[0]="1000"
	saved.dry[0]=Content.certain_within(0)-1
	saved.since[-1]=Drops.vein_forms[-1].limit-1
	owner.restore(saved)
	owner.collect(77,0)
	var news: Array=owner.take_news()
	check(news.size()==4 and news[1]==Drops.vein_forms.size()-1 and owner.take_news().is_empty(),"same rock/form pity and one-time news")
	check(owner.carve(0) and owner.value("carved",0)==1,"own repeatable carving costs unchanged")
	saved=owner.encode()
	var view:=owner.view()
	view.held[0]=0
	view.surveyed[0]=false
	var encoded:=owner.encode()
	encoded.held[0]="0"
	check(owner.encode()==saved,"nested views and encode detach state")
	var restored=Veins.new()
	restored.restore(saved)
	check(restored.encode()==saved,"original saved section round-trips")
	owner.collect(77,0)
	restored.collect(77,0)
	check(restored.encode()==owner.encode(),"next roll and fractions survive reload")
	var before:=restored.encode()
	restored.restore({"held":["bad"],"rolls":-1,"found":-1})
	check(restored.encode()==before,"partial malformed fields retain existing ownership")
	stock.add(0,3)
	check(not stock.take_stock([[0,2],[0,2]]) and stock.stock()[0]==3,"public stock payment checks duplicate costs atomically")
	check(not stock.take_stock([[0,-1]]) and stock.stock()[0]==3,"invalid stock cost cannot create value")
	check(not stock.take_stock([[0,9223372036854775807],[0,1]]) and stock.stock()[0]==3,"large cost overflow cannot debit stock")
	var membership: Array=Content._on_tier(0)
	var original: Array=membership.duplicate()
	membership.clear()
	check(Content._on_tier(0)==original,"lookup catalog exposes detached membership")
	check(owner.reforge_policy()=={"kept":["veins"],"reset":[]},"stocks, surveys, carvings, fractions and pity retained")
	# Automatic carving: off carves nothing; on waits a whole interval between carvings.
	var auto=Veins.new()
	var auto_saved:=auto.encode()
	auto_saved.surveyed[0]=true
	auto_saved.held[0]="1000"
	auto.restore(auto_saved)
	for tick in 50:
		check(auto.auto_tick(0)==-1,"switched off never carves")
	check(auto.value("carved",0)==0,"nothing carved while off")
	check(auto.auto_tick(10)==0 and auto.value("carved",0)==1,"the first carving comes at once")
	var carved_at:Array[int]=[]
	for tick in 30:
		if auto.auto_tick(10)>=0:carved_at.append(tick)
	check(carved_at==([9,19,29] as Array[int]),"one carving per interval: %s" % [carved_at])
	check(auto.auto_quiet(0)>1000 and auto.auto_quiet(10)==9,"quiet ticks follow the wait")
	auto.auto_skip(9)
	check(auto.auto_tick(10)==0,"skipping the wait carves on the next tick")
	# Automatic carving keeps back the veins a survey not yet made still needs:
	# the next ore's survey takes 15 of this one, and it is left for the player.
	var keep=Veins.new()
	var keep_saved:=keep.encode()
	keep_saved.surveyed[0]=true
	keep_saved.held[0]="40"
	keep.restore(keep_saved)
	for tick in 200:
		keep.auto_tick(10)
	var needed:int=0
	for kind in range(1,keep.encode().surveyed.size()):
		if not keep.encode().surveyed[kind]:
			for row in Content.survey_cost(kind).veins:
				if row[0]==0:needed+=row[1]
	check(needed>0,"an unsurveyed kind needs this one's veins")
	check(keep.value("carved",0)==1 and keep.value("held",0)>=needed,"automatic carving leaves what a survey needs: carved %d, held %d, needed %d" % [keep.value("carved",0),keep.value("held",0),needed])
	check(keep.can_carve(0) and keep.carve(0),"the player may still carve them by hand")
	var poor=Veins.new()
	check(poor.auto_tick(10)==-1 and poor.cheapest()==-1,"nothing held, nothing carved")
	for message in failures: printerr(message)
	print(JSON.stringify({"suite":"veins_component","passed":failures.is_empty(),"failures":failures}))
	quit(0 if failures.is_empty() else 1)
